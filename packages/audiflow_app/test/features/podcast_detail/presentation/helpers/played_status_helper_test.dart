import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_app/features/podcast_detail/presentation/helpers/played_status_helper.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeEpisodeRepository extends Fake implements EpisodeRepository {
  @override
  Future<List<Episode>> getByPodcastId(int podcastId) async => podcastId == 3
      ? [
          for (final id in [11, 12, 13]) Episode()..id = id,
        ]
      : [];
}

class _FakeHistoryService extends Fake implements PlaybackHistoryService {
  final completed = <int>[];
  final incompleted = <int>[];

  @override
  Future<void> markCompleted(int episodeId) async => completed.add(episodeId);

  @override
  Future<void> markIncomplete(int episodeId) async =>
      incompleted.add(episodeId);

  @override
  Future<int> markAllCompleted(Iterable<int> episodeIds) async {
    completed.addAll(episodeIds);
    return episodeIds.length;
  }

  @override
  Future<int> markAllIncomplete(Iterable<int> episodeIds) async {
    incompleted.addAll(episodeIds);
    return episodeIds.length;
  }
}

void main() {
  late _FakeHistoryService historyService;

  ProviderContainer createContainer() {
    historyService = _FakeHistoryService();
    final container = ProviderContainer(
      overrides: [
        episodeRepositoryProvider.overrideWithValue(_FakeEpisodeRepository()),
        playbackHistoryServiceProvider.overrideWithValue(historyService),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('marks an unplayed episode completed', () async {
    final container = createContainer();

    await togglePlayedStatus(
      container,
      episodeId: 7,
      isCurrentlyCompleted: false,
    );

    check(historyService.completed).deepEquals([7]);
    check(historyService.incompleted).isEmpty();
  });

  test('marks a played episode incomplete', () async {
    final container = createContainer();

    await togglePlayedStatus(
      container,
      episodeId: 7,
      isCurrentlyCompleted: true,
    );

    check(historyService.incompleted).deepEquals([7]);
    check(historyService.completed).isEmpty();
  });

  test('refreshes cached progress after toggling', () async {
    final container = createContainer();
    var builds = 0;
    final keyed = podcastEpisodeProgressProvider('https://example.com/feed');
    final probe = ProviderContainer(
      parent: container,
      overrides: [
        podcastEpisodeProgressProvider.overrideWith((ref, _) async {
          builds++;
          return const {};
        }),
      ],
    );
    addTearDown(probe.dispose);
    final subscription = probe.listen(keyed, (_, _) {});
    addTearDown(subscription.close);
    await probe.read(keyed.future);
    check(builds).equals(1);

    await togglePlayedStatus(probe, episodeId: 7, isCurrentlyCompleted: false);
    await probe.read(keyed.future);

    check(builds).equals(2);
  });

  test('marks every episode of a podcast played', () async {
    final container = createContainer();

    final count = await setPodcastPlayedStatus(
      container,
      podcastId: 3,
      played: true,
    );

    check(count).equals(3);
    check(historyService.completed).deepEquals([11, 12, 13]);
  });

  test('marks every episode of a podcast unplayed', () async {
    final container = createContainer();

    final count = await setPodcastPlayedStatus(
      container,
      podcastId: 3,
      played: false,
    );

    check(count).equals(3);
    check(historyService.incompleted).deepEquals([11, 12, 13]);
  });

  test('marking all refreshes the filtered episode list', () async {
    // An Unplayed filter must drop episodes that were just marked played.
    final container = createContainer();
    var builds = 0;
    final keyed = filteredSortedEpisodesProvider(
      'https://example.com/feed',
      EpisodeFilter.unplayed,
      SortOrder.descending,
    );
    final probe = ProviderContainer(
      parent: container,
      overrides: [
        filteredSortedEpisodesProvider.overrideWith((ref, _) async {
          builds++;
          return const [];
        }),
      ],
    );
    addTearDown(probe.dispose);
    final subscription = probe.listen(keyed, (_, _) {});
    addTearDown(subscription.close);
    await probe.read(keyed.future);
    check(builds).equals(1);

    await setPodcastPlayedStatus(probe, podcastId: 3, played: true);
    await probe.read(keyed.future);

    check(builds).equals(2);
  });
}
