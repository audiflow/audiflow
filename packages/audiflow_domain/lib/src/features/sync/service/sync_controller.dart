import 'dart:async';

import 'package:isar_community/isar.dart';
import 'package:logger/logger.dart';

import '../../user_state/models/sync_meta.dart';
import '../crypto/sync_cipher.dart';
import '../crypto/sync_credentials.dart';
import '../engine/sync_engine.dart';
import '../engine/sync_presence.dart';
import '../engine/sync_session.dart';
import '../engine/sync_transport.dart';
import '../protocol/sync_messages.dart';
import '../storage/sync_key_store.dart';
import 'sync_status.dart';

/// Turns sync on and off on this device and keeps one engine connected
/// while the app wants it (plan P10).
///
/// It owns this device's enrollment: it creates it on [turnOn] or [join],
/// stores what the relay hands out, and drops it on [turnOff]. A device
/// whose enrollment belongs to another install (see
/// [StoredSyncDevice.deviceId]), or that has none while credentials
/// arrived from another device (iCloud Keychain), joins on its own unless
/// sync was turned off here.
class SyncController {
  SyncController({
    required this._isar,
    required this._store,
    required this._relayUrl,
    required this._deviceId,
    required this._deviceName,
    required this._platform,
    required this._appVersion,
    required this._syncFeeds,
    required this._logger,
    required this._openTransport,
    this._onStationChanged,
    Duration Function(int attempt)? retryDelay,
    int Function()? nowMillis,
    this.presenceLifetime = const Duration(seconds: 75),
  }) : _retryDelay = retryDelay ?? defaultRetryDelay,
       _nowMillis = nowMillis ?? _wallClock;

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;
  final int Function() _nowMillis;

  final Isar _isar;
  final SyncKeyStore _store;
  final Uri? _relayUrl;
  final Future<String> Function() _deviceId;
  final String _deviceName;
  final String _platform;
  final String Function() _appVersion;
  final Future<void> Function(List<String> feedUrls) _syncFeeds;
  final Future<void> Function(int stationId)? _onStationChanged;
  final Logger _logger;
  final Future<SyncTransport> Function(Uri relayUrl, String accountId)
  _openTransport;
  final Duration Function(int attempt) _retryDelay;

  /// Failures a later attempt may get past on its own.
  static const _transient = {
    SyncRelayFailure.closed,
    SyncRelayFailure.internal,
    SyncRelayFailure.accountNotReady,
    RelayError.rateLimited,
    // Another device revoked one; the new keys wait in the next welcome.
    RelayError.rekeyed,
    // Only a whole-state send meets it: the engine makes room for any
    // other push itself, and the snapshot after the retry makes room.
    RelayError.full,
  };

  /// 2 s, doubling to at most 5 minutes.
  static Duration defaultRetryDelay(int attempt) {
    const maxSeconds = 300;
    final seconds = attempt < 8 ? 2 << attempt : maxSeconds;
    return Duration(seconds: seconds < maxSeconds ? seconds : maxSeconds);
  }

  final _statusController = StreamController<SyncStatus>.broadcast();
  final _devicesController = StreamController<List<SyncDevice>>.broadcast();
  List<SyncDevice> _devices = const [];
  late SyncStatus _status = SyncStatus(
    _relayUrl == null ? SyncPhase.unavailable : SyncPhase.off,
  );

  SyncCredentials? _credentials;
  StoredSyncDevice? _device;

  /// Changes whenever the enrollment does (set up, turned off). A
  /// connection of an earlier one must not retry or report: comparing
  /// credentials would not do, as a revocation replaces them mid-run.
  int _enrollment = 0;

  /// Rotated credentials not yet stored: each later save tries again,
  /// since a comparison with [_credentials] no longer tells.
  SyncCredentials? _unstoredCredentials;
  SyncOpening _opening = SyncOpening.resume;
  bool _active = false;
  bool _loaded = false;
  bool _disposed = false;
  Future<void>? _running;
  SyncEngine? _engine;
  Timer? _retry;
  int _attempt = 0;
  Future<void> _saving = Future.value();
  Future<void>? _loading;

  SyncStatus get status => _status;

  /// The account's devices as the relay listed them on the last
  /// connection; empty while sync is off or before the first one.
  List<SyncDevice> get devices => _devices;

  /// [devices] as they change.
  Stream<List<SyncDevice>> get deviceChanges => _devicesController.stream;

  /// This device's id within the account, to mark it in [devices].
  String? get deviceId => isOn ? _device!.deviceId : null;

  /// [status] as it changes.
  Stream<SyncStatus> get statusChanges => _statusController.stream;

  /// The account's credentials while sync is on, to show as a QR code or
  /// recovery code on this device.
  SyncCredentials? get credentials => isOn ? _credentials : null;

  bool get isOn => _credentials != null && _device != null;

  /// Reads this device's enrollment. Call once at startup; nothing
  /// connects before it has finished.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    if (_relayUrl == null) return;
    try {
      await _restore();
    } on Object catch (e, stack) {
      // Unreadable keys cannot be repaired; sync stays off until the user
      // turns it on or joins again.
      _logger.e('Sync keys unreadable', error: e, stackTrace: stack);
      _credentials = null;
      _device = null;
      _enrollment++;
    }
    // Set last: a kick before this point would see half-restored state.
    _loaded = true;
    if (isOn) _setStatus(const SyncStatus(SyncPhase.idle));
    _kick();
  }

  Future<void> _restore() async {
    if (await _store.readOptedOut()) return;
    final stored = await _store.readDevice();
    final currentId = await _deviceId();
    if (stored != null && stored.deviceId == currentId) {
      final credentials = await _store.readCredentials(stored.accountId);
      if (credentials == null) return;
      _credentials = credentials;
      _device = stored;
      _opening = stored.token != null
          ? SyncOpening.resume
          : (stored.pendingOpening ?? SyncOpening.join);
      return;
    }
    // Another install's record, or none: join the account it names, else
    // the one set up last on the user's other devices.
    final named = stored == null
        ? null
        : await _store.readCredentials(stored.accountId);
    final credentials = named ?? await _store.readLatestCredentials();
    if (credentials == null) return;
    await _enroll(credentials, SyncOpening.join);
  }

  /// Starts a new account with this device's data and connects.
  Future<void> turnOn() =>
      _enable(SyncCredentials.generate(), SyncOpening.create);

  /// Joins the account [credentials] name (scanned or typed) and connects.
  Future<void> join(SyncCredentials credentials) =>
      _enable(credentials, SyncOpening.join);

  Future<void>? _enabling;

  Future<void> _enable(SyncCredentials credentials, SyncOpening opening) {
    // Two setups at once would store one account's credentials while the
    // other's engine runs.
    if (_enabling != null) {
      return Future.error(StateError('sync is already being set up'));
    }
    return _enabling = _enableOnce(
      credentials,
      opening,
    ).whenComplete(() => _enabling = null);
  }

  Future<void> _enableOnce(
    SyncCredentials credentials,
    SyncOpening opening,
  ) async {
    if (_relayUrl == null) throw StateError('sync is unavailable');
    // Its restore would otherwise overwrite this enrollment.
    await load();
    if (isOn) throw StateError('sync is already on');
    await _store.writeCredentials(credentials);
    await _store.writeOptedOut(optedOut: false);
    await _enroll(credentials, opening);
    _attempt = 0;
    _setStatus(const SyncStatus(SyncPhase.idle));
    _kick();
  }

  /// Makes a new enrollment record before anything reaches the relay, so
  /// the key pair it registers is the one kept, and a new account is
  /// still created after a restart.
  Future<void> _enroll(SyncCredentials credentials, SyncOpening opening) async {
    final device = StoredSyncDevice(
      accountId: credentials.accountIdText,
      deviceId: await _deviceId(),
      name: _deviceName,
      platform: _platform,
      privateKey: (await DeviceKeyPair.generate()).privateKey,
      pendingOpening: opening,
    );
    // A token write still queued from an earlier session must not land
    // over this record.
    await _saving;
    await _store.writeDevice(device);
    // The cursor counts another account's frames, or none at all.
    await _resetCursor();
    _credentials = credentials;
    _device = device;
    _opening = opening;
    _enrollment++;
    _unstoredCredentials = null;
  }

  /// Stops syncing on this device and drops its enrollment. The account's
  /// credentials stay for the user's other devices. The relay still lists
  /// this device until another one revokes it ([revokeDevice]).
  Future<void> turnOff() async {
    // A startup restore still running would bring the enrollment back.
    await load();
    _credentials = null;
    _device = null;
    _enrollment++;
    _unstoredCredentials = null;
    await _stop();
    if (_relayUrl == null) return;
    // A queued token write would bring the deleted record back.
    await _saving;
    await _store.deleteDevice();
    await _store.writeOptedOut(optedOut: true);
    await _resetCursor();
    _setDevices(const []);
    _setStatus(const SyncStatus(SyncPhase.off));
  }

  /// Whether the app wants a connection now: in the foreground, or
  /// playing (plan P10).
  void setActive(bool active) {
    if (_active == active) return;
    _active = active;
    if (active) {
      _kick();
    } else {
      // Going to the background: what is pending goes first.
      unawaited(_stop(drain: true));
    }
  }

  /// Sends pending changes at once: on pause, seek, stop, and completion
  /// (design doc, Realtime playback position). Otherwise changes made only
  /// by playing go every 30 seconds.
  void sendSoon() => _engine?.sendSoon();

  // -- Presence -------------------------------------------------------

  /// How often a playing presence is sent again.
  static const presenceRefresh = Duration(seconds: 30);

  /// How long a received presence lasts without a refresh: two missed
  /// refreshes and a margin, so one lost message does not blink it out.
  final Duration presenceLifetime;

  /// A jump this far from where the last presence put the playhead reads
  /// as a seek and is sent at once.
  static const _seekToleranceMs = 3000;

  SyncPresence? _localPresence;
  SyncPresence? _sentPresence;
  final _remote = <String, RemotePresence>{};
  final _presenceController =
      StreamController<List<RemotePresence>>.broadcast();
  Timer? _presenceExpiry;

  /// What the account's other online devices are playing, freshest first.
  List<RemotePresence> get presences => List.unmodifiable(
    _remote.values.toList()
      ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)),
  );

  /// [presences] as they change.
  Stream<List<RemotePresence>> get presenceChanges =>
      _presenceController.stream;

  /// What this device plays now, or null when nothing. Call on every
  /// playback change and progress save; it goes to the other devices when
  /// the episode or play state changed, on a seek, and every
  /// [presenceRefresh] while playing.
  void setPresence(SyncPresence? presence) {
    final previous = _localPresence;
    _localPresence = presence;
    final engine = _engine;
    if (engine == null || _status.phase != SyncPhase.connected) return;
    if (presence == null) {
      // Stopped: say so once, as paused, so the others drop it. The last
      // local position, not the last sent one: a throttled update is newer.
      final sent = _sentPresence;
      if (sent == null || !sent.playing) return;
      final last = previous ?? sent;
      _sendPresence(
        engine,
        SyncPresence(
          episodeKey: last.episodeKey,
          positionMs: last.positionMs,
          durationMs: last.durationMs,
          playing: false,
          sentAt: _nowMillis(),
          speed: last.speed,
        ),
      );
      return;
    }
    if (!_presenceWorthSending(presence)) return;
    _sendPresence(engine, presence);
  }

  bool _presenceWorthSending(SyncPresence presence) {
    final sent = _sentPresence;
    if (sent == null ||
        sent.episodeKey != presence.episodeKey ||
        sent.playing != presence.playing) {
      return true;
    }
    if (!presence.playing) {
      return (presence.positionMs - sent.positionMs).abs() != 0;
    }
    final elapsed = presence.sentAt - sent.sentAt;
    if (presenceRefresh.inMilliseconds <= elapsed) return true;
    final expected = sent.positionMs + (elapsed * sent.speed).round();
    return _seekToleranceMs < (presence.positionMs - expected).abs();
  }

  void _sendPresence(SyncEngine engine, SyncPresence presence) {
    _sentPresence = presence;
    engine.sendPresence(presence);
  }

  void _onRemotePresence(String deviceId, SyncPresence presence) {
    _remote[deviceId] = RemotePresence(
      deviceId: deviceId,
      presence: presence,
      receivedAt: _nowMillis(),
    );
    _schedulePresenceExpiry();
    _emitPresences();
  }

  void _schedulePresenceExpiry() {
    _presenceExpiry?.cancel();
    if (_remote.isEmpty) return;
    final oldest = _remote.values
        .map((r) => r.receivedAt)
        .reduce((a, b) => a < b ? a : b);
    final due = oldest + presenceLifetime.inMilliseconds - _nowMillis();
    _presenceExpiry = Timer(Duration(milliseconds: due < 0 ? 0 : due), () {
      final cutoff = _nowMillis() - presenceLifetime.inMilliseconds;
      _remote.removeWhere((_, r) => r.receivedAt <= cutoff);
      _schedulePresenceExpiry();
      _emitPresences();
    });
  }

  void _clearPresences() {
    _sentPresence = null;
    _presenceExpiry?.cancel();
    if (_remote.isEmpty) return;
    _remote.clear();
    _emitPresences();
  }

  final _episodesMergedController = StreamController<Set<String>>.broadcast();

  /// The episodeKeys each merged change from another device touched.
  Stream<Set<String>> get episodesMerged => _episodesMergedController.stream;

  void _onEpisodesMerged(Set<String> keys) {
    if (!_episodesMergedController.isClosed) {
      _episodesMergedController.add(keys);
    }
  }

  void _emitPresences() {
    if (!_presenceController.isClosed) _presenceController.add(presences);
  }

  /// The app came to the foreground: a refused device tries once more.
  /// Separate from [setActive], which playback can hold true throughout.
  void onForeground() {
    if (_status.phase != SyncPhase.failed) return;
    _attempt = 0;
    _setStatus(const SyncStatus(SyncPhase.idle));
    _kick();
  }

  Future<void> dispose() async {
    _disposed = true;
    _active = false;
    await _stop();
    await _statusController.close();
    await _devicesController.close();
    await _presenceController.close();
    await _episodesMergedController.close();
  }

  Future<void> _stop({bool drain = false}) async {
    _retry?.cancel();
    _retry = null;
    final engine = _engine;
    if (drain && engine != null) {
      try {
        await engine.drain();
      } on Object catch (e, stack) {
        _logger.w('Sync drain failed', error: e, stackTrace: stack);
      }
    }
    await _engine?.close();
    // Another device's presence is only known while connected.
    _clearPresences();
    await _running;
    // A connection restarted meanwhile (active again) keeps its status.
    if (isOn && _running == null && _retry == null) {
      _setStatus(const SyncStatus(SyncPhase.idle));
    }
  }

  void _kick() {
    if (_disposed || !_loaded || !_active || !isOn) return;
    if (_running != null || _retry != null) return;
    if (_status.phase == SyncPhase.failed) return;
    _running = _run().whenComplete(() {
      _running = null;
      // Wanted again while the last connection was closing.
      _kick();
    });
  }

  Future<void> _run() async {
    final relayUrl = _relayUrl!;
    final credentials = _credentials!;
    final device = _device!;
    final enrollment = _enrollment;
    _setStatus(const SyncStatus(SyncPhase.connecting));
    SyncTransport? transport;
    SyncEngine? engine;
    try {
      // Before the socket opens, so a damaged record opens nothing.
      final keyPair = await DeviceKeyPair.fromPrivateKey(device.privateKey);
      final syncDevice = SyncDevice(
        deviceId: device.deviceId,
        name: device.name,
        platform: device.platform,
        publicKey: keyPair.publicKey,
      );
      transport = await _openTransport(relayUrl, credentials.accountIdText);
      engine = SyncEngine(
        isar: _isar,
        session: SyncSession(
          credentials: credentials,
          device: syncDevice,
          keyPair: keyPair,
          token: device.token,
          dataKey: device.dataKey,
        ),
        transport: transport,
        syncFeeds: _syncFeeds,
        onStationChanged: _onStationChanged,
        appVersion: _appVersion(),
        platform: _platform,
        logger: _logger,
        // A step the engine of an earlier enrollment still has queued must
        // not overwrite the current one.
        onSessionChanged: (session) {
          if (enrollment == _enrollment) _saveSession(session);
        },
        onDevices: _setDevices,
        onPresence: _onRemotePresence,
        onEpisodesMerged: _onEpisodesMerged,
      );
      // Turned off or backgrounded while opening.
      if (!_wanted(enrollment)) {
        await engine.close();
        return;
      }
      _engine = engine;
      await engine.connect(_opening);
      await _saving;
      _attempt = 0;
      _setStatus(const SyncStatus(SyncPhase.connected));
      // The others learn what plays here as soon as this device is back.
      _sentPresence = null;
      final local = _localPresence;
      if (local != null) _sendPresence(engine, local);
      await engine.done;
    } on SyncRelayFailure catch (e) {
      _onFailure(e.code, enrollment);
    } on Object catch (e, stack) {
      // No socket, DNS failure, or a storage error: worth another try.
      _logger.w('Sync connection failed', error: e, stackTrace: stack);
      _onFailure(SyncRelayFailure.closed, enrollment);
    } finally {
      if (identical(_engine, engine)) _engine = null;
      // Another device's presence is only known while connected; a retry
      // gap must not show it as still playing.
      if (engine != null) _clearPresences();
      // The engine closes its transport; one opened without an engine
      // would stay open.
      if (engine == null) await _closeQuietly(transport);
    }
  }

  bool _wanted(int enrollment) =>
      _active && !_disposed && isOn && enrollment == _enrollment;

  Future<void> _closeQuietly(SyncTransport? transport) async {
    try {
      await transport?.close();
    } on Object catch (e, stack) {
      _logger.w('Sync transport close failed', error: e, stackTrace: stack);
    }
  }

  void _onFailure(String code, int enrollment) {
    // A stop or turn-off ends the engine on purpose; that is no failure.
    if (!_wanted(enrollment)) return;
    if (_transient.contains(code)) {
      final delay = _retryDelay(_attempt++);
      _setStatus(SyncStatus(SyncPhase.retrying, failure: code));
      _retry = Timer(delay, () {
        _retry = null;
        _kick();
      });
    } else {
      _logger.w('Sync refused: $code');
      _setStatus(SyncStatus(SyncPhase.failed, failure: code));
    }
  }

  void _saveSession(SyncSession session) {
    final device = _device;
    if (device == null || session.token == null) return;
    // Not this session's enrollment: turned off, or set up anew.
    if (session.credentials.accountIdText != device.accountId) return;
    final updated = device.enrolled(
      token: session.token,
      dataKey: session.dataKey,
    );
    _device = updated;
    // A revocation rotated the sync key: the QR code and recovery code
    // show the new one from now on.
    if (session.credentials != _credentials) {
      _credentials = session.credentials;
      _unstoredCredentials = session.credentials;
    }
    // Holding a token, the next attempt resumes even if this one drops
    // before catching up.
    _opening = SyncOpening.resume;
    _saving = _saving
        .then((_) async {
          // Read when the write runs: a newer rotation queued since wins.
          final credentials = _unstoredCredentials;
          if (credentials != null) {
            await _store.writeCredentials(credentials);
            if (identical(_unstoredCredentials, credentials)) {
              _unstoredCredentials = null;
            }
          }
          await _store.writeDevice(updated);
        })
        .catchError((Object e, StackTrace stack) {
          // The next launch joins again with the credentials, so this is
          // recoverable; keep going on the token held in memory. Rotated
          // credentials that were not stored are tried again with the next
          // save.
          _logger.e('Sync enrollment not stored', error: e, stackTrace: stack);
        });
  }

  /// Removes [deviceId] from the account: a lost or sold device. The sync
  /// key and data key rotate, so the removed device reads nothing from now
  /// on and cannot join again, and the QR code and recovery code change;
  /// the other devices pick up the new keys as they connect.
  ///
  /// Needs a connection. Throws [StateError] without one, [SyncRevokeFailure]
  /// when the relay refused (try again), and [SyncRelayFailure] when the
  /// connection dropped meanwhile.
  Future<void> revokeDevice(String deviceId) async {
    final engine = _engine;
    if (engine == null || _status.phase != SyncPhase.connected) {
      throw StateError('sync is not connected');
    }
    await engine.revoke(deviceId);
    await _saving;
  }

  Future<void> _resetCursor() => _isar.writeTxn(() async {
    final meta = await _isar.syncMetas.get(SyncMeta.singletonId);
    if (meta == null) return;
    await _isar.syncMetas.put(meta..serverCursor = 0);
  });

  void _setDevices(List<SyncDevice> devices) {
    _devices = List.unmodifiable(devices);
    if (!_devicesController.isClosed) _devicesController.add(_devices);
  }

  void _setStatus(SyncStatus status) {
    if (_status == status) return;
    _status = status;
    if (!_statusController.isClosed) _statusController.add(status);
  }
}
