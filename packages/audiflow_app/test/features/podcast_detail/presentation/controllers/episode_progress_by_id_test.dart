import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _url = 'https://cdn.example.com/today.mp3';

/// The same show subscribed twice: two rows share [_url], and only
/// [_playedId] has been listened to.
const _playedId = 9;
const _twinId = 7;

Episode _episode(int id) => Episode()
  ..id = id
  ..podcastId = id
  ..guid = 'guid-$id'
  ..title = 'Today'
  ..audioUrl = _url;

class _TwinEpisodeRepository implements EpisodeRepository {
  @override
  Future<Episode?> getById(int id) async =>
      id == _playedId || id == _twinId ? _episode(id) : null;

  @override
  Future<Episode?> getByAudioUrl(String audioUrl) async =>
      audioUrl == _url ? _episode(_twinId) : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _HistoryRepository implements PlaybackHistoryRepository {
  int reads = 0;

  @override
  Future<PlaybackHistory?> getByEpisodeId(int episodeId) async {
    reads++;
    return episodeId == _playedId
        ? (PlaybackHistory()
            ..episodeId = episodeId
            ..positionMs = 600000
            ..durationMs = 600000
            ..completedAt = DateTime(2026, 12, 9))
        : null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Runs [refreshPlayedStateViews] each time it is refreshed.
final _refresher = Provider.autoDispose<void>(refreshPlayedStateViews);

void main() {
  late _HistoryRepository history;
  late ProviderContainer container;

  setUp(() {
    history = _HistoryRepository();
    container = ProviderContainer(
      overrides: [
        episodeRepositoryProvider.overrideWithValue(_TwinEpisodeRepository()),
        playbackHistoryRepositoryProvider.overrideWithValue(history),
      ],
    );
    addTearDown(container.dispose);
  });

  test('reads the progress of the row it names, not a URL twin', () async {
    final played = await container.read(
      episodeProgressByIdProvider(_playedId).future,
    );
    final twin = await container.read(
      episodeProgressByIdProvider(_twinId).future,
    );

    check(played?.episode.id).equals(_playedId);
    check(played?.isCompleted).equals(true);
    check(twin?.episode.id).equals(_twinId);
    check(twin?.isCompleted).equals(false);
  });

  test('is null for an episode that is not stored', () async {
    check(await container.read(episodeProgressByIdProvider(1).future)).isNull();
  });

  test('refetches when played-state views refresh', () async {
    final keyed = episodeProgressByIdProvider(_playedId);
    final subscription = container.listen(keyed, (_, _) {});
    addTearDown(subscription.close);
    await container.read(keyed.future);
    check(history.reads).equals(1);

    container.read(_refresher);
    await container.read(keyed.future);

    check(history.reads).equals(2);
  });
}
