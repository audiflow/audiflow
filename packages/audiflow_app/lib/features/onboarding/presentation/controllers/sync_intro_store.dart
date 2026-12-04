import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'sync_intro_store.g.dart';

const _kSyncIntroSeenKey = 'onboarding.sync_intro_seen_v1';

/// Remembers whether this install has been shown the device sync page, in
/// the carousel or on its own.
///
/// Reads the preferences each time, so a data reset needs no extra step.
class SyncIntroStore {
  const SyncIntroStore(this._prefs);

  final SharedPreferences _prefs;

  bool get seen => _prefs.getBool(_kSyncIntroSeenKey) ?? false;

  Future<void> markSeen() => _prefs.setBool(_kSyncIntroSeenKey, true);
}

@riverpod
SyncIntroStore syncIntroStore(Ref ref) =>
    SyncIntroStore(ref.watch(sharedPreferencesProvider));
