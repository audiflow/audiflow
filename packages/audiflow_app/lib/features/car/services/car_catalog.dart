import 'package:audiflow_domain/audiflow_domain.dart';

import '../models/car_list_item.dart';

/// Builds the in-car lists (CarPlay and Android Auto) from the same data the
/// phone screens show.
///
/// Parental control (FR 18) needs no gate here: the car has no search,
/// subscribe, or deep-link surface, so it only ever lists the subscribed
/// set. A podcast's "hide explicit episodes" flag is applied to its episode
/// list, as on podcast detail.
class CarCatalog {
  CarCatalog({
    required this._queueService,
    required this._historyRepository,
    required this._episodeRepository,
    required this._subscriptionRepository,
    required this._downloadRepository,
    required this._parentalControlRepository,
    required this._loadSubscriptions,
    required this._stationRepository,
    required this._stationEpisodeRepository,
    required this._stationPodcastRepository,
    required this._loadStations,
    required this._nowPlayingUrl,
    required this._formatDuration,
    required this._formatEpisodeCount,
  });

  /// Rows sent for one list. The head unit shows fewer still (its own
  /// `CPListTemplate.maximumItemCount`); this bounds the channel payload
  /// for podcasts with thousands of episodes.
  static const itemLimit = 100;

  /// In-progress episodes listed, matching the depth a driver can use.
  static const inProgressLimit = 20;

  final QueueService _queueService;
  final PlaybackHistoryRepository _historyRepository;
  final EpisodeRepository _episodeRepository;
  final SubscriptionRepository _subscriptionRepository;
  final DownloadRepository _downloadRepository;
  final ParentalControlRepository _parentalControlRepository;
  final Future<List<Subscription>> Function() _loadSubscriptions;
  final StationRepository _stationRepository;
  final StationEpisodeRepository _stationEpisodeRepository;
  final StationPodcastRepository _stationPodcastRepository;
  final Future<List<Station>> Function() _loadStations;
  final String? Function() _nowPlayingUrl;
  final String Function(Duration duration) _formatDuration;
  final String Function(int count) _formatEpisodeCount;

  /// The rows of [section]; [podcastId] picks the podcast for
  /// [CarSection.podcast], and [stationId] the station for
  /// [CarSection.station].
  Future<List<CarListItem>> items(
    CarSection section, {
    int? podcastId,
    int? stationId,
  }) async {
    return switch (section) {
      CarSection.upNext => _upNext(),
      CarSection.inProgress => _inProgress(),
      CarSection.library => _library(),
      CarSection.downloads => _downloads(),
      CarSection.podcast =>
        podcastId == null ? const [] : _podcastEpisodes(podcastId),
      CarSection.stations => _stations(),
      CarSection.station =>
        stationId == null ? const [] : _stationEpisodes(stationId),
    };
  }

  Future<List<CarListItem>> _upNext() async {
    final queue = await _queueService.getQueue();
    final items = queue
        .upNextItems(nowPlayingUrl: _nowPlayingUrl())
        .take(itemLimit)
        .toList();
    return [
      for (final item in items)
        CarListItem(
          id: item.queueItem.id,
          title: item.episode.title,
          detail: item.podcastTitle,
          artworkUrl: item.artworkUrl,
        ),
    ];
  }

  Future<List<CarListItem>> _inProgress() async {
    final histories = await _historyRepository
        .watchInProgress(limit: inProgressLimit)
        .first;
    final episodes = await _episodesInOrder([
      for (final history in histories) history.episodeId,
    ]);
    final historyByEpisode = {for (final h in histories) h.episodeId: h};
    return _episodeItems(
      episodes,
      progressOf: (episode) => EpisodeWithProgress(
        episode: episode,
        history: historyByEpisode[episode.id],
      ).progressPercent,
    );
  }

  Future<List<CarListItem>> _downloads() async {
    final tasks = await _downloadRepository.getByStatus(
      const DownloadStatus.completed(),
    );
    final newestFirst = tasks.toList()
      ..sort((a, b) => _downloadedAt(b).compareTo(_downloadedAt(a)));
    final episodes = await _episodesInOrder([
      for (final task in newestFirst.take(itemLimit)) task.episodeId,
    ]);
    return _episodeItems(episodes);
  }

  static DateTime _downloadedAt(DownloadTask task) =>
      task.completedAt ?? task.createdAt;

  Future<List<CarListItem>> _library() async {
    final subscriptions = await _loadSubscriptions();
    return [
      for (final subscription in subscriptions.take(itemLimit))
        CarListItem(
          id: subscription.id,
          title: subscription.title,
          detail: subscription.artistName,
          artworkUrl: subscription.artworkUrl,
        ),
    ];
  }

  Future<List<CarListItem>> _stations() async {
    final stations = await _loadStations();
    final items = <CarListItem>[];
    for (final station in stations.take(itemLimit)) {
      final count = await _stationEpisodeRepository.countByStation(station.id);
      items.add(
        CarListItem(
          id: station.id,
          title: station.name,
          detail: _formatEpisodeCount(count),
          artworkUrl: await _stationArtworkUrl(station.id),
        ),
      );
    }
    return items;
  }

  /// The artwork of the station's first podcast, standing in for the
  /// stacked artwork the phone draws, which a head unit row cannot.
  Future<String?> _stationArtworkUrl(int stationId) async {
    final podcasts = await _stationPodcastRepository
        .watchByStation(stationId)
        .first;
    if (podcasts.isEmpty) return null;
    final first = podcasts.reduce((a, b) => b.sortOrder < a.sortOrder ? b : a);
    final subscription = await _subscriptionRepository.getById(first.podcastId);
    return subscription?.artworkUrl;
  }

  /// The ids of the episodes [CarSection.station] lists for [stationId], in
  /// list order: what playing one of its rows queues from, as the station
  /// screen does.
  Future<List<int>> stationEpisodeIds(int stationId) async {
    final episodes = await _listedStationEpisodes(stationId);
    return [for (final episode in episodes) episode.id];
  }

  /// The station's feed in the order and grouping the station screen uses.
  /// Its filters are already applied: the feed holds only what passes them.
  Future<List<Episode>> _listedStationEpisodes(int stationId) async {
    final station = await _stationRepository.findById(stationId);
    if (station == null) return const [];
    final entries = await _stationEpisodeRepository
        .watchByStation(
          stationId,
          limit: itemLimit,
          ascending: station.episodeSort == StationEpisodeSort.oldest,
          grouped: station.groupByPodcast,
        )
        .first;
    return _episodesInOrder([
      for (final entry in entries.take(itemLimit)) entry.episodeId,
    ]);
  }

  Future<List<CarListItem>> _stationEpisodes(int stationId) async {
    final episodes = await _listedStationEpisodes(stationId);
    final histories = <int, PlaybackHistory>{};
    for (final podcastId in {for (final e in episodes) e.podcastId}) {
      histories.addAll(await _historyRepository.getByPodcastId(podcastId));
    }
    return _episodeItems(
      episodes,
      progressOf: (episode) => _resumeProgress(episode, histories[episode.id]),
    );
  }

  /// The ids of the episodes [CarSection.podcast] lists for [podcastId], in
  /// list order: what playing one of its rows queues from, as the episode
  /// list on podcast detail does.
  Future<List<int>> podcastEpisodeIds(int podcastId) async {
    final listed = await _listedPodcastEpisodes(podcastId);
    return [
      for (final episode in listed?.episodes ?? const <Episode>[]) episode.id,
    ];
  }

  Future<({Subscription subscription, List<Episode> episodes})?>
  _listedPodcastEpisodes(int podcastId) async {
    final subscription = await _subscriptionRepository.getById(podcastId);
    if (subscription == null) return null;
    final hideExplicit = await _hidesExplicit(podcastId);
    final episodes = await _episodeRepository.getByPodcastId(podcastId);
    final visible = newestFirst(
      hideExplicit ? episodes.where((e) => !e.itunesExplicit) : episodes,
    ).take(itemLimit).toList();
    return (subscription: subscription, episodes: visible);
  }

  Future<List<CarListItem>> _podcastEpisodes(int podcastId) async {
    final listed = await _listedPodcastEpisodes(podcastId);
    if (listed == null) return const [];
    final (:subscription, episodes: visible) = listed;
    final histories = await _historyRepository.getByPodcastId(podcastId);
    final nowPlayingUrl = _nowPlayingUrl();
    return [
      for (final episode in visible)
        CarListItem(
          id: episode.id,
          title: episode.title,
          detail: _durationOf(episode, histories[episode.id]),
          artworkUrl: episode.imageUrl ?? subscription.artworkUrl,
          progress: _resumeProgress(episode, histories[episode.id]),
          isPlaying: episode.audioUrl == nowPlayingUrl,
        ),
    ];
  }

  /// The flag is keyed by the subscription id, as on podcast detail. An
  /// unreadable flag hides explicit episodes: parental control fails
  /// closed on storage errors (FR 18).
  Future<bool> _hidesExplicit(int podcastId) async {
    try {
      return await _parentalControlRepository.getHideExplicit(podcastId);
    } on Object {
      return true;
    }
  }

  /// The measured length once a play has measured it, as the phone's
  /// rows show (issue #846).
  String? _durationOf(Episode episode, PlaybackHistory? history) {
    final duration = episode.lengthWith(history?.measuredDuration);
    if (duration == null || duration <= Duration.zero) return null;
    return _formatDuration(duration);
  }

  static double? _resumeProgress(Episode episode, PlaybackHistory? history) {
    final progress = EpisodeWithProgress(episode: episode, history: history);
    return progress.isInProgress ? progress.progressPercent : null;
  }

  /// Episode rows titled with their podcast, for lists that mix podcasts.
  Future<List<CarListItem>> _episodeItems(
    List<Episode> episodes, {
    double? Function(Episode episode)? progressOf,
  }) async {
    final podcasts = await _podcastsById(episodes);
    final nowPlayingUrl = _nowPlayingUrl();
    return [
      for (final episode in episodes)
        CarListItem(
          id: episode.id,
          title: episode.title,
          detail: podcasts[episode.podcastId]?.title,
          artworkUrl:
              episode.imageUrl ?? podcasts[episode.podcastId]?.artworkUrl,
          progress: progressOf?.call(episode),
          isPlaying: episode.audioUrl == nowPlayingUrl,
        ),
    ];
  }

  /// [ids] resolved to episodes, kept in the order given; ids whose episode
  /// is gone are dropped.
  Future<List<Episode>> _episodesInOrder(List<int> ids) async {
    if (ids.isEmpty) return const [];
    final episodes = await _episodeRepository.getByIds(ids);
    final byId = {for (final e in episodes) e.id: e};
    return [for (final id in ids) ?byId[id]];
  }

  Future<Map<int, Subscription>> _podcastsById(
    Iterable<Episode> episodes,
  ) async {
    final result = <int, Subscription>{};
    for (final podcastId in {for (final e in episodes) e.podcastId}) {
      final subscription = await _subscriptionRepository.getById(podcastId);
      if (subscription != null) result[podcastId] = subscription;
    }
    return result;
  }
}

/// [episodes] newest first; undated episodes go last.
List<Episode> newestFirst(Iterable<Episode> episodes) {
  return episodes.toList()..sort((a, b) {
    final aDate = a.publishedAt;
    final bDate = b.publishedAt;
    if (aDate == null && bDate == null) return 0;
    if (aDate == null) return 1;
    if (bDate == null) return -1;
    return bDate.compareTo(aDate);
  });
}
