import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:audiflow_domain/src/features/feed/datasources/local/podcast_view_preference_local_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../../helpers/isar_test_helper.dart';

void main() {
  late Isar isar;
  late PodcastViewPreferenceLocalDatasource datasource;
  late PodcastViewPreferenceRepositoryImpl repository;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    isar = await openTestIsar([PodcastViewPreferenceSchema]);
    datasource = PodcastViewPreferenceLocalDatasource(isar);
    // Preferences are kept only for podcasts with a stable key.
    await putKeyedPodcastsForTest(isar, [1, 2, 42]);
    repository = PodcastViewPreferenceRepositoryImpl(datasource);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
  });

  group('getPreference', () {
    test('returns defaults for non-existent podcast', () async {
      // Not among the podcasts seeded in setUp.
      final pref = await repository.getPreference(999);

      expect(pref.podcastId, 999);
      expect(pref.viewMode, PodcastViewMode.episodes);
      expect(pref.episodeFilter, EpisodeFilter.all);
      expect(pref.episodeSortOrder, SortOrder.descending);
    });

    test('returns stored preference when exists', () async {
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      await repository.updateEpisodeFilter(1, EpisodeFilter.unplayed);
      await repository.updateEpisodeSortOrder(1, SortOrder.ascending);

      final pref = await repository.getPreference(1);

      expect(pref.podcastId, 1);
      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
      expect(pref.episodeFilter, EpisodeFilter.unplayed);
      expect(pref.episodeSortOrder, SortOrder.ascending);
    });
  });

  group('updateViewMode', () {
    test('persists episodes mode', () async {
      await repository.updateViewMode(1, PodcastViewMode.episodes);
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.episodes);
    });

    test('persists seasons mode', () async {
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
    });

    test('does not affect other preferences', () async {
      await repository.updateEpisodeFilter(1, EpisodeFilter.played);
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
      expect(pref.episodeFilter, EpisodeFilter.played);
    });
  });

  group('updateEpisodeFilter', () {
    test('persists all filter', () async {
      await repository.updateEpisodeFilter(1, EpisodeFilter.all);
      final pref = await repository.getPreference(1);

      expect(pref.episodeFilter, EpisodeFilter.all);
    });

    test('persists unplayed filter', () async {
      await repository.updateEpisodeFilter(1, EpisodeFilter.unplayed);
      final pref = await repository.getPreference(1);

      expect(pref.episodeFilter, EpisodeFilter.unplayed);
    });

    test('reads a stored In Progress filter as unplayed', () async {
      // Written by versions that still offered In Progress, locally or via
      // sync; Unplayed now covers those episodes.
      await datasource.upsertPreference(
        PodcastViewPreference()
          ..podcastId = 1
          ..episodeFilter = 'inProgress',
      );
      final pref = await repository.getPreference(1);

      expect(pref.episodeFilter, EpisodeFilter.unplayed);
    });

    test('watches a stored In Progress filter as unplayed', () async {
      await datasource.upsertPreference(
        PodcastViewPreference()
          ..podcastId = 1
          ..episodeFilter = 'inProgress',
      );
      final pref = await repository.watchPreference(1).first;

      expect(pref.episodeFilter, EpisodeFilter.unplayed);
    });

    test('stores unplayed after a migrated filter is chosen again', () async {
      await datasource.upsertPreference(
        PodcastViewPreference()
          ..podcastId = 1
          ..episodeFilter = 'inProgress',
      );
      await repository.updateEpisodeFilter(1, EpisodeFilter.unplayed);
      final stored = await datasource.getPreference(1);

      expect(stored?.episodeFilter, 'unplayed');
    });

    test('persists played filter', () async {
      await repository.updateEpisodeFilter(1, EpisodeFilter.played);
      final pref = await repository.getPreference(1);

      expect(pref.episodeFilter, EpisodeFilter.played);
    });

    test('persists downloaded filter', () async {
      await repository.updateEpisodeFilter(1, EpisodeFilter.downloaded);
      final pref = await repository.getPreference(1);

      expect(pref.episodeFilter, EpisodeFilter.downloaded);
    });

    test('does not affect other preferences', () async {
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      await repository.updateEpisodeFilter(1, EpisodeFilter.unplayed);
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
      expect(pref.episodeFilter, EpisodeFilter.unplayed);
    });
  });

  group('updateEpisodeSortOrder', () {
    test('persists ascending order', () async {
      await repository.updateEpisodeSortOrder(1, SortOrder.ascending);
      final pref = await repository.getPreference(1);

      expect(pref.episodeSortOrder, SortOrder.ascending);
    });

    test('persists descending order', () async {
      await repository.updateEpisodeSortOrder(1, SortOrder.descending);
      final pref = await repository.getPreference(1);

      expect(pref.episodeSortOrder, SortOrder.descending);
    });

    test('does not affect other preferences', () async {
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      await repository.updateEpisodeFilter(1, EpisodeFilter.played);
      await repository.updateEpisodeSortOrder(1, SortOrder.ascending);
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
      expect(pref.episodeFilter, EpisodeFilter.played);
      expect(pref.episodeSortOrder, SortOrder.ascending);
    });
  });

  group('watchPreference', () {
    test('emits defaults initially when no preference exists', () async {
      final stream = repository.watchPreference(1);
      final pref = await stream.first;

      expect(pref.podcastId, 1);
      expect(pref.viewMode, PodcastViewMode.episodes);
      expect(pref.episodeFilter, EpisodeFilter.all);
      expect(pref.episodeSortOrder, SortOrder.descending);
    });
  });

  group('updateSmartPlaylistSort', () {
    test('persists playlistNumber field with ascending order', () async {
      await repository.updateSmartPlaylistSort(
        1,
        SmartPlaylistSortField.playlistNumber,
        SortOrder.ascending,
      );
      final pref = await repository.getPreference(1);

      expect(
        pref.smartPlaylistSortField,
        SmartPlaylistSortField.playlistNumber,
      );
      expect(pref.smartPlaylistSortOrder, SortOrder.ascending);
    });

    test('persists newestEpisodeDate field with descending order', () async {
      await repository.updateSmartPlaylistSort(
        1,
        SmartPlaylistSortField.newestEpisodeDate,
        SortOrder.descending,
      );
      final pref = await repository.getPreference(1);

      expect(
        pref.smartPlaylistSortField,
        SmartPlaylistSortField.newestEpisodeDate,
      );
      expect(pref.smartPlaylistSortOrder, SortOrder.descending);
    });

    test('persists alphabetical field', () async {
      await repository.updateSmartPlaylistSort(
        1,
        SmartPlaylistSortField.alphabetical,
        SortOrder.ascending,
      );
      final pref = await repository.getPreference(1);

      expect(pref.smartPlaylistSortField, SmartPlaylistSortField.alphabetical);
    });

    test('does not affect other preferences', () async {
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      await repository.updateEpisodeFilter(1, EpisodeFilter.unplayed);
      await repository.updateSmartPlaylistSort(
        1,
        SmartPlaylistSortField.newestEpisodeDate,
        SortOrder.ascending,
      );
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
      expect(pref.episodeFilter, EpisodeFilter.unplayed);
      expect(
        pref.smartPlaylistSortField,
        SmartPlaylistSortField.newestEpisodeDate,
      );
      expect(pref.smartPlaylistSortOrder, SortOrder.ascending);
    });
  });

  group('updateSelectedPlaylistId', () {
    test('persists selected playlist ID', () async {
      await repository.updateSelectedPlaylistId(1, 'season_3');
      final pref = await repository.getPreference(1);

      expect(pref.selectedPlaylistId, 'season_3');
    });

    test('sets view mode to smartPlaylists', () async {
      await repository.updateSelectedPlaylistId(1, 'season_1');
      final pref = await repository.getPreference(1);

      expect(pref.viewMode, PodcastViewMode.smartPlaylists);
    });

    test('clears selected playlist ID with null', () async {
      await repository.updateSelectedPlaylistId(1, 'season_5');
      await repository.updateSelectedPlaylistId(1, null);
      final pref = await repository.getPreference(1);

      expect(pref.selectedPlaylistId, isNull);
    });

    test('does not affect other preferences', () async {
      await repository.updateEpisodeFilter(1, EpisodeFilter.played);
      await repository.updateSelectedPlaylistId(1, 'season_2');
      final pref = await repository.getPreference(1);

      expect(pref.episodeFilter, EpisodeFilter.played);
      expect(pref.selectedPlaylistId, 'season_2');
    });
  });

  group('PodcastViewPreferenceData', () {
    test('defaults factory creates correct values', () {
      final data = PodcastViewPreferenceData.defaults(42);

      expect(data.podcastId, 42);
      expect(data.viewMode, PodcastViewMode.episodes);
      expect(data.episodeFilter, EpisodeFilter.all);
      expect(data.episodeSortOrder, SortOrder.descending);
      expect(
        data.smartPlaylistSortField,
        SmartPlaylistSortField.playlistNumber,
      );
      expect(data.smartPlaylistSortOrder, SortOrder.descending);
      expect(data.selectedPlaylistId, isNull);
    });
  });

  group('getPreference defaults for smart playlist fields', () {
    test('returns default smart playlist sort when not set', () async {
      final pref = await repository.getPreference(1);

      expect(
        pref.smartPlaylistSortField,
        SmartPlaylistSortField.playlistNumber,
      );
      expect(pref.smartPlaylistSortOrder, SortOrder.descending);
      expect(pref.selectedPlaylistId, isNull);
    });
  });

  group('preference isolation', () {
    test('preferences are isolated per podcast', () async {
      await repository.updateViewMode(1, PodcastViewMode.smartPlaylists);
      await repository.updateViewMode(2, PodcastViewMode.episodes);
      await repository.updateEpisodeFilter(1, EpisodeFilter.unplayed);
      await repository.updateEpisodeFilter(2, EpisodeFilter.played);

      final pref1 = await repository.getPreference(1);
      final pref2 = await repository.getPreference(2);

      expect(pref1.viewMode, PodcastViewMode.smartPlaylists);
      expect(pref2.viewMode, PodcastViewMode.episodes);
      expect(pref1.episodeFilter, EpisodeFilter.unplayed);
      expect(pref2.episodeFilter, EpisodeFilter.played);
    });
  });
}
