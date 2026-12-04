import 'dart:io';

import 'package:audiflow_core/audiflow_core.dart'
    show AutoPlayOrder, DuckInterruptionBehavior, HapticFeedbackLevel;
import 'package:checks/checks.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:audiflow_podcast/audiflow_podcast.dart' show ParsedChapter;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

import '../../../helpers/fake_background_download_worker_lock.dart';
import '../../../helpers/fake_download_repository.dart';

// ---------------------------------------------------------------------------
// Hand-written fakes (no mockito code generation)
// ---------------------------------------------------------------------------

class _FakeSubscriptionRepository implements SubscriptionRepository {
  String? lastUpdatedItunesId;
  DateTime? lastUpdatedTimestamp;
  int? lastCacheHeadersId;
  String? lastCacheEtag;
  String? lastCacheLastModified;
  int feedMetadataCallCount = 0;
  int? lastFeedMetadataId;
  String? lastFeedArtworkUrl;
  String? lastFeedArtistName;
  String? lastFeedDescription;

  @override
  Future<void> updateFeedMetadata(
    int id, {
    String? artworkUrl,
    String? artistName,
    String? description,
    DateTime? syncedAt,
  }) async {
    feedMetadataCallCount++;
    lastFeedMetadataId = id;
    lastFeedArtworkUrl = artworkUrl;
    lastFeedArtistName = artistName;
    lastFeedDescription = description;
  }

  @override
  Future<void> updateLastRefreshed(String itunesId, DateTime timestamp) async {
    lastUpdatedItunesId = itunesId;
    lastUpdatedTimestamp = timestamp;
  }

  @override
  Future<void> updateHttpCacheHeaders(
    int id, {
    String? etag,
    String? lastModified,
  }) async {
    lastCacheHeadersId = id;
    lastCacheEtag = etag;
    lastCacheLastModified = lastModified;
  }

  @override
  Future<void> clearAllHttpCacheHeaders() async {}

  // Unused methods for this test suite
  @override
  Future<Subscription> subscribe({
    required String itunesId,
    required String feedUrl,
    required String title,
    required String artistName,
    String? artworkUrl,
    String? description,
    List<String> genres = const [],
    bool explicit = false,
    SubscribeSource source = SubscribeSource.unknown,
  }) => throw UnimplementedError();

  @override
  Future<void> unsubscribe(String itunesId) => throw UnimplementedError();

  @override
  Future<bool> isSubscribed(String itunesId) => throw UnimplementedError();

  @override
  Future<bool> isSubscribedByFeedUrl(String feedUrl) =>
      throw UnimplementedError();

  @override
  Future<List<Subscription>> getSubscriptions() => throw UnimplementedError();

  @override
  Stream<List<Subscription>> watchSubscriptions() => throw UnimplementedError();

  @override
  Future<Subscription?> getSubscription(String itunesId) =>
      throw UnimplementedError();

  @override
  Future<Subscription?> getByFeedUrl(String feedUrl) =>
      throw UnimplementedError();

  @override
  Future<Subscription?> getById(int id) => throw UnimplementedError();

  @override
  Future<Subscription> getOrCreateCached({
    required String itunesId,
    required String feedUrl,
    required String title,
    required String artistName,
    String? artworkUrl,
    String? description,
    List<String> genres = const [],
    bool explicit = false,
  }) => throw UnimplementedError();

  @override
  Future<Subscription?> promoteToSubscribed(String itunesId) =>
      throw UnimplementedError();

  @override
  Future<void> updateLastAccessed(int id) => throw UnimplementedError();

  @override
  Future<List<Subscription>> getCachedSubscriptions() =>
      throw UnimplementedError();

  @override
  Future<bool> deleteById(int id) => throw UnimplementedError();

  @override
  Future<void> updateAutoDownload(int id, {required bool autoDownload}) =>
      throw UnimplementedError();

  @override
  Future<bool> recordAutoDownloads(
    int id,
    int count, {
    required int pauseThreshold,
    required DateTime at,
  }) => throw UnimplementedError();

  @override
  Future<void> resetAutoDownloadActivity(int id) => throw UnimplementedError();

  @override
  Future<void> updateAutoDownloadKeepCount(int id, int? keepCount) =>
      throw UnimplementedError();

  @override
  Future<void> updateDescription(int id, String? description) =>
      throw UnimplementedError();

  @override
  Future<void> assignStableKeys(int id, {String? podcastGuid}) async {}

  @override
  Future<void> updateWebsiteUrl(
    int id,
    String? websiteUrl, {
    required DateTime syncedAt,
  }) async {}
}

class _FakeEpisodeRepository implements EpisodeRepository {
  List<Episode> upsertedEpisodes = [];
  Set<String> storedGuids = {};
  List<({int podcastId, Set<String> guids})> deleteCalls = [];

  @override
  Future<Map<String, String>> getAudioUrlsByGuid(int podcastId) async => {
    for (final guid in storedGuids) guid: '',
  };

  @override
  Future<Episode?> getNewestByPodcastId(int podcastId) async => null;

  @override
  Future<void> upsertEpisodes(List<Episode> episodes) async {
    upsertedEpisodes.addAll(episodes);
  }

  @override
  Future<int> deleteByPodcastIdAndGuids(
    int podcastId,
    Set<String> guids,
  ) async {
    deleteCalls.add((podcastId: podcastId, guids: Set.of(guids)));
    return guids.length;
  }

  // Unused methods for this test suite
  @override
  Future<List<Episode>> getByPodcastId(int podcastId) =>
      throw UnimplementedError();

  @override
  Stream<List<Episode>> watchByPodcastId(int podcastId) =>
      throw UnimplementedError();

  @override
  Future<Episode?> getById(int id) => throw UnimplementedError();

  @override
  Future<Episode?> getByAudioUrl(String audioUrl) => throw UnimplementedError();

  @override
  Future<void> upsertFromFeedItems(
    int podcastId,
    List<PodcastItem> items, {
    NumberingExtractor? extractor,
  }) => throw UnimplementedError();

  @override
  Future<void> upsertFromFeedItemsWithConfig(
    int podcastId,
    List<PodcastItem> items, {
    required PresetConfig config,
  }) => throw UnimplementedError();

  @override
  Future<List<Episode>> getByIds(List<int> ids) => throw UnimplementedError();

  final List<ParsedEpisodeMediaMeta> storedMediaMetas = [];
  Object? mediaMetaError;

  @override
  Future<void> storeTranscriptAndChapterDataFromParsed(
    int podcastId,
    List<ParsedEpisodeMediaMeta> mediaMetas,
  ) async {
    final error = mediaMetaError;
    if (error != null) throw error;
    storedMediaMetas.addAll(mediaMetas);
  }

  /// Stored episodes that drop detection resolves by GUID.
  Map<String, Episode> storedEpisodesByGuid = {};

  @override
  Future<Episode?> getByPodcastIdAndGuid(int podcastId, String guid) async =>
      storedEpisodesByGuid[guid];

  @override
  Future<List<Episode>> getSubsequentEpisodes({
    required int podcastId,
    required int? afterEpisodeNumber,
    required int limit,
  }) => throw UnimplementedError();

  @override
  Future<List<Episode>> getPendingAutoDownloadByPodcastId(int podcastId) =>
      throw UnimplementedError();

  @override
  Future<void> markAutoDownloadEnqueued(Iterable<int> ids) =>
      throw UnimplementedError();
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  int syncIntervalMinutes;

  _FakeAppSettingsRepository({this.syncIntervalMinutes = 60});

  @override
  int getSyncIntervalMinutes() => syncIntervalMinutes;

  // Remaining methods unused in these tests
  @override
  Future<void> setSyncIntervalMinutes(int minutes) =>
      throw UnimplementedError();

  @override
  bool getAutoSync() => true;

  @override
  Future<void> setAutoSync(bool enabled) => throw UnimplementedError();

  @override
  bool getWifiOnlySync() => false;

  @override
  Future<void> setWifiOnlySync(bool enabled) => throw UnimplementedError();

  @override
  ThemeMode getThemeMode() => throw UnimplementedError();

  @override
  Future<void> setThemeMode(ThemeMode mode) => throw UnimplementedError();

  @override
  String? getLocale() => throw UnimplementedError();

  @override
  Future<void> setLocale(String? locale) => throw UnimplementedError();

  @override
  double getTextScale() => throw UnimplementedError();

  @override
  Future<void> setTextScale(double scale) => throw UnimplementedError();

  @override
  double getPlaybackSpeed() => throw UnimplementedError();

  @override
  Future<void> setPlaybackSpeed(double speed) => throw UnimplementedError();

  @override
  List<double> getRecentPlaybackSpeeds() => throw UnimplementedError();

  @override
  Future<void> setRecentPlaybackSpeeds(List<double> speeds) =>
      throw UnimplementedError();

  @override
  int getSkipForwardSeconds() => throw UnimplementedError();

  @override
  Future<void> setSkipForwardSeconds(int seconds) => throw UnimplementedError();

  @override
  int getSkipBackwardSeconds() => throw UnimplementedError();

  @override
  Future<void> setSkipBackwardSeconds(int seconds) =>
      throw UnimplementedError();

  @override
  double getAutoCompleteThreshold() => throw UnimplementedError();

  @override
  Future<void> setAutoCompleteThreshold(double threshold) =>
      throw UnimplementedError();

  @override
  bool getContinuousPlayback() => throw UnimplementedError();

  @override
  Future<void> setContinuousPlayback(bool enabled) =>
      throw UnimplementedError();

  @override
  AutoPlayOrder getAutoPlayOrder() => throw UnimplementedError();

  @override
  Future<void> setAutoPlayOrder(AutoPlayOrder order) =>
      throw UnimplementedError();

  @override
  DuckInterruptionBehavior getDuckInterruptionBehavior() =>
      throw UnimplementedError();

  @override
  Future<void> setDuckInterruptionBehavior(DuckInterruptionBehavior behavior) =>
      throw UnimplementedError();

  @override
  HapticFeedbackLevel getHapticFeedbackLevel() => throw UnimplementedError();

  @override
  Future<void> setHapticFeedbackLevel(HapticFeedbackLevel level) =>
      throw UnimplementedError();

  @override
  bool getShowRemainingTime() => throw UnimplementedError();

  @override
  Future<void> setShowRemainingTime(bool enabled) => throw UnimplementedError();

  @override
  bool getSkipSilence() => throw UnimplementedError();

  @override
  Future<void> setSkipSilence(bool enabled) => throw UnimplementedError();

  @override
  bool getVoiceBoost() => throw UnimplementedError();

  @override
  Future<void> setVoiceBoost(bool enabled) => throw UnimplementedError();

  @override
  bool getWifiOnlyDownload() => throw UnimplementedError();

  @override
  Future<void> setWifiOnlyDownload(bool enabled) => throw UnimplementedError();

  @override
  bool getAutoDeletePlayed() => throw UnimplementedError();

  @override
  Future<void> setAutoDeletePlayed(bool enabled) => throw UnimplementedError();

  @override
  int getMaxConcurrentDownloads() => throw UnimplementedError();

  @override
  Future<void> setMaxConcurrentDownloads(int count) =>
      throw UnimplementedError();

  @override
  int getBatchDownloadLimit() => throw UnimplementedError();

  @override
  int getAutoDownloadKeepCount() => throw UnimplementedError();

  @override
  Future<void> setAutoDownloadKeepCount(int count) =>
      throw UnimplementedError();

  @override
  Future<void> setBatchDownloadLimit(int limit) => throw UnimplementedError();

  @override
  bool getNotifyNewEpisodes() => throw UnimplementedError();

  @override
  Future<void> setNotifyNewEpisodes(bool enabled) => throw UnimplementedError();

  @override
  String? getSearchCountry() => throw UnimplementedError();

  @override
  Future<void> setSearchCountry(String? country) => throw UnimplementedError();

  @override
  int getLastTabIndex() => throw UnimplementedError();

  @override
  Future<void> setLastTabIndex(int index) => throw UnimplementedError();

  @override
  bool getPrivacyConsentAccepted() => throw UnimplementedError();

  @override
  Future<void> setPrivacyConsentAccepted(bool accepted) =>
      throw UnimplementedError();
}

class _FakeFeedParserService extends FeedParserService {
  final Stream<FeedParseProgress> Function(
    String xmlContent,
    int podcastId,
    Set<String> knownGuids,
    Future<void> Function(
      List<Episode> episodes,
      List<ParsedEpisodeMediaMeta> mediaMetas,
    )
    onBatchReady,
  )
  _streamFactory;

  _FakeFeedParserService(this._streamFactory);

  @override
  Stream<FeedParseProgress> parseWithProgress({
    required String xmlContent,
    required int podcastId,
    required Set<String> knownGuids,
    Map<String, String> knownEnclosureUrls = const {},
    required Future<void> Function(
      List<Episode> episodes,
      List<ParsedEpisodeMediaMeta> mediaMetas,
    )
    onBatchReady,
    int batchSize = 20,
  }) {
    return _streamFactory(xmlContent, podcastId, knownGuids, onBatchReady);
  }
}

/// A Dio that always returns a fixed response.
class _FakeDio implements Dio {
  final Response<String> Function(String url) _responder;

  _FakeDio(this._responder);

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    final resp = _responder(path);
    return resp as Response<T>;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A Dio that always throws [error], a refused connection by default.
class _ErrorDio implements Dio {
  _ErrorDio([this.error]);

  final DioException? error;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    throw error ??
        DioException(
          requestOptions: RequestOptions(path: path),
          type: DioExceptionType.connectionError,
          message: 'Connection refused',
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records the level of every log event.
class _CapturingLogOutput extends LogOutput {
  final levels = <Level>[];

  @override
  void output(OutputEvent event) => levels.add(event.level);
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// A Dio that returns 304 Not Modified.
class _NotModifiedDio implements Dio {
  Map<String, dynamic>? lastRequestHeaders;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    lastRequestHeaders = options?.headers;
    return Response<T>(
      statusCode: 304,
      requestOptions: RequestOptions(path: path),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A Dio that captures request headers and returns a 200 with configurable
/// response headers.
class _HeaderCapturingDio implements Dio {
  _HeaderCapturingDio({this.responseEtag, this.responseLastModified});

  static const String _responseBody = '<rss></rss>';
  final String? responseEtag;
  final String? responseLastModified;
  Map<String, dynamic>? lastRequestHeaders;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    lastRequestHeaders = options?.headers;
    final headerMap = <String, List<String>>{};
    if (responseEtag != null) {
      headerMap['etag'] = [responseEtag!];
    }
    if (responseLastModified != null) {
      headerMap['last-modified'] = [responseLastModified!];
    }
    return Response<T>(
      data: _responseBody as T,
      statusCode: 200,
      headers: Headers.fromMap(headerMap),
      requestOptions: RequestOptions(path: path),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Subscription _subscription({
  int id = 1,
  String itunesId = 'itunes-1',
  String feedUrl = 'https://example.com/feed.xml',
  String title = 'Test Podcast',
  DateTime? lastRefreshedAt,
  String? httpEtag,
  String? httpLastModified,
  String artistName = 'Test Artist',
  // Defaults to a stored artwork URL, as a search-added podcast has. Pass
  // null for the OPML-import case, which also turns off conditional requests.
  String? artworkUrl = 'https://example.com/itunes.jpg',
  String? description,
  DateTime? feedMetadataSyncedAt,
  // False for a subscription that predates the stored website, which also
  // turns off conditional requests.
  bool websiteRead = true,
  // A key for a subscription parsed since stable keys exist; null for
  // one that predates them, which also turns off conditional requests.
  String? podcastKey = 'assigned-key',
}) {
  return Subscription()
    ..id = id
    ..itunesId = itunesId
    ..feedUrl = feedUrl
    ..title = title
    ..artistName = artistName
    ..artworkUrl = artworkUrl
    ..description = description
    ..feedMetadataSyncedAt = feedMetadataSyncedAt
    ..websiteSyncedAt = websiteRead ? DateTime(2026) : null
    ..podcastKey = podcastKey
    ..genres = ''
    ..explicit = false
    ..subscribedAt = DateTime.now()
    ..lastRefreshedAt = lastRefreshedAt
    ..httpEtag = httpEtag
    ..httpLastModified = httpLastModified;
}

Response<String> _xmlResponse(String body) => Response<String>(
  data: body,
  statusCode: 200,
  requestOptions: RequestOptions(),
);

Episode _ep(int podcastId, String guid) => Episode()
  ..podcastId = podcastId
  ..guid = guid
  ..title = guid
  ..audioUrl = 'https://example.com/$guid.mp3';

/// Builds a stream that invokes [onBatchReady] with the provided [batches]
/// before emitting a [FeedParseComplete] event with [stoppedEarly].
Stream<FeedParseProgress> _progressWithBatches({
  required List<List<Episode>> batches,
  required bool stoppedEarly,
  required Future<void> Function(
    List<Episode> episodes,
    List<ParsedEpisodeMediaMeta> mediaMetas,
  )
  onBatchReady,
  Set<String> tailGuids = const {},
}) async* {
  var total = 0;
  for (final batch in batches) {
    await onBatchReady(batch, const []);
    total += batch.length;
    yield EpisodesBatchStored(totalSoFar: total);
  }
  yield FeedParseComplete(
    total: total,
    stoppedEarly: stoppedEarly,
    tailGuids: tailGuids,
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late _FakeSubscriptionRepository fakeSubscriptionRepo;
  late _FakeEpisodeRepository fakeEpisodeRepo;
  late _FakeAppSettingsRepository fakeSettingsRepo;
  late FakeDownloadRepository fakeDownloadRepo;
  late Future<void> Function(DownloadTask task) deleteDownload;

  setUp(() {
    fakeSubscriptionRepo = _FakeSubscriptionRepository();
    fakeEpisodeRepo = _FakeEpisodeRepository();
    fakeDownloadRepo = FakeDownloadRepository();
    deleteDownload = (task) => fakeDownloadRepo.delete(task.id);
    fakeSettingsRepo = _FakeAppSettingsRepository(syncIntervalMinutes: 60);
  });

  FeedSyncExecutor buildExecutor({
    required Dio dio,
    FeedParserService? feedParser,
    Logger? logger,
  }) {
    final parser =
        feedParser ??
        _FakeFeedParserService(
          (xml, id, guids, _) => Stream.value(
            const FeedParseComplete(total: 0, stoppedEarly: false),
          ),
        );
    return FeedSyncExecutor(
      subscriptionRepo: fakeSubscriptionRepo,
      episodeRepo: fakeEpisodeRepo,
      droppedEpisodeRemover: DroppedEpisodeRemover(
        episodeRepository: fakeEpisodeRepo,
        downloadRepository: fakeDownloadRepo,
        deleteDownload: (task) => deleteDownload(task),
      ),
      settingsRepo: fakeSettingsRepo,
      feedParser: parser,
      dio: dio,
      logger: logger,
    );
  }

  group('FeedSyncExecutor.syncFeed', () {
    test('skips sync when recently refreshed', () async {
      final sub = _subscription(
        lastRefreshedAt: DateTime.now().subtract(const Duration(minutes: 30)),
      );

      final executor = buildExecutor(dio: _ErrorDio());

      final result = await executor.syncFeed(sub);

      expect(result.success, isTrue);
      expect(result.skipped, isTrue);
      // updateLastRefreshed must NOT have been called
      expect(fakeSubscriptionRepo.lastUpdatedItunesId, isNull);
    });

    test('fails a stored feed URL with no host without fetching', () async {
      final sub = _subscription(feedUrl: '', lastRefreshedAt: null);
      var fetched = false;
      final executor = buildExecutor(
        dio: _FakeDio((_) {
          fetched = true;
          return _xmlResponse('<rss></rss>');
        }),
      );

      final result = await executor.syncFeed(sub);

      check(result.success).isFalse();
      check(result.skipped).isFalse();
      check(result.errorMessage).equals('Invalid feed URL');
      check(fetched).isFalse();
    });

    test('syncs when enough time has elapsed', () async {
      final sub = _subscription(
        lastRefreshedAt: DateTime.now().subtract(const Duration(hours: 2)),
      );

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.value(
          const FeedParseComplete(total: 3, stoppedEarly: false),
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      final result = await executor.syncFeed(sub);

      expect(result.success, isTrue);
      expect(result.skipped, isFalse);
      expect(result.newEpisodeCount, 3);
    });

    test('backfills channel metadata onto an OPML-imported podcast', () async {
      // OPML supplies only a title and feed URL, so the subscription starts
      // with no artwork, no author, and no description.
      final sub = _subscription(artistName: '', artworkUrl: null);

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.fromIterable([
          const FeedMetaReady(
            title: 'Test Podcast',
            description: 'Show notes',
            imageUrl: 'https://example.com/art.jpg',
            author: 'Jane Doe',
          ),
          const FeedParseComplete(total: 1, stoppedEarly: false),
        ]),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      final result = await executor.syncFeed(sub);

      expect(result.success, isTrue);
      expect(fakeSubscriptionRepo.lastFeedMetadataId, sub.id);
      expect(
        fakeSubscriptionRepo.lastFeedArtworkUrl,
        'https://example.com/art.jpg',
      );
      expect(fakeSubscriptionRepo.lastFeedArtistName, 'Jane Doe');
      expect(fakeSubscriptionRepo.lastFeedDescription, 'Show notes');
    });

    test('replaces stored artwork when the channel offers its own', () async {
      // A show that replaces its artwork publishes a new channel image URL,
      // which must win over the search-sourced URL stored at subscribe time.
      final sub = _subscription(
        artistName: 'Old Artist',
        artworkUrl: 'https://example.com/itunes.jpg',
      );

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.fromIterable([
          const FeedMetaReady(
            title: 'Test Podcast',
            description: 'Show notes',
            imageUrl: 'https://example.com/huge-channel-art.jpg',
            author: 'New Artist',
          ),
          const FeedParseComplete(total: 1, stoppedEarly: false),
        ]),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      expect(
        fakeSubscriptionRepo.lastFeedArtworkUrl,
        'https://example.com/huge-channel-art.jpg',
      );
      expect(fakeSubscriptionRepo.lastFeedArtistName, 'New Artist');
      expect(fakeSubscriptionRepo.lastFeedDescription, 'Show notes');
    });

    test('leaves metadata alone when the channel adds nothing', () async {
      final sub = _subscription(
        artistName: 'Jane Doe',
        artworkUrl: 'https://example.com/art.jpg',
        description: 'Show notes',
        feedMetadataSyncedAt: DateTime(2026),
      );

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.fromIterable([
          const FeedMetaReady(
            title: 'Test Podcast',
            description: 'Show notes',
            imageUrl: 'https://example.com/art.jpg',
            author: 'Jane Doe',
          ),
          const FeedParseComplete(total: 1, stoppedEarly: false),
        ]),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      expect(fakeSubscriptionRepo.feedMetadataCallCount, 0);
    });

    test('syncs when lastRefreshedAt is null', () async {
      final sub = _subscription(lastRefreshedAt: null);

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.value(
          const FeedParseComplete(total: 5, stoppedEarly: false),
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      final result = await executor.syncFeed(sub);

      expect(result.success, isTrue);
      expect(result.skipped, isFalse);
      expect(result.newEpisodeCount, 5);
    });

    test('returns error result on network failure', () async {
      final sub = _subscription(lastRefreshedAt: null);

      final executor = buildExecutor(dio: _ErrorDio());

      final result = await executor.syncFeed(sub);

      expect(result.success, isFalse);
      expect(result.skipped, isFalse);
      expect(result.errorMessage, isNotNull);
    });

    // A dropped or failed connection is the device's network, not a bug, so
    // it must not reach error monitoring.
    final connectionFailures = <String, DioException>{
      'TLS handshake dropped': DioException(
        requestOptions: RequestOptions(),
        error: const HandshakeException(
          'Connection terminated during handshake',
        ),
      ),
      'connection timeout': DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionTimeout,
      ),
    };
    for (final MapEntry(key: name, value: error)
        in connectionFailures.entries) {
      test('logs a $name as a warning, not an error', () async {
        final sub = _subscription(lastRefreshedAt: null);
        final logOutput = _CapturingLogOutput();
        final executor = buildExecutor(
          dio: _ErrorDio(error),
          logger: Logger(output: logOutput, level: Level.all),
        );

        final result = await executor.syncFeed(sub);

        check(result.success).isFalse();
        check(result.errorMessage).isNotNull();
        check(logOutput.levels).not((it) => it.contains(Level.error));
        check(logOutput.levels).contains(Level.warning);
      });
    }

    test('logs a server error as an error', () async {
      final sub = _subscription(lastRefreshedAt: null);
      final options = RequestOptions();
      final logOutput = _CapturingLogOutput();
      final executor = buildExecutor(
        dio: _ErrorDio(
          DioException(
            requestOptions: options,
            type: DioExceptionType.badResponse,
            response: Response<void>(requestOptions: options, statusCode: 503),
          ),
        ),
        logger: Logger(output: logOutput, level: Level.all),
      );

      await executor.syncFeed(sub);

      check(logOutput.levels).contains(Level.error);
    });

    test('returns failure on empty RSS response', () async {
      final sub = _subscription(lastRefreshedAt: null);

      final executor = buildExecutor(dio: _FakeDio((_) => _xmlResponse('')));

      final result = await executor.syncFeed(sub);

      expect(result.success, isFalse);
      expect(result.skipped, isFalse);
      expect(result.errorMessage, 'Empty RSS response');
    });

    test('updates lastRefreshedAt after successful sync', () async {
      final sub = _subscription(itunesId: 'itunes-42', lastRefreshedAt: null);

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.value(
          const FeedParseComplete(total: 1, stoppedEarly: false),
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      expect(fakeSubscriptionRepo.lastUpdatedItunesId, 'itunes-42');
      expect(fakeSubscriptionRepo.lastUpdatedTimestamp, isNotNull);
    });

    test('force refresh ignores recent refresh timestamp', () async {
      final sub = _subscription(
        lastRefreshedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      );

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.value(
          const FeedParseComplete(total: 0, stoppedEarly: false),
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      final result = await executor.syncFeed(sub, forceRefresh: true);

      expect(result.success, isTrue);
      expect(result.skipped, isFalse);
    });
  });

  group('FeedSyncExecutor conditional requests', () {
    test('sends If-None-Match when subscription has httpEtag', () async {
      final sub = _subscription(lastRefreshedAt: null, httpEtag: '"abc123"');

      final dio = _NotModifiedDio();
      final executor = buildExecutor(dio: dio);

      await executor.syncFeed(sub);

      expect(dio.lastRequestHeaders?['If-None-Match'], '"abc123"');
    });

    test(
      'sends If-Modified-Since when subscription has httpLastModified',
      () async {
        final sub = _subscription(
          lastRefreshedAt: null,
          httpLastModified: 'Sat, 29 Mar 2026 00:00:00 GMT',
        );

        final dio = _NotModifiedDio();
        final executor = buildExecutor(dio: dio);

        await executor.syncFeed(sub);

        expect(
          dio.lastRequestHeaders?['If-Modified-Since'],
          'Sat, 29 Mar 2026 00:00:00 GMT',
        );
      },
    );

    test('asks unconditionally until the website has been read', () async {
      // Otherwise a podcast subscribed before the website was stored gets
      // 304s forever and never parses its channel <link>.
      final sub = _subscription(
        lastRefreshedAt: null,
        httpEtag: '"abc123"',
        websiteRead: false,
      );

      final dio = _NotModifiedDio();
      final executor = buildExecutor(dio: dio);

      await executor.syncFeed(sub);

      expect(dio.lastRequestHeaders?['If-None-Match'], isNull);
    });

    test('asks unconditionally until the podcast has a stable key', () async {
      // Otherwise a podcast subscribed before keys existed gets 304s
      // forever and never parses its channel to get one.
      final sub = _subscription(
        lastRefreshedAt: null,
        httpEtag: '"abc123"',
        podcastKey: null,
      );

      final dio = _NotModifiedDio();
      final executor = buildExecutor(dio: dio);

      await executor.syncFeed(sub);

      expect(dio.lastRequestHeaders?['If-None-Match'], isNull);
    });

    test('returns success on 304 Not Modified', () async {
      final sub = _subscription(lastRefreshedAt: null, httpEtag: '"abc123"');

      final executor = buildExecutor(dio: _NotModifiedDio());

      final result = await executor.syncFeed(sub);

      expect(result.success, isTrue);
      expect(result.skipped, isFalse);
      // lastRefreshedAt should still be updated
      expect(fakeSubscriptionRepo.lastUpdatedItunesId, sub.itunesId);
    });

    test(
      'preserves existing cache headers when 304 omits validators',
      () async {
        final sub = _subscription(
          lastRefreshedAt: null,
          httpEtag: '"existing-etag"',
          httpLastModified: 'Fri, 28 Mar 2025 00:00:00 GMT',
        );

        // _NotModifiedDio returns 304 with no ETag/Last-Modified headers
        final executor = buildExecutor(dio: _NotModifiedDio());

        await executor.syncFeed(sub);

        // Existing values must be preserved, not cleared
        expect(fakeSubscriptionRepo.lastCacheHeadersId, sub.id);
        expect(fakeSubscriptionRepo.lastCacheEtag, '"existing-etag"');
        expect(
          fakeSubscriptionRepo.lastCacheLastModified,
          'Fri, 28 Mar 2025 00:00:00 GMT',
        );
      },
    );

    test('stores HTTP cache headers from 200 response', () async {
      final sub = _subscription(lastRefreshedAt: null);

      final dio = _HeaderCapturingDio(
        responseEtag: '"new-etag"',
        responseLastModified: 'Sat, 29 Mar 2026 12:00:00 GMT',
      );

      final parser = _FakeFeedParserService(
        (xml, id, guids, _) => Stream.value(
          const FeedParseComplete(total: 0, stoppedEarly: false),
        ),
      );

      final executor = buildExecutor(dio: dio, feedParser: parser);

      await executor.syncFeed(sub);

      expect(fakeSubscriptionRepo.lastCacheHeadersId, sub.id);
      expect(fakeSubscriptionRepo.lastCacheEtag, '"new-etag"');
      expect(
        fakeSubscriptionRepo.lastCacheLastModified,
        'Sat, 29 Mar 2026 12:00:00 GMT',
      );
    });

    test(
      'does not send conditional headers when subscription has none',
      () async {
        final sub = _subscription(lastRefreshedAt: null);

        final dio = _HeaderCapturingDio();

        final parser = _FakeFeedParserService(
          (xml, id, guids, _) => Stream.value(
            const FeedParseComplete(total: 0, stoppedEarly: false),
          ),
        );

        final executor = buildExecutor(dio: dio, feedParser: parser);

        await executor.syncFeed(sub);

        expect(dio.lastRequestHeaders?.containsKey('If-None-Match'), isFalse);
        expect(
          dio.lastRequestHeaders?.containsKey('If-Modified-Since'),
          isFalse,
        );
      },
    );

    test(
      'asks unconditionally while the subscription still lacks artwork',
      () async {
        // Otherwise a 304 skips the parse, and an OPML-imported podcast on a
        // show that never publishes again would stay blank forever.
        final sub = _subscription(
          artworkUrl: null,
          httpEtag: '"etag-value"',
          httpLastModified: 'Wed, 21 Oct 2026 07:28:00 GMT',
        );

        final dio = _HeaderCapturingDio();

        final parser = _FakeFeedParserService(
          (xml, id, guids, _) => Stream.value(
            const FeedParseComplete(total: 0, stoppedEarly: false),
          ),
        );

        final executor = buildExecutor(dio: dio, feedParser: parser);

        await executor.syncFeed(sub);

        expect(dio.lastRequestHeaders?.containsKey('If-None-Match'), isFalse);
        expect(
          dio.lastRequestHeaders?.containsKey('If-Modified-Since'),
          isFalse,
        );
      },
    );
  });

  group('FeedSyncExecutor media metadata', () {
    test('stores transcript and chapter metadata from batches', () async {
      final sub = _subscription(id: 7, lastRefreshedAt: null);
      const meta = ParsedEpisodeMediaMeta(
        guid: 'a',
        chapters: [ParsedChapter(title: 'Intro', startTime: Duration.zero)],
      );
      final parser = _FakeFeedParserService((xml, id, guids, onBatch) async* {
        await onBatch([_ep(sub.id, 'a')], const [meta]);
        yield const FeedParseComplete(total: 1, stoppedEarly: false);
      });

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      check(fakeEpisodeRepo.storedMediaMetas).deepEquals([meta]);
    });

    test('a metadata failure does not fail the sync', () async {
      final sub = _subscription(id: 7, lastRefreshedAt: null);
      const meta = ParsedEpisodeMediaMeta(
        guid: 'a',
        chapters: [ParsedChapter(title: 'Intro', startTime: Duration.zero)],
      );
      final parser = _FakeFeedParserService((xml, id, guids, onBatch) async* {
        await onBatch([_ep(sub.id, 'a')], const [meta]);
        yield const FeedParseComplete(total: 1, stoppedEarly: false);
      });
      // Isar reports database failures as Error subclasses.
      fakeEpisodeRepo.mediaMetaError = StateError('db write failed');

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      final result = await executor.syncFeed(sub);

      check(result.success).isTrue();
    });
  });

  group('FeedSyncExecutor dropped-episode deletion', () {
    test('deletes episodes missing from a fully-parsed feed', () async {
      final sub = _subscription(id: 7, lastRefreshedAt: null);
      fakeEpisodeRepo.storedGuids = {'a', 'b', 'c'};

      final parser = _FakeFeedParserService(
        (xml, id, guids, onBatch) => _progressWithBatches(
          batches: [
            [_ep(sub.id, 'a'), _ep(sub.id, 'c')],
          ],
          stoppedEarly: false,
          onBatchReady: onBatch,
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      final result = await executor.syncFeed(sub);

      expect(result.success, isTrue);
      expect(fakeEpisodeRepo.deleteCalls, hasLength(1));
      expect(fakeEpisodeRepo.deleteCalls.single.podcastId, sub.id);
      expect(fakeEpisodeRepo.deleteCalls.single.guids, {'b'});
    });

    test(
      'does not delete anything when the feed observed all known guids',
      () async {
        final sub = _subscription(id: 8, lastRefreshedAt: null);
        fakeEpisodeRepo.storedGuids = {'a', 'b'};

        final parser = _FakeFeedParserService(
          (xml, id, guids, onBatch) => _progressWithBatches(
            batches: [
              [_ep(sub.id, 'a'), _ep(sub.id, 'b')],
            ],
            stoppedEarly: false,
            onBatchReady: onBatch,
          ),
        );

        final executor = buildExecutor(
          dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
          feedParser: parser,
        );

        await executor.syncFeed(sub);

        expect(fakeEpisodeRepo.deleteCalls, isEmpty);
      },
    );

    test('deletes dropped episodes even when parser stopped early', () async {
      final sub = _subscription(id: 9, lastRefreshedAt: null);
      // Known: a, b, c, d. Feed has a (new), b, c (tail). d is dropped.
      fakeEpisodeRepo.storedGuids = {'a', 'b', 'c', 'd'};

      final parser = _FakeFeedParserService(
        (xml, id, guids, onBatch) => _progressWithBatches(
          batches: [
            [_ep(sub.id, 'a')],
          ],
          stoppedEarly: true,
          tailGuids: {'b', 'c'},
          onBatchReady: onBatch,
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      expect(fakeEpisodeRepo.deleteCalls, hasLength(1));
      expect(fakeEpisodeRepo.deleteCalls.single.guids, {'d'});
    });

    test(
      'does not delete when stopped early and tailGuids cover all known',
      () async {
        final sub = _subscription(id: 11, lastRefreshedAt: null);
        fakeEpisodeRepo.storedGuids = {'a', 'b', 'c'};

        final parser = _FakeFeedParserService(
          (xml, id, guids, onBatch) => _progressWithBatches(
            batches: [
              [_ep(sub.id, 'a')],
            ],
            stoppedEarly: true,
            tailGuids: {'b', 'c'},
            onBatchReady: onBatch,
          ),
        );

        final executor = buildExecutor(
          dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
          feedParser: parser,
        );

        await executor.syncFeed(sub);

        expect(fakeEpisodeRepo.deleteCalls, isEmpty);
      },
    );

    test('preserves synthetic-id episodes during early-stop sync', () async {
      final sub = _subscription(id: 12, lastRefreshedAt: null);
      // 'unknown-123' is a synthetic id from a guid-less, enclosure-less item
      fakeEpisodeRepo.storedGuids = {'a', 'b', 'unknown-123'};

      final parser = _FakeFeedParserService(
        (xml, id, guids, onBatch) => _progressWithBatches(
          batches: [
            [_ep(sub.id, 'a')],
          ],
          stoppedEarly: true,
          tailGuids: {'b'},
          onBatchReady: onBatch,
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      // 'unknown-123' should NOT be deleted during early-stop
      expect(fakeEpisodeRepo.deleteCalls, isEmpty);
    });

    test('deletes synthetic-id episodes during full-parse sync', () async {
      final sub = _subscription(id: 13, lastRefreshedAt: null);
      fakeEpisodeRepo.storedGuids = {'a', 'b', 'unknown-123'};

      final parser = _FakeFeedParserService(
        (xml, id, guids, onBatch) => _progressWithBatches(
          batches: [
            [_ep(sub.id, 'a'), _ep(sub.id, 'b')],
          ],
          stoppedEarly: false,
          onBatchReady: onBatch,
        ),
      );

      final executor = buildExecutor(
        dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
        feedParser: parser,
      );

      await executor.syncFeed(sub);

      // Full parse: synthetic-id episode is genuinely gone from the feed
      expect(fakeEpisodeRepo.deleteCalls, hasLength(1));
      expect(fakeEpisodeRepo.deleteCalls.single.guids, {'unknown-123'});
    });

    test(
      'does not delete when feed parses to zero observed episodes',
      () async {
        final sub = _subscription(id: 10, lastRefreshedAt: null);
        fakeEpisodeRepo.storedGuids = {'a', 'b'};

        final parser = _FakeFeedParserService(
          (xml, id, guids, onBatch) => _progressWithBatches(
            batches: const [],
            stoppedEarly: false,
            onBatchReady: onBatch,
          ),
        );

        final executor = buildExecutor(
          dio: _FakeDio((_) => _xmlResponse('<rss></rss>')),
          feedParser: parser,
        );

        await executor.syncFeed(sub);

        expect(fakeEpisodeRepo.deleteCalls, isEmpty);
      },
    );

    group('downloads of dropped episodes', () {
      late Directory downloadsDir;
      late List<int> reconciledEpisodeIds;

      setUp(() async {
        downloadsDir = await Directory.systemTemp.createTemp('bg_drop_');
        reconciledEpisodeIds = [];
        deleteDownload = BackgroundDownloadDeleter(
          downloadRepository: fakeDownloadRepo,
          downloadsDir: downloadsDir.path,
          lock: FakeBackgroundDownloadWorkerLock(),
          onDeleted: (episodeId) async => reconciledEpisodeIds.add(episodeId),
        ).call;
      });

      tearDown(() => downloadsDir.delete(recursive: true));

      Future<void> syncDropping(Subscription sub, {Dio? dio}) async {
        fakeEpisodeRepo.storedGuids = {'kept', 'gone-1', 'gone-2'};
        final parser = _FakeFeedParserService(
          (xml, id, guids, onBatch) => _progressWithBatches(
            batches: [
              [_ep(sub.id, 'kept')],
            ],
            stoppedEarly: false,
            onBatchReady: onBatch,
          ),
        );
        final executor = buildExecutor(
          dio: dio ?? _FakeDio((_) => _xmlResponse('<rss></rss>')),
          feedParser: parser,
        );
        final result = await executor.syncFeed(sub);
        check(result.success).isTrue();
      }

      _HeaderCapturingDio validatorDio() =>
          _HeaderCapturingDio(responseEtag: '"v2"', responseLastModified: 'T');

      void storeEpisode(String guid, int id) {
        fakeEpisodeRepo.storedEpisodesByGuid[guid] = _ep(1, guid)..id = id;
      }

      test('removes their manual and auto files and records', () async {
        storeEpisode('kept', 10);
        storeEpisode('gone-1', 11);
        storeEpisode('gone-2', 12);
        final manualFile = File('${downloadsDir.path}/11.mp3')
          ..writeAsStringSync('audio');
        final autoFile = File('${downloadsDir.path}/12.mp3')
          ..writeAsStringSync('audio');
        fakeDownloadRepo.tasks.addAll([
          fakeDownloadTask(episodeId: 10, localPath: '/old/10.mp3'),
          fakeDownloadTask(episodeId: 11, localPath: manualFile.path),
          fakeDownloadTask(
            episodeId: 12,
            origin: DownloadOrigin.auto,
            localPath: autoFile.path,
          ),
        ]);

        await syncDropping(
          _subscription(lastRefreshedAt: null),
          dio: validatorDio(),
        );

        check(manualFile.existsSync()).isFalse();
        check(autoFile.existsSync()).isFalse();
        check(
          fakeDownloadRepo.tasks.map((task) => task.episodeId),
        ).deepEquals([10]);
        check(reconciledEpisodeIds).unorderedEquals([11, 12]);
        check(
          fakeEpisodeRepo.deleteCalls.single.guids,
        ).deepEquals({'gone-1', 'gone-2'});
        check(fakeSubscriptionRepo.lastCacheEtag).equals('"v2"');
        check(fakeSubscriptionRepo.lastCacheLastModified).equals('T');
      });

      test('removes the partial file of a paused download', () async {
        storeEpisode('gone-1', 11);
        final partial = File('${downloadsDir.path}/11_Episode.mp3')
          ..writeAsStringSync('partial');
        fakeDownloadRepo.tasks.add(
          fakeDownloadTask(
            episodeId: 11,
            status: const DownloadStatus.paused(),
          ),
        );

        await syncDropping(_subscription(lastRefreshedAt: null));

        check(partial.existsSync()).isFalse();
        check(fakeDownloadRepo.tasks).isEmpty();
      });

      test('keeps an episode another isolate is still downloading', () async {
        storeEpisode('gone-1', 11);
        storeEpisode('gone-2', 12);
        fakeDownloadRepo.tasks.addAll([
          fakeDownloadTask(
            episodeId: 11,
            status: const DownloadStatus.downloading(),
          ),
          fakeDownloadTask(episodeId: 12),
        ]);

        await syncDropping(
          _subscription(lastRefreshedAt: null, httpEtag: '"v1"'),
          dio: validatorDio(),
        );

        // The next sync, still missing gone-1, retries it.
        check(
          fakeDownloadRepo.tasks.map((task) => task.episodeId),
        ).deepEquals([11]);
        check(fakeEpisodeRepo.deleteCalls.single.guids).deepEquals({'gone-2'});
        // No validators are kept, so an unchanged feed cannot answer 304
        // and skip that retry.
        check(fakeSubscriptionRepo.lastCacheHeadersId).equals(1);
        check(fakeSubscriptionRepo.lastCacheEtag).isNull();
        check(fakeSubscriptionRepo.lastCacheLastModified).isNull();
      });
    });
  });
}
