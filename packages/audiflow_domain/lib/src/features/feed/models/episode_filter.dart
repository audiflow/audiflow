/// Filter options for episode list.
///
/// There is no In Progress choice: Unplayed covers partly played episodes
/// too (#854). A stored `inProgress` value is read as [unplayed] by
/// `PodcastViewPreferenceRepositoryImpl`.
enum EpisodeFilter {
  all('All'),
  unplayed('Unplayed'),
  played('Played'),
  downloaded('Downloaded');

  const EpisodeFilter(this.label);
  final String label;
}
