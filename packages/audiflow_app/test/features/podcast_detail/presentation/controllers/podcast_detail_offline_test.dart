import 'package:audiflow_app/features/podcast_detail/presentation/controllers/podcast_detail_controller.dart';
import 'package:audiflow_domain/audiflow_domain.dart';
import 'package:checks/checks.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _feedUrl = 'https://example.com/feed.xml';

/// Answers every feed request with [_respond], so a test picks between
/// an offline device and a server that reports the feed unchanged.
class _FakeDio extends Fake implements Dio {
  _FakeDio(this._respond);

  final Response<String> Function(RequestOptions request) _respond;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    final response = _respond(RequestOptions(path: path));
    return response as Response<T>;
  }
}

Response<String> _offline(RequestOptions request) => throw DioException(
  requestOptions: request,
  type: DioExceptionType.connectionError,
);

Response<String> _notModified(RequestOptions request) => Response<String>(
  requestOptions: request,
  statusCode: 304,
  headers: Headers(),
);

class _FakeSubscriptionRepository extends Fake
    implements SubscriptionRepository {
  _FakeSubscriptionRepository(this.subscription);

  final Subscription? subscription;

  @override
  Future<Subscription?> getByFeedUrl(String feedUrl) async => subscription;

  @override
  Future<void> updateLastAccessed(int id) async {}

  @override
  Future<void> updateHttpCacheHeaders(
    int id, {
    String? etag,
    String? lastModified,
  }) async {}
}

class _FakeEpisodeRepository extends Fake implements EpisodeRepository {
  _FakeEpisodeRepository(this.episodes);

  final List<Episode> episodes;

  @override
  Future<List<Episode>> getByPodcastId(int podcastId) async => [
    for (final episode in episodes)
      if (episode.podcastId == podcastId) episode,
  ];
}

class _FakeFeedParser extends Fake implements FeedParserService {}

Subscription _subscription() => Subscription()
  ..id = 1
  ..itunesId = '100'
  ..feedUrl = _feedUrl
  ..title = 'Stored Show'
  ..artistName = 'Host'
  ..subscribedAt = DateTime(2026);

Episode _episode(int id, String title) => Episode()
  ..id = id
  ..podcastId = 1
  ..guid = 'guid-$id'
  ..title = title
  ..audioUrl = 'https://example.com/$id.mp3'
  ..publishedAt = DateTime(2026, 1, id);

void main() {
  ProviderContainer createContainer({
    required Response<String> Function(RequestOptions request) respond,
    Subscription? subscription,
    List<Episode> episodes = const [],
  }) {
    final container = ProviderContainer(
      overrides: [
        feedHttpClientProvider.overrideWithValue(_FakeDio(respond)),
        feedParserServiceProvider.overrideWithValue(_FakeFeedParser()),
        subscriptionRepositoryProvider.overrideWithValue(
          _FakeSubscriptionRepository(subscription),
        ),
        episodeRepositoryProvider.overrideWithValue(
          _FakeEpisodeRepository(episodes),
        ),
      ],
      // A failed load must surface at once, not after automatic retries.
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  group('podcastDetail', () {
    test('offline, lists the stored episodes and keeps the failure', () async {
      final container = createContainer(
        respond: _offline,
        subscription: _subscription(),
        episodes: [_episode(1, 'First'), _episode(2, 'Second')],
      );

      final feed = await container.read(podcastDetailProvider(_feedUrl).future);

      check(
        feed.episodes.map((e) => e.title).toList(),
      ).deepEquals(['First', 'Second']);
      check(feed.podcast.title).equals('Stored Show');
      check(feed)
          .isA<StoredParsedFeed>()
          .has((f) => f.refreshError, 'refreshError')
          .isA<PodcastException>();
    });

    test('offline, the filtered list shows the stored episodes', () async {
      final container = createContainer(
        respond: _offline,
        subscription: _subscription(),
        episodes: [_episode(1, 'First'), _episode(2, 'Second')],
      );

      final episodes = await container.read(
        filteredSortedEpisodesProvider(
          _feedUrl,
          EpisodeFilter.all,
          SortOrder.descending,
        ).future,
      );

      check(
        episodes.map((e) => e.title).toList(),
      ).deepEquals(['Second', 'First']);
    });

    test('offline with nothing stored, still fails', () async {
      final container = createContainer(
        respond: _offline,
        subscription: _subscription(),
      );

      await check(
        container.read(podcastDetailProvider(_feedUrl).future),
      ).throws<PodcastException>();
    });

    test('offline and never visited, still fails', () async {
      final container = createContainer(respond: _offline);

      await check(
        container.read(podcastDetailProvider(_feedUrl).future),
      ).throws<PodcastException>();
    });

    test('a manual refresh reports no failure until it settles', () async {
      final container = createContainer(
        respond: _offline,
        subscription: _subscription(),
        episodes: [_episode(1, 'First')],
      );
      final states = <AsyncValue<ParsedFeed>>[];
      container.listen(
        podcastDetailProvider(_feedUrl),
        (_, next) => states.add(next),
      );
      await container.read(podcastDetailProvider(_feedUrl).future);
      states.clear();

      container.invalidate(podcastDetailProvider(_feedUrl));
      await container.read(podcastDetailProvider(_feedUrl).future);

      check(states).isNotEmpty();
      // Riverpod keeps the previous value as data while the refresh runs.
      check(states.first).isA<AsyncData<ParsedFeed>>();
      check(states.first.isLoading).isTrue();
      check(states.first.value).isA<StoredParsedFeed>();
      check(settledRefreshFailure(states.first)).isNull();
      check(states.last.isLoading).isFalse();
      check(settledRefreshFailure(states.last)).isNotNull();
    });

    test('online and unchanged, returns a fresh feed', () async {
      final container = createContainer(
        respond: _notModified,
        subscription: _subscription(),
        episodes: [_episode(1, 'First')],
      );

      final feed = await container.read(podcastDetailProvider(_feedUrl).future);

      check(feed.episodes.map((e) => e.title).toList()).deepEquals(['First']);
      check(feed).not((it) => it.isA<StoredParsedFeed>());
    });
  });

  group('settledRefreshFailure', () {
    final channel = PodcastFeed(
      parsedAt: DateTime(2026),
      sourceUrl: _feedUrl,
      title: 'Show',
      description: '',
    );
    final failure = Exception('offline');
    final stored = StoredParsedFeed(
      podcast: channel,
      episodes: const [],
      refreshError: failure,
    );

    test('reports the failure once a stored feed settles', () {
      check(
        settledRefreshFailure(AsyncData<ParsedFeed>(stored)),
      ).identicalTo(failure);
    });

    test('ignores a fresh feed', () {
      final fresh = ParsedFeed(podcast: channel, episodes: const []);
      check(settledRefreshFailure(AsyncData<ParsedFeed>(fresh))).isNull();
    });

    test('ignores loading and failed states', () {
      check(settledRefreshFailure(const AsyncLoading<ParsedFeed>())).isNull();
      check(
        settledRefreshFailure(
          AsyncError<ParsedFeed>(failure, StackTrace.empty),
        ),
      ).isNull();
    });
  });
}
