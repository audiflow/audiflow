// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonOk => 'OK';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonComingSoon => 'Coming soon';

  @override
  String get commonDone => 'Done';

  @override
  String get errorNetwork =>
      'Couldn\'t connect. Check your internet connection and try again.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again later.';

  @override
  String get errorFeedUnavailable =>
      'This feed is unavailable. The publisher may have moved or removed the show.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearanceTitle => 'Appearance';

  @override
  String get settingsAppearanceSubtitle =>
      'Theme, language, text size, haptics';

  @override
  String get settingsPlaybackTitle => 'Playback';

  @override
  String get settingsPlaybackSubtitle => 'Speed, skipping, auto-complete';

  @override
  String get settingsDownloadsTitle => 'Downloads';

  @override
  String get settingsDownloadsSubtitle => 'WiFi, auto-delete, concurrency';

  @override
  String get settingsFeedSyncTitle => 'Feed Sync';

  @override
  String get settingsFeedSyncSubtitle => 'Refresh interval, background sync';

  @override
  String get settingsStorageTitle => 'Storage & Data';

  @override
  String get settingsStorageSubtitle => 'Cache, OPML, data management';

  @override
  String get settingsAboutTitle => 'About';

  @override
  String get settingsAboutSubtitle => 'Version, licenses, support';

  @override
  String get settingsParentalControlTitle => 'Parental Control';

  @override
  String get settingsParentalControlSubtitle =>
      'PIN, restricted mode, re-lock timer';

  @override
  String get appearanceThemeMode => 'Theme Mode';

  @override
  String get appearanceThemeLight => 'Light';

  @override
  String get appearanceThemeDark => 'Dark';

  @override
  String get appearanceThemeSystem => 'System';

  @override
  String get appearanceLanguage => 'Language';

  @override
  String get appearanceLanguageEnglish => 'English';

  @override
  String get appearanceLanguageJapanese => 'Japanese';

  @override
  String get appearanceTextSize => 'Text Size';

  @override
  String get appearanceTextSmall => 'Small';

  @override
  String get appearanceTextMedium => 'Medium';

  @override
  String get appearanceTextLarge => 'Large';

  @override
  String get appearancePreviewText => 'Preview text at current size';

  @override
  String get playbackDefaultSpeed => 'Default Playback Speed';

  @override
  String get playbackSkipForward => 'Skip Forward (seconds)';

  @override
  String get playbackSkipBackward => 'Skip Backward (seconds)';

  @override
  String get playbackAutoCompleteThreshold => 'Auto-Complete Threshold';

  @override
  String get playbackContinuousTitle => 'Continuous Playback';

  @override
  String get playbackContinuousSubtitle =>
      'Auto-play the next episode in the queue';

  @override
  String get playbackAutoPlayOrderTitle => 'Auto-Play Order';

  @override
  String get playbackAutoPlayOrderSubtitle =>
      'Episode order when auto-queuing from a podcast list';

  @override
  String get playbackAutoPlayOrderOldestFirst => 'Oldest First';

  @override
  String get playbackAutoPlayOrderAsDisplayed => 'As Displayed';

  @override
  String get playOrderMenuTitle => 'Play order';

  @override
  String get podcastDetailDescriptionMenuTitle => 'Podcast info';

  @override
  String get podcastDetailAudioSettingsMenuTitle => 'Audio settings';

  @override
  String get podcastDetailDescriptionSheetTitle => 'Description';

  @override
  String get podcastDetailNoDescription => 'No description available';

  @override
  String get podcastDetailSettingsTooltip => 'Settings';

  @override
  String get podcastDetailSettingsSheetTitle => 'Settings';

  @override
  String playOrderFollowGlobal(String resolvedOrder) {
    return 'Follow global setting ($resolvedOrder)';
  }

  @override
  String playOrderFollowParent(String resolvedOrder) {
    return 'Follow parent setting ($resolvedOrder)';
  }

  @override
  String get playOrderOldestFirst => 'Oldest first';

  @override
  String get playOrderAsDisplayed => 'As displayed';

  @override
  String get playOrderAsDisplayedSubtitle =>
      'Follows the list order (newest or oldest first)';

  @override
  String get playbackDuckInterruptionBehaviorTitle =>
      'Notification Interruption';

  @override
  String get playbackDuckInterruptionBehaviorSubtitle =>
      'How to react when a short sound (like a notification) plays';

  @override
  String get playbackDuckInterruptionBehaviorDuck => 'Lower volume';

  @override
  String get playbackDuckInterruptionBehaviorPause => 'Pause';

  @override
  String get downloadsWifiOnlyTitle => 'WiFi-Only Downloads';

  @override
  String get downloadsWifiOnlySubtitle => 'Only download episodes over WiFi';

  @override
  String get downloadsAutoDeleteTitle => 'Auto-Delete After Played';

  @override
  String get downloadsAutoDeleteSubtitle =>
      'Remove auto-downloaded episodes 24 hours after you finish them';

  @override
  String get downloadsKeepCountTitle => 'Auto-Download Keep Count';

  @override
  String get downloadsKeepCountSubtitle =>
      'Unplayed auto-downloaded episodes to keep per podcast; older ones are removed';

  @override
  String downloadsKeepCountOption(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String downloadsKeepCountFollowGlobal(int count) {
    return 'Default ($count)';
  }

  @override
  String get podcastAutoDownloadPausedTitle => 'Auto-download paused';

  @override
  String get podcastAutoDownloadPausedSubtitle =>
      'Paused because you haven\'t played this podcast lately. Playing an episode resumes it.';

  @override
  String get podcastAutoDownloadResume => 'Resume';

  @override
  String get downloadsMaxConcurrent => 'Max Concurrent Downloads';

  @override
  String get feedSyncAutoSyncTitle => 'Auto-Sync';

  @override
  String get feedSyncAutoSyncSubtitle => 'Automatically refresh podcast feeds';

  @override
  String get feedSyncInterval => 'Sync Interval';

  @override
  String get feedSyncInterval30min => '30 min';

  @override
  String get feedSyncInterval1hour => '1 hour';

  @override
  String get feedSyncInterval2hours => '2 hours';

  @override
  String get feedSyncInterval4hours => '4 hours';

  @override
  String get feedSyncWifiOnlyTitle => 'WiFi-Only Sync';

  @override
  String get feedSyncWifiOnlySubtitle => 'Only sync feeds over WiFi';

  @override
  String get feedSyncNotifyNewEpisodesTitle => 'New episode notifications';

  @override
  String get feedSyncNotifyNewEpisodesSubtitle =>
      'Show a notification when new episodes are found during background refresh';

  @override
  String get feedSyncInterval15min => 'Every 15 minutes';

  @override
  String get feedSyncInterval3hours => 'Every 3 hours';

  @override
  String get feedSyncInterval6hours => 'Every 6 hours';

  @override
  String get feedSyncInterval12hours => 'Every 12 hours';

  @override
  String get notificationPermissionRequiredTitle => 'Permission required';

  @override
  String get notificationPermissionRequiredMessage =>
      'Notification permission was denied. Please enable it in system settings.';

  @override
  String get notificationPermissionOpenSettings => 'Open Settings';

  @override
  String get storageImageCache => 'Image Cache';

  @override
  String get storageImageCacheSubtitle =>
      'Clear temporary files and cached images';

  @override
  String get storageClearCache => 'Clear Cache';

  @override
  String get storageClearCacheTitle => 'Clear Cache?';

  @override
  String get storageClearCacheContent =>
      'This will delete all temporary files and cached images. They will be re-downloaded as needed.';

  @override
  String get storageCacheCleared => 'Cache cleared';

  @override
  String get storageStreamCache => 'Playback Cache';

  @override
  String storageStreamCacheSubtitle(String size, String limit) {
    return '$size of $limit used. Audio kept while streaming; downloads are not included.';
  }

  @override
  String get storageStreamCacheSubtitleNoSize =>
      'Audio kept while streaming; downloads are not included.';

  @override
  String get storageClearStreamCacheTitle => 'Clear Playback Cache?';

  @override
  String get storageClearStreamCacheContent =>
      'Audio kept from streamed episodes will be fetched again when you play them. Downloads are not affected.';

  @override
  String get storageStreamCacheCleared => 'Playback cache cleared';

  @override
  String get storageStreamCacheClearFailed =>
      'Could not clear the playback cache';

  @override
  String get storagePodcastCache => 'Podcast Cache';

  @override
  String get storagePodcastCacheSubtitle =>
      'Clear smart playlist groupings and force feed re-sync';

  @override
  String get storageClearPodcastCacheTitle => 'Clear Podcast Cache?';

  @override
  String get storageClearPodcastCacheContent =>
      'This will reset smart playlist groupings and re-download feeds on next visit. Your play history and preferences are kept.';

  @override
  String get storagePodcastCacheCleared => 'Podcast cache cleared';

  @override
  String get storageSearchHistory => 'Search History';

  @override
  String get storageSearchHistorySubtitle => 'Clear search suggestions';

  @override
  String get storageClearSearchHistoryTitle => 'Clear Search History?';

  @override
  String get storageClearSearchHistoryContent =>
      'This will remove all saved search suggestions.';

  @override
  String get storageSearchHistoryCleared => 'Search history cleared';

  @override
  String get storageExportTitle => 'Export Subscriptions';

  @override
  String get storageExportSubtitle => 'Save subscriptions as OPML file';

  @override
  String get storageExport => 'Export';

  @override
  String get storageExportEmpty => 'No subscriptions to export';

  @override
  String get storageExportSuccess => 'Subscriptions exported';

  @override
  String get storageExportError => 'Export failed';

  @override
  String get storageBackupExportTitle => 'Export Backup';

  @override
  String get storageBackupExportSubtitle =>
      'Save subscriptions, progress, stations, and settings to a file';

  @override
  String get storageBackupExportSuccess => 'Backup exported';

  @override
  String storageBackupExportPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts were',
      one: '1 podcast was',
    );
    return 'Backup exported. $_temp0 left out because its feed has not loaded yet; refresh it and export again';
  }

  @override
  String get storageBackupExportError =>
      'Could not create the backup. Your data was not changed';

  @override
  String get storageBackupRestoreTitle => 'Restore from Backup';

  @override
  String get storageBackupRestoreSubtitle =>
      'Merge a backup file into this device';

  @override
  String get storageBackupRestore => 'Restore';

  @override
  String get storageBackupNotABackup => 'This is not an Audiflow backup file';

  @override
  String get storageBackupDamaged => 'The backup file is damaged';

  @override
  String get storageBackupTooNew =>
      'This file was made by a newer version of Audiflow. Please update the app';

  @override
  String get storageBackupUnreadable => 'Could not read the file';

  @override
  String get backupRestoreConfirmTitle => 'Restore Backup';

  @override
  String backupRestoreCreated(String date, String platform) {
    return 'Created $date on $platform';
  }

  @override
  String backupRestorePodcasts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts',
      one: '1 podcast',
    );
    return '$_temp0';
  }

  @override
  String backupRestoreEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes with progress',
      one: '1 episode with progress',
    );
    return '$_temp0';
  }

  @override
  String backupRestoreStations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations',
      one: '1 station',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreMergeNote =>
      'Restoring merges the backup into this device. Anything changed here more recently than the backup stays. To start from the backup alone, reset all data first.';

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get backupRestoreSuccess =>
      'Backup restored. Podcasts update as their feeds load';

  @override
  String get backupRestoreFailed => 'Restore did not finish. Try again';

  @override
  String get continuityRestoreNotice =>
      'Your data was carried over from your previous device';

  @override
  String get parentalControlPinEntryReasonRestoreBackup =>
      'Restore from a backup';

  @override
  String get parentalControlPinEntryReasonSyncJoin =>
      'Join sync from another device';

  @override
  String get storageImportTitle => 'Import Subscriptions';

  @override
  String get storageImportSubtitle => 'Import from OPML file';

  @override
  String get storageImport => 'Import';

  @override
  String get storageDangerZone => 'Danger Zone';

  @override
  String get storageResetTitle => 'Reset All Data';

  @override
  String get storageResetSubtitle =>
      'Delete all data and reset app to initial state';

  @override
  String get storageResetDialogTitle => 'Reset All Data?';

  @override
  String get storageResetDialogContent =>
      'This will permanently delete all your data including subscriptions, downloads, playback history, and settings.';

  @override
  String get storageResetTypeConfirm => 'Type RESET to confirm:';

  @override
  String get storageResetButton => 'Reset';

  @override
  String get storageResetComplete => 'Data reset complete';

  @override
  String get storageResetFailed => 'Reset failed';

  @override
  String get storageImportComplete => 'Import Complete';

  @override
  String storageImportedCount(int count) {
    return 'Imported $count podcasts';
  }

  @override
  String storageAlreadySubscribedCount(int count) {
    return '$count already subscribed';
  }

  @override
  String storageFailedCount(int count) {
    return '$count failed';
  }

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutLicenses => 'Open Source Licenses';

  @override
  String get aboutSendFeedback => 'Send Feedback';

  @override
  String get aboutSendFeedbackLaunchFailed =>
      'Could not open the feedback page';

  @override
  String get aboutRateApp => 'Rate the App';

  @override
  String get aboutRateAppLaunchFailed => 'Could not open the store';

  @override
  String get reviewPromptTitle => 'Enjoying audiflow?';

  @override
  String get reviewPromptBody =>
      'If audiflow has earned a spot on your phone, a quick rating helps other listeners discover it.';

  @override
  String get reviewPromptRateNow => 'Rate now';

  @override
  String get reviewPromptLater => 'Later';

  @override
  String get reviewPromptDontAskAgain => 'Don\'t ask again';

  @override
  String get libraryTitle => 'Library';

  @override
  String librarySyncResult(int successCount, int errorCount) {
    return 'Synced $successCount feeds, $errorCount failed';
  }

  @override
  String librarySyncSuccess(int count) {
    return 'Synced $count feeds';
  }

  @override
  String get libraryContinueListening => 'Continue listening';

  @override
  String get libraryNewEpisodes => 'New episodes';

  @override
  String get libraryFilterHint => 'Filter podcasts';

  @override
  String get libraryFilterNoMatch => 'No podcasts match';

  @override
  String get libraryPodcastsSection => 'Podcasts';

  @override
  String libraryUpdatedOn(String date) {
    return 'Updated $date';
  }

  @override
  String get libraryEmpty => 'No subscriptions yet';

  @override
  String get libraryEmptySubtitle =>
      'Search for podcasts and subscribe to see them here';

  @override
  String get libraryLoadError => 'Failed to load subscriptions';

  @override
  String get librarySortByLatestEpisode => 'Latest episode';

  @override
  String get librarySortBySubscribedAt => 'Subscription date';

  @override
  String get librarySortByAlphabetical => 'Alphabetical';

  @override
  String get librarySortTooltip => 'Sort';

  @override
  String get searchTitle => 'Search Podcasts';

  @override
  String get searchHint => 'Search podcasts...';

  @override
  String get searchInitialTitle => 'Search for podcasts';

  @override
  String get searchInitialSubtitle => 'Enter a keyword to discover podcasts';

  @override
  String get searchEmpty => 'No podcasts found';

  @override
  String get searchEmptySubtitle => 'Try a different search term';

  @override
  String get searchErrorUnavailable =>
      'Unable to connect. Check your internet connection.';

  @override
  String get searchErrorTimeout => 'Search timed out. Please try again.';

  @override
  String get searchErrorRateLimit => 'Too many requests. Please wait a moment.';

  @override
  String get searchErrorInvalid => 'Please enter a valid search term.';

  @override
  String get searchErrorGeneric => 'Something went wrong. Please try again.';

  @override
  String get searchErrorBanner => 'Search failed. Showing previous results.';

  @override
  String get searchRefreshingLabel => 'Loading new results';

  @override
  String get searchRegionLabel => 'Search Region';

  @override
  String searchRegionCurrent(String country) {
    return 'Searching in $country';
  }

  @override
  String get searchRegionPickerTitle => 'Select Region';

  @override
  String get searchRegionPickerSubtitle =>
      'iTunes store to search for podcasts';

  @override
  String get queueTitle => 'Queue';

  @override
  String get queueUpNext => 'UP NEXT';

  @override
  String get queueRemove => 'Remove from queue';

  @override
  String get queueDownloadedLabel => 'Downloaded';

  @override
  String get queueMenuDownload => 'Download';

  @override
  String get queueMenuPauseDownload => 'Pause download';

  @override
  String get queueMenuResumeDownload => 'Resume download';

  @override
  String get queueMenuCancelDownload => 'Cancel download';

  @override
  String get queueMenuRetryDownload => 'Retry download';

  @override
  String get queueMenuDeleteDownload => 'Delete download';

  @override
  String get queueSwipeDownload => 'Download';

  @override
  String get queueSwipePause => 'Pause';

  @override
  String get queueSwipeResume => 'Resume';

  @override
  String get queueSwipeCancel => 'Cancel';

  @override
  String get queueSwipeRetry => 'Retry';

  @override
  String get queueSwipeDelete => 'Delete';

  @override
  String get queueEmpty => 'Queue is empty';

  @override
  String get queueEmptySubtitle =>
      'Add episodes to your queue from the library or podcast pages';

  @override
  String get queueLoadError => 'Failed to load queue';

  @override
  String get queueClearTooltip => 'Clear queue';

  @override
  String get queueClearConfirm => 'Confirm?';

  @override
  String get playNextFromHere => 'Play next from here';

  @override
  String get addToQueueFromHere => 'Add to queue from here';

  @override
  String queuePlayingNextCount(int count) {
    return '$count episodes playing next';
  }

  @override
  String queueAddedToQueueCount(int count) {
    return 'Added $count episodes to queue';
  }

  @override
  String get queueAddedToQueue => 'Added to queue';

  @override
  String get queuePlayingNext => 'Playing next';

  @override
  String get queueAddToQueueTooltip =>
      'Add to queue (long press for Play Next)';

  @override
  String get playerCloseLabel => 'Close player';

  @override
  String get playerNowPlaying => 'Now Playing';

  @override
  String get playerNoAudio => 'No audio playing';

  @override
  String get playerArtworkLabel => 'Episode artwork';

  @override
  String get playerSeekUndoGoBack => 'Go back';

  @override
  String get playerSeekUndoDismiss => 'Dismiss';

  @override
  String playerRewindLabel(int seconds) {
    return 'Rewind $seconds seconds';
  }

  @override
  String playerForwardLabel(int seconds) {
    return 'Forward $seconds seconds';
  }

  @override
  String get playerLoadFailed => 'Couldn\'t play this episode';

  @override
  String get playerLoadFailedRetry =>
      'Couldn\'t play this episode. Tap play to try again.';

  @override
  String get playerLoadFailedOffline => 'You\'re offline';

  @override
  String get playerLoadFailedOfflineRetry =>
      'You\'re offline. Connect to the internet, then tap play.';

  @override
  String get playerLoadingLabel => 'Loading';

  @override
  String get playerPauseLabel => 'Pause';

  @override
  String get playerPlayLabel => 'Play';

  @override
  String playerAudioButtonLabel(String speed) {
    return 'Audio settings, playback speed $speed';
  }

  @override
  String get playerAudioOutputLabel => 'Audio output';

  @override
  String get playerAudioOutputUnavailable =>
      'Couldn\'t open audio output settings';

  @override
  String get audioSheetTitle => 'Audio';

  @override
  String get podcastSettingsDisplaySection => 'Display';

  @override
  String get audioSheetSpeedSection => 'Playback speed';

  @override
  String get audioSheetPodcastOverride => 'Custom for this podcast';

  @override
  String get audioSheetScopePodcast => 'This podcast only';

  @override
  String get audioSheetScopeGlobal => 'Applies to all podcasts';

  @override
  String get audioSheetEffectsSection => 'Effects';

  @override
  String get audioSheetSkipSilence => 'Shorten silences';

  @override
  String get audioSheetSkipSilenceCaption => 'Skips quiet gaps between words';

  @override
  String get audioSheetVoiceBoost => 'Voice boost';

  @override
  String get audioSheetVoiceBoostCaption => 'Makes quiet speech louder';

  @override
  String get playbackSpeedNormal => 'Normal';

  @override
  String get playerScrubSpeedHalf => 'Scrubbing (half speed)';

  @override
  String get playerScrubSpeedQuarter => 'Scrubbing (quarter speed)';

  @override
  String get playerScrubSpeedFine => 'Scrubbing (fine)';

  @override
  String playerNowPlayingLabel(String title, String podcast) {
    return 'Now playing: $title by $podcast';
  }

  @override
  String get podcastDetailFeedUrlMissing => 'Feed URL not available';

  @override
  String get podcastDetailFeedUrlMissingSubtitle =>
      'This podcast does not have a feed URL';

  @override
  String get podcastDetailLoadError => 'Failed to load episodes';

  @override
  String get podcastDetailRefreshFailed =>
      'Couldn\'t refresh episodes. Showing saved episodes.';

  @override
  String get podcastDetailUngrouped => 'Ungrouped';

  @override
  String get podcastDetailSubscribed => 'Subscribed';

  @override
  String get podcastDetailSubscribe => 'Subscribe';

  @override
  String get podcastDetailUnsubscribe => 'Unsubscribe';

  @override
  String get podcastDetailShareShort => 'Share';

  @override
  String get podcastDetailSearchTooltip => 'Search episodes';

  @override
  String get podcastDetailSearchHint => 'Search episodes';

  @override
  String get podcastDetailMoreTooltip => 'More';

  @override
  String get podcastDetailNoResults => 'No results found';

  @override
  String get podcastDetailNoMatchingEpisodes => 'No matching episodes';

  @override
  String get podcastDetailTryDifferentFilter => 'Try a different filter';

  @override
  String get podcastDetailNoEpisodes => 'No episodes found';

  @override
  String get podcastDetailPlaylistEmpty => 'This playlist has no episodes';

  @override
  String podcastDetailEpisodeCount(int count) {
    return '$count episodes';
  }

  @override
  String podcastDetailGroupCount(int count) {
    return '$count series';
  }

  @override
  String get podcastDetailOldestFirst => 'Oldest first';

  @override
  String get podcastDetailNewestFirst => 'Newest first';

  @override
  String episodePillDurationMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String get episodeFilterAll => 'All';

  @override
  String get episodeFilterUnplayed => 'Unplayed';

  @override
  String get episodeFilterInProgress => 'In Progress';

  @override
  String get episodeFilterPlayed => 'Played';

  @override
  String get episodeFilterDownloaded => 'Downloaded';

  @override
  String get episodeReplaceQueueTitle => 'Replace queue?';

  @override
  String get episodeReplaceQueueContent =>
      'Starting playback will replace your current queue with episodes from this list.';

  @override
  String get episodeClearQueueTitle => 'Clear queue?';

  @override
  String get episodeClearQueueContent =>
      'Starting playback will clear your current queue.';

  @override
  String get episodeReplace => 'Replace';

  @override
  String get downloadCancelled => 'Download cancelled';

  @override
  String get downloadRetrying => 'Retrying download';

  @override
  String get downloadStarted => 'Download started';

  @override
  String get downloadDeleteTitle => 'Delete download?';

  @override
  String get downloadDeleteContent => 'The downloaded file will be removed.';

  @override
  String get downloadDeleted => 'Download deleted';

  @override
  String get downloadKeep => 'Keep download';

  @override
  String get downloadKept =>
      'Download kept. It won\'t be removed automatically.';

  @override
  String get downloadOriginAuto => 'Auto-downloaded';

  @override
  String get downloadManageTitle => 'Manage Downloads';

  @override
  String get downloadScreenTitle => 'Downloads';

  @override
  String get downloadLoadError => 'Failed to load downloads';

  @override
  String get downloadBulkDeleteTooltip => 'Delete downloads';

  @override
  String get downloadBulkDeleteCompleted => 'Delete completed';

  @override
  String get downloadBulkDeleteQueued => 'Delete pending and paused';

  @override
  String get downloadBulkDeleteFailed => 'Delete failed and cancelled';

  @override
  String get downloadBulkDeleteAll => 'Delete all';

  @override
  String downloadBulkDeleteConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads will be deleted. This cannot be undone.',
      one: '1 download will be deleted. This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String downloadBulkDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted $count downloads',
      one: 'Deleted 1 download',
    );
    return '$_temp0';
  }

  @override
  String get downloadStatusDownloading => 'Downloading';

  @override
  String get downloadStatusPending => 'Pending';

  @override
  String get downloadStatusPaused => 'Paused';

  @override
  String get downloadStatusCompleted => 'Completed';

  @override
  String get downloadStatusFailed => 'Failed';

  @override
  String get downloadStatusCancelled => 'Cancelled';

  @override
  String get downloadEmptyTitle => 'No downloads';

  @override
  String downloadSectionCount(String status, int count) {
    return '$status ($count)';
  }

  @override
  String get downloadAllEpisodes => 'Download all episodes';

  @override
  String get downloadAllConfirmTitle => 'Download episodes?';

  @override
  String downloadAllConfirmContent(int count) {
    return 'Download $count episodes.';
  }

  @override
  String downloadAllLimitNote(int limit) {
    return 'Limited to first $limit episodes.';
  }

  @override
  String downloadAllQueued(int count) {
    return 'Queued $count downloads';
  }

  @override
  String get downloadCancelAll => 'Cancel downloads';

  @override
  String downloadCancelAllDone(int count) {
    return 'Cancelled $count downloads';
  }

  @override
  String get downloadResumeAll => 'Resume downloads';

  @override
  String downloadResumeAllDone(int count) {
    return 'Resumed $count downloads';
  }

  @override
  String get downloadsBatchLimitTitle => 'Max Batch Download';

  @override
  String get downloadsBatchLimitSubtitle =>
      'Maximum number of episodes to download at once';

  @override
  String get opmlImportTitle => 'Import Podcasts';

  @override
  String get opmlFileUnreadable => 'Couldn\'t read this file';

  @override
  String get opmlImportReadingFile => 'Reading file...';

  @override
  String get opmlPickerFileNotListed => 'Didn\'t see your file?';

  @override
  String get opmlPickerShowAllFiles => 'Show all files';

  @override
  String get opmlNoFeedsFound => 'No podcast feeds found in the file';

  @override
  String get opmlAlreadySubscribed => 'Already subscribed';

  @override
  String opmlImportSelected(int count) {
    return 'Import Selected ($count)';
  }

  @override
  String get smartPlaylistDailyNews => 'Daily News';

  @override
  String get smartPlaylistPrograms => 'Programs';

  @override
  String get smartPlaylistExtras => 'Extras';

  @override
  String get smartPlaylistOthers => 'Others';

  @override
  String get smartPlaylistSectionTitle => 'Smart Playlists';

  @override
  String get episodesLabel => 'Episodes';

  @override
  String get podcastDetailSeriesTab => 'Series';

  @override
  String get smartPlaylistsLabel => 'Smart Playlists';

  @override
  String get episodeDetails => 'Episode details';

  @override
  String get shareEpisode => 'Share episode';

  @override
  String get markAsPlayed => 'Mark as played';

  @override
  String get podcastOpenWebsite => 'Open website';

  @override
  String get podcastOpenWebsiteFailed => 'Couldn\'t open the website';

  @override
  String get podcastMarkAllPlayed => 'Mark all played';

  @override
  String get podcastMarkAllUnplayed => 'Mark all unplayed';

  @override
  String podcastMarkAllPlayedConfirm(int count) {
    return 'Mark all $count episodes of this podcast as played?';
  }

  @override
  String podcastMarkAllUnplayedConfirm(int count) {
    return 'Mark all $count episodes of this podcast as unplayed?';
  }

  @override
  String seriesMarkAllPlayedConfirm(int count) {
    return 'Mark all $count episodes of this series as played?';
  }

  @override
  String seriesMarkAllUnplayedConfirm(int count) {
    return 'Mark all $count episodes of this series as unplayed?';
  }

  @override
  String get podcastMarkAllFailed => 'Some episodes couldn\'t be updated';

  @override
  String get podcastMarkAllPlayedDone => 'Marked all episodes as played';

  @override
  String get podcastMarkAllUnplayedDone => 'Marked all episodes as unplayed';

  @override
  String get markAsUnplayed => 'Mark as unplayed';

  @override
  String get episodeMoreActions => 'More actions';

  @override
  String get addToQueue => 'Add to queue';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String groupEpisodeCount(int count) {
    return '$count episodes';
  }

  @override
  String groupDurationHoursMinutes(int hours, int minutes) {
    return '${hours}h${minutes}m';
  }

  @override
  String groupDurationMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String get seriesStatusUnplayed => 'Unplayed';

  @override
  String seriesStatusPartlyPlayed(int played, int total) {
    return '$played/$total played';
  }

  @override
  String get seriesStatusPlayed => 'Played';

  @override
  String get seriesViewArtwork => 'View series artwork';

  @override
  String seriesResumeEpisode(int number) {
    return 'Resume #$number';
  }

  @override
  String seriesPlayEpisode(int number) {
    return 'Play #$number';
  }

  @override
  String get playerTabNowPlaying => 'Now Playing';

  @override
  String get playerTabTranscript => 'Transcript';

  @override
  String get playerEpisodeDetails => 'Episode details';

  @override
  String get playerGoToPodcast => 'Go to podcast';

  @override
  String get playerMoreTooltip => 'More';

  @override
  String get playerTranscriptLoading => 'Loading transcript...';

  @override
  String get playerTranscriptEmpty => 'No transcript available';

  @override
  String get playerChaptersTitle => 'Chapters';

  @override
  String playerCurrentChapterLabel(int number, String title) {
    return 'Chapter $number: $title. Show chapter list';
  }

  @override
  String playerChapterItemLabel(int number, String title, String time) {
    return 'Chapter $number: $title, starts at $time';
  }

  @override
  String get playerTranscriptJumpToCurrent => 'Jump to current';

  @override
  String get episodeTranscriptAvailable => 'Transcript available';

  @override
  String get episodeNewLabel => 'New episode';

  @override
  String get episodePillCompleted => 'Completed';

  @override
  String episodePillRemaining(String time) {
    return '$time left';
  }

  @override
  String get podcastAutoDownloadTitle => 'Auto-download new episodes';

  @override
  String get podcastAutoDownloadSubtitle =>
      'Download new episodes automatically during background refresh';

  @override
  String get stationSectionTitle => 'Stations';

  @override
  String get stationNew => 'New Station';

  @override
  String get stationAdd => 'Add station';

  @override
  String get stationListLoadError => 'Couldn\'t load your stations.';

  @override
  String get stationShowAll => 'Show all';

  @override
  String get stationName => 'Station Name';

  @override
  String get stationNameHint => 'e.g., News, Tech, Comedy';

  @override
  String get stationPodcasts => 'Podcasts';

  @override
  String get stationFilters => 'Filters';

  @override
  String get stationPlaybackOrder => 'Playback Order';

  @override
  String get stationNewest => 'Newest first';

  @override
  String get stationOldest => 'Oldest first';

  @override
  String get stationFilterAll => 'All Episodes';

  @override
  String get stationFilterUnplayed => 'Unplayed';

  @override
  String get stationFilterInProgress => 'In Progress';

  @override
  String get stationFilterDownloaded => 'Downloaded Only';

  @override
  String get stationFilterFavorited => 'Favorites Only';

  @override
  String get stationFilterDuration => 'Duration';

  @override
  String stationFilterShorterThan(int minutes) {
    return 'Shorter than $minutes min';
  }

  @override
  String stationFilterLongerThan(int minutes) {
    return 'Longer than $minutes min';
  }

  @override
  String stationFilterPublishedWithin(int days) {
    return 'Published within $days days';
  }

  @override
  String stationLimitReached(int max) {
    return 'Station limit reached ($max)';
  }

  @override
  String get stationDeleteConfirm => 'Delete this station?';

  @override
  String stationEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
      zero: 'No episodes',
    );
    return '$_temp0';
  }

  @override
  String stationPodcastCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts',
      one: '1 podcast',
    );
    return '$_temp0';
  }

  @override
  String get stationEmpty => 'You\'re all caught up!';

  @override
  String get stationPlayAll => 'Play All';

  @override
  String get stationNoStationsYet => 'No stations yet. Tap + to create one.';

  @override
  String get stationNoSubscriptionsYet => 'No subscriptions yet.';

  @override
  String get stationEmptySubtitle =>
      'New episodes will appear here automatically.';

  @override
  String get stationEditTitle => 'Edit Station';

  @override
  String get stationLoadError => 'Couldn\'t load this station.';

  @override
  String stationDefaultName(int number) {
    return 'Station $number';
  }

  @override
  String get stationDelete => 'Delete Station';

  @override
  String get stationDeleteTitle => 'Delete Station';

  @override
  String get stationDeleteBody =>
      'Are you sure you want to delete this station? This cannot be undone.';

  @override
  String get stationFilterHideCompletedLabel => 'Hide completed episodes';

  @override
  String get stationFilterDownloadedLabel => 'Downloaded only';

  @override
  String get stationFilterFavoritedLabel => 'Favorited only';

  @override
  String get stationDurationFilter => 'Duration Filter';

  @override
  String get stationShorterThan => 'Shorter than';

  @override
  String get stationLongerThan => 'Longer than';

  @override
  String get stationDurationMinutesSuffix => 'min';

  @override
  String get stationEpisodeOrder => 'Episode Order';

  @override
  String get stationNewestFirst => 'Newest first';

  @override
  String get stationOldestFirst => 'Oldest first';

  @override
  String get stationEditTooltip => 'Edit station';

  @override
  String get stationNotFoundTitle => 'Station Not Found';

  @override
  String get stationNotFoundMessage => 'Station data not available';

  @override
  String get stationEpisodes => 'Episodes';

  @override
  String get stationLatestOnly => 'Latest only';

  @override
  String stationLatestN(int count) {
    return 'Latest $count';
  }

  @override
  String get stationAllEpisodes => 'All';

  @override
  String get stationEpisodeLimitLatestSegment => 'Latest N';

  @override
  String get stationEpisodeLimitStationSubtitle => 'Default for this station';

  @override
  String stationEpisodeLimitUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'episodes',
      one: 'episode',
    );
    return '$_temp0';
  }

  @override
  String get stationEpisodeLimitSet => 'Set';

  @override
  String get stationGroupByPodcast => 'Group by podcast';

  @override
  String get stationPodcastOrder => 'Podcast order';

  @override
  String get stationPodcastSortSubscribeOld => 'Subscribe (old)';

  @override
  String get stationPodcastSortSubscribeNew => 'Subscribe (new)';

  @override
  String get stationPodcastSortNameAz => 'Name A-Z';

  @override
  String get stationPodcastSortNameZa => 'Name Z-A';

  @override
  String get stationPodcastSortManual => 'Manual';

  @override
  String get stationReorder => 'Reorder';

  @override
  String get stationReorderDone => 'Done';

  @override
  String get stationSelectPodcasts => 'Select podcasts...';

  @override
  String stationSelectPodcastsCount(int selected, int total) {
    return '$selected / $total';
  }

  @override
  String get stationPickerTitle => 'Select Podcasts';

  @override
  String get stationPickerSearch => 'Search podcasts...';

  @override
  String stationPickerSubscribed(int count) {
    return '$count subscribed';
  }

  @override
  String stationPickerResults(int count) {
    return '$count results';
  }

  @override
  String get stationPickerSortNameAz => 'Name A-Z';

  @override
  String get stationPickerSortNameZa => 'Name Z-A';

  @override
  String get stationPickerSortRecentlySubscribed => 'Recently subscribed';

  @override
  String get stationPickerSortRecentlyUpdated => 'Recently updated';

  @override
  String stationDefault(String label) {
    return 'Default ($label)';
  }

  @override
  String get stationDefaultAll => 'Default (All)';

  @override
  String get commonGoBack => 'Go Back';

  @override
  String get deepLinkPodcastNotFound => 'Podcast not found';

  @override
  String get deepLinkEpisodeNotFound => 'Episode not found';

  @override
  String get deepLinkNetworkError => 'Could not load, check your connection';

  @override
  String get deepLinkLoading => 'Opening link...';

  @override
  String get sharePodcast => 'Share podcast';

  @override
  String get undo => 'Undo';

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get navSearch => 'Search';

  @override
  String get navLibrary => 'Library';

  @override
  String get navQueue => 'Queue';

  @override
  String get navSettings => 'Settings';

  @override
  String get playNext => 'Play next';

  @override
  String get downloadEpisode => 'Download episode';

  @override
  String get goToEpisode => 'Go to episode';

  @override
  String get removeDownload => 'Remove download';

  @override
  String get statsTimesCompleted => 'Times completed';

  @override
  String get statsTimesStarted => 'Times started';

  @override
  String get statsTotalListened => 'Total listened';

  @override
  String get statsRealtime => 'Realtime';

  @override
  String get statsFirstPlayed => 'First played';

  @override
  String get statsLastPlayed => 'Last played';

  @override
  String get statsNever => 'Never';

  @override
  String get commonCopiedToClipboard => 'Copied to clipboard';

  @override
  String get settingsPrivacyTitle => 'Privacy';

  @override
  String get settingsPrivacySubtitle => 'Control what data audiflow collects';

  @override
  String get settingsAnalyticsTitle => 'Share usage data';

  @override
  String get settingsAnalyticsSubtitle =>
      'Anonymous usage events help us improve audiflow. No ads, no personal data.';

  @override
  String get settingsDeveloperTitle => 'Developer';

  @override
  String get settingsDeveloperSubtitle => 'Presets and debug info';

  @override
  String get developerContributeLabel => 'Contribute presets';

  @override
  String get developerContributeRepo => 'How to ask questions and contribute';

  @override
  String get developerShowInfoTitle => 'Show developer info';

  @override
  String get developerShowInfoSubtitle =>
      'Display RSS feed URL and preset link in episode details';

  @override
  String get developerTestNotificationsTitle => 'Send test notifications';

  @override
  String get developerTestNotificationsSubtitle =>
      'Newest episode of each podcast, up to 3';

  @override
  String get developerDesignGalleryTitle => 'Design components';

  @override
  String get developerDesignGallerySubtitle => 'Preview redesign components';

  @override
  String get developerDesignGalleryToggleBrightness => 'Toggle light and dark';

  @override
  String get developerHapticsCatalogTitle => 'Haptics catalog';

  @override
  String get developerHapticsCatalogSubtitle => 'Play each haptic token';

  @override
  String get developerHapticsPlaysInReduced => 'Also in Reduced';

  @override
  String get developerHapticsSilentOnAndroid => 'Silent on Android';

  @override
  String get appearanceHaptics => 'Haptic feedback';

  @override
  String get settingsHapticsLevelOn => 'On';

  @override
  String get settingsHapticsLevelReduced => 'Reduced';

  @override
  String get settingsHapticsLevelOff => 'Off';

  @override
  String get settingsHapticsUnsupported =>
      'This device does not support haptic feedback';

  @override
  String developerTestNotificationsSent(int count) {
    return 'Sent $count test notifications';
  }

  @override
  String get developerTestNotificationsNone =>
      'No podcast episodes to notify about';

  @override
  String get developerTestNotificationsFailed =>
      'Failed to send test notifications';

  @override
  String get developerTestNotificationsPermissionDenied =>
      'Notifications are not allowed for this app';

  @override
  String get developerPatternsHeader => 'Presets';

  @override
  String get developerSectionLabel => 'Developer info';

  @override
  String get developerRssFeedUrl => 'RSS Feed URL';

  @override
  String get developerCopyLabel => 'Copy';

  @override
  String get developerPatternLabel => 'Preset';

  @override
  String get developerPatternNotDefined => 'Not defined — add one?';

  @override
  String get sleepTimerTitle => 'Sleep Timer';

  @override
  String get sleepTimerOff => 'Off';

  @override
  String get sleepTimerEndOfEpisode => 'End of episode';

  @override
  String get sleepTimerEndOfChapter => 'End of chapter';

  @override
  String get sleepTimerSetMinutes => 'Set minutes';

  @override
  String get sleepTimerSetEpisodes => 'Set episodes';

  @override
  String sleepTimerMinutesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerEpisodesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '$count episode',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerChipEpisodeEnd => 'Sleep · Episode end';

  @override
  String get sleepTimerChipChapterEnd => 'Sleep · Chapter end';

  @override
  String sleepTimerChipEpisodesLeft(int count) {
    return 'Sleep · $count eps left';
  }

  @override
  String get sleepTimerChipDurationPrefix => 'Sleep · ';

  @override
  String get sleepTimerShortEpisodeEnd => 'Episode end';

  @override
  String get sleepTimerShortChapterEnd => 'Chapter end';

  @override
  String sleepTimerShortEpisodesLeft(int count) {
    return '$count eps left';
  }

  @override
  String get sleepTimerFiredSnackbar => 'Sleep timer ended';

  @override
  String get sleepTimerCancelledSnackbar => 'Sleep timer cancelled';

  @override
  String get sleepTimerNumericMinutesTitle => 'Minutes';

  @override
  String get sleepTimerNumericEpisodesTitle => 'Episodes';

  @override
  String get sleepTimerStart => 'Start';

  @override
  String get sleepTimerIconLabel => 'Sleep timer';

  @override
  String get sleepTimerStopOnHeader => 'Stop on';

  @override
  String get sleepTimerStopAfterHeader => 'Stop after';

  @override
  String get sleepTimerEdit => 'Edit';

  @override
  String sleepTimerStatusDuration(String remaining, String time) {
    return 'Stopping in $remaining (at $time)';
  }

  @override
  String get sleepTimerStatusEndOfEpisode => 'Stops at end of episode';

  @override
  String get sleepTimerStatusEndOfChapter => 'Stops at end of chapter';

  @override
  String sleepTimerStatusEpisodesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes left',
      one: '$count episode left',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerSemanticsLabel(String status) {
    return 'Sleep timer, $status';
  }

  @override
  String sleepTimerSemanticsStatusAndTimeLeft(String status, String timeLeft) {
    return '$status, $timeLeft';
  }

  @override
  String get sleepTimerSemanticsEndOfEpisode => 'stops at end of episode';

  @override
  String get sleepTimerSemanticsEndOfChapter => 'stops at end of chapter';

  @override
  String sleepTimerSemanticsEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'stops after $count episodes',
      one: 'stops at end of this episode',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerSemanticsTimeLeft(String time) {
    return '$time left';
  }

  @override
  String sleepTimerSemanticsTimeLeftPlusEpisodes(String time, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more episodes',
      one: '1 more episode',
    );
    return '$time left, plus $_temp0';
  }

  @override
  String sleepTimerSpokenHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '$count hour',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerSpokenSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '$count second',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerSpokenHoursMinutes(String hours, String minutes) {
    return '$hours $minutes';
  }

  @override
  String get onboardingCarouselSkip => 'Skip';

  @override
  String get onboardingCarouselNext => 'Next';

  @override
  String get onboardingCarouselGetStarted => 'Get started';

  @override
  String get onboardingPageSearchTitle => 'Search, don\'t browse.';

  @override
  String get onboardingPageSearchBody =>
      'audiflow has no top-10 charts. Type a podcast name, host, or topic — and subscribe.';

  @override
  String get onboardingPageStationsTitle => 'Make stations.';

  @override
  String get onboardingPageStationsBody =>
      'Mix episodes from multiple podcasts. Try a Morning Commute station of news + tech.';

  @override
  String get onboardingPageSmartPlaylistsTitle => 'Smart playlists, by theme.';

  @override
  String get onboardingPageSmartPlaylistsBody =>
      'Episodes grouped by topic — interviews, deep dives, weekly recaps — curated by the audiflow community.';

  @override
  String get onboardingPageSyncTitle =>
      'Your podcasts and progress, on any device';

  @override
  String get onboardingSyncSubscriptions => 'Your subscriptions';

  @override
  String get onboardingSyncProgress => 'Play positions and played episodes';

  @override
  String get onboardingSyncStations => 'Stations';

  @override
  String get onboardingSyncNotSynced =>
      'Your queue and downloads stay separate on each device.';

  @override
  String get onboardingSyncPrivacy =>
      'Encrypted on your device. No account needed.';

  @override
  String get onboardingSyncStartTitle => 'This is my first device';

  @override
  String get onboardingSyncStartSubtitle => 'Start syncing from this device';

  @override
  String get onboardingSyncJoinTitle => 'I use audiflow on another device';

  @override
  String get onboardingSyncJoinSubtitle =>
      'Join with a QR code or recovery code';

  @override
  String get onboardingSyncLater => 'Set up later';

  @override
  String get onboardingSyncOnMessage =>
      'Sync is on for this device. You can change this in Settings.';

  @override
  String get syncIntroStartTitle => 'Start syncing from this device';

  @override
  String get syncIntroStartSubtitle => 'Choose this on your first device only';

  @override
  String get syncIntroJoinTitle => 'Join another device\'s sync';

  @override
  String get syncIntroJoinSubtitle =>
      'For your other devices, with a QR code or recovery code';

  @override
  String get syncIntroStarted =>
      'Sync is on. Add other devices from Settings > Sync Across Devices.';

  @override
  String get syncIntroClose => 'Close';

  @override
  String get gettingStartedTitle => 'Getting started';

  @override
  String get gettingStartedMigrateTitle => 'Migrate from another app';

  @override
  String get gettingStartedMigrateSubtitle =>
      'Bring your subscriptions from Apple Podcasts, Pocket Casts, and others.';

  @override
  String get gettingStartedSearchTitle => 'Find podcasts';

  @override
  String get gettingStartedSearchSubtitle =>
      'Search by name, host, or topic — audiflow has no charts.';

  @override
  String get gettingStartedStationsTitle => 'Stations';

  @override
  String get gettingStartedStationsSubtitle =>
      'Combine episodes from multiple podcasts into one playlist.';

  @override
  String get gettingStartedDeviceSyncTitle => 'Device sync';

  @override
  String get gettingStartedDeviceSyncSubtitle =>
      'Keep subscriptions, play positions, and stations the same on all your devices.';

  @override
  String get gettingStartedSmartPlaylistsTitle => 'Smart playlists';

  @override
  String get gettingStartedSmartPlaylistsSubtitle =>
      'Theme-based groupings curated by the community.';

  @override
  String get gettingStartedReplayCarousel => 'Show intro again';

  @override
  String get migrationGuideTitle => 'Migrate from another app';

  @override
  String get migrationImportCtaTitle => 'Already have an OPML file?';

  @override
  String get migrationImportCtaButton => 'Import it now';

  @override
  String get migrationImportLocationHint =>
      'You can import an OPML file any time from Settings > Storage & Data > Import Subscriptions.';

  @override
  String get migrationGuideIntro =>
      'Most podcast apps export your subscriptions as an OPML file. Get the file from your old app, then share it with audiflow.';

  @override
  String get migrationStepsLabel => 'Steps';

  @override
  String get migrationOpenLinkLabel => 'Open link';

  @override
  String get migrationApplePodcastsTitle => 'From Apple Podcasts';

  @override
  String get migrationApplePodcastsBody =>
      'Apple Podcasts has no built-in export. A community shortcut produces an OPML file you can share with audiflow.';

  @override
  String get migrationApplePodcastsIosLabel => 'On iPhone or iPad';

  @override
  String get migrationApplePodcastsIosStep1 =>
      'Open the shortcut link below on your iPhone or iPad.';

  @override
  String get migrationApplePodcastsIosStep2 =>
      'Tap \'Get Shortcut\' to add it to the Shortcuts app.';

  @override
  String get migrationApplePodcastsIosStep3 =>
      'Run the shortcut. It saves your subscriptions as an .opml file.';

  @override
  String get migrationApplePodcastsIosStep4 =>
      'Open the saved file and tap Share → audiflow.';

  @override
  String get migrationApplePodcastsMacLabel => 'On Mac';

  @override
  String get migrationApplePodcastsMacBody =>
      'The same shortcut runs on macOS. Advanced users can also extract feeds directly from the Apple Podcasts SQLite library.';

  @override
  String get migrationApplePodcastsOpenShortcut => 'Open community shortcut';

  @override
  String get migrationPocketCastsTitle => 'From Pocket Casts';

  @override
  String get migrationPocketCastsWebLabel => 'On the web';

  @override
  String get migrationPocketCastsWebStep1 =>
      'Open pocketcasts.com in a browser and sign in.';

  @override
  String get migrationPocketCastsWebStep2 =>
      'Go to Settings → Import & Export.';

  @override
  String get migrationPocketCastsWebStep3 =>
      'Choose Export OPML and download the file.';

  @override
  String get migrationPocketCastsWebStep4 =>
      'Open the file on your phone and share it with audiflow.';

  @override
  String get migrationPocketCastsAppLabel => 'In the mobile app';

  @override
  String get migrationPocketCastsAppBody =>
      'In the Pocket Casts app (iOS or Android): Profile → Settings → Import & Export → Export OPML.';

  @override
  String get migrationPocketCastsOpenWeb => 'Open Pocket Casts on web';

  @override
  String get migrationOvercastTitle => 'From Overcast';

  @override
  String get migrationOvercastBody =>
      'Overcast is iOS-only. Export from the web account page.';

  @override
  String get migrationOvercastStep1 => 'Open overcast.fm and sign in.';

  @override
  String get migrationOvercastStep2 =>
      'Scroll to the bottom of the Account page.';

  @override
  String get migrationOvercastStep3 =>
      'Tap \'Export OPML\' to download the file.';

  @override
  String get migrationOvercastStep4 =>
      'Share the file with audiflow from the Files app.';

  @override
  String get migrationOvercastOpen => 'Open Overcast on web';

  @override
  String get migrationCastboxTitle => 'From Castbox';

  @override
  String get migrationCastboxBody =>
      'In the Castbox app: Profile → Settings → Backup & Restore → Export. Then share the file with audiflow.';

  @override
  String get migrationSpotifyTitle => 'From Spotify';

  @override
  String get migrationSpotifyBody =>
      'Spotify does not support OPML export. You will need to find your podcasts again via search — open audiflow\'s Search tab and look up each show by name.';

  @override
  String get migrationOtherTitle => 'From other apps';

  @override
  String get migrationOtherBody =>
      'Look for \'Export OPML\' or \'Backup\' in your app\'s settings, then share the OPML file with audiflow.';

  @override
  String get settingsGettingStartedTitle => 'Getting Started';

  @override
  String get settingsGettingStartedSubtitle =>
      'Migrate from another app, learn the basics';

  @override
  String get forceUpdateDefaultTitle => 'Update Required';

  @override
  String get forceUpdateDefaultBody =>
      'A newer version of Audiflow is required to continue.';

  @override
  String get forceUpdateDefaultSoftBody =>
      'A newer version of Audiflow is available.';

  @override
  String get forceUpdateSecurityCriticalTitle => 'Security Update Required';

  @override
  String get forceUpdateSecurityCriticalBody =>
      'Please update Audiflow to address an important security issue.';

  @override
  String get forceUpdateSecurityCriticalSoftBody =>
      'An important security update is available.';

  @override
  String get forceUpdateBreakingChangeTitle => 'Update Required';

  @override
  String get forceUpdateBreakingChangeBody =>
      'Audiflow has changes that require an updated app to continue.';

  @override
  String get forceUpdateBreakingChangeSoftBody =>
      'An update with required changes is available.';

  @override
  String get forceUpdateOsDriftTitle => 'Update Required';

  @override
  String get forceUpdateOsDriftBody =>
      'Please update Audiflow to keep up with the latest platform requirements.';

  @override
  String get forceUpdateOsDriftSoftBody =>
      'A newer version is available with platform improvements.';

  @override
  String get forceUpdateMaintenanceTitle => 'Under Maintenance';

  @override
  String get forceUpdateMaintenanceBody =>
      'Audiflow is temporarily unavailable. Please try again later.';

  @override
  String get forceUpdateActionUpdateNow => 'Update now';

  @override
  String get forceUpdateActionLater => 'Later';

  @override
  String get forceUpdateActionRetry => 'Retry';

  @override
  String get forceUpdateActionQuit => 'Quit';

  @override
  String get consentTitle => 'Welcome to audiflow';

  @override
  String get consentIntro =>
      'Before you get started, here is how audiflow handles your data.';

  @override
  String get consentSummaryUsage =>
      'We collect anonymous usage and playback information to improve the app.';

  @override
  String get consentSummaryCrash =>
      'Crash and error reports are sent to help us fix bugs.';

  @override
  String get consentSummaryNoPii =>
      'We do not collect your name, email, or phone number.';

  @override
  String get consentSummaryOptOut =>
      'You can turn off analytics any time in Settings.';

  @override
  String get consentReadFullLink => 'Read full Privacy Policy';

  @override
  String get consentAgreeCheckbox =>
      'I have read and agree to the Privacy Policy';

  @override
  String get consentContinueButton => 'Continue';

  @override
  String get settingsPrivacyPolicyLinkTitle => 'Privacy Policy';

  @override
  String get settingsPrivacyPolicyLinkSubtitle => 'Read the full policy';

  @override
  String get parentalControlTitle => 'Parental Control';

  @override
  String get parentalControlEnable => 'Restricted Mode';

  @override
  String get parentalControlEnableSubtitle =>
      'Hide discovery and lock subscription changes';

  @override
  String get parentalControlPinSetupTitle => 'Set a PIN';

  @override
  String get parentalControlPinSetupSubtitle => 'Enter a 4-8 digit PIN';

  @override
  String get parentalControlSetupCompleteNotice =>
      'PIN saved. Restricted Mode is now on.';

  @override
  String get parentalControlPinConfirm => 'Confirm PIN';

  @override
  String get parentalControlPinChange => 'Change PIN';

  @override
  String get parentalControlPinNew => 'New PIN';

  @override
  String get parentalControlPinEntryReasonSubscribe =>
      'Subscribe to this podcast';

  @override
  String get parentalControlPinEntryReasonUnsubscribe =>
      'Unsubscribe from this podcast';

  @override
  String get parentalControlPinEntryReasonOpmlImport => 'Import OPML';

  @override
  String get parentalControlPinEntryReasonDeepLink => 'Open this link';

  @override
  String get parentalControlPinEntryReasonParentalSettings =>
      'Change Parental Control';

  @override
  String get parentalControlPinEntryReasonDeveloperSettings =>
      'Open Developer settings';

  @override
  String get parentalControlPinEntryReasonResetData => 'Reset all app data';

  @override
  String get parentalControlPinEntryHint => '4–8 digits';

  @override
  String get parentalControlPinEntryPrompt =>
      'Enter your Parental Control PIN to continue.';

  @override
  String parentalControlPinIncorrect(int remaining) {
    return 'Incorrect PIN. $remaining attempts remaining.';
  }

  @override
  String parentalControlLockoutCountdown(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get parentalControlPinSheetError =>
      'Could not verify PIN. Please try again.';

  @override
  String get parentalControlForgotPinBanner =>
      'Forgot your PIN? There is no in-app recovery. Uninstall and reinstall the app to clear the PIN — this also clears subscriptions, downloads, and history. Export your subscriptions to an OPML file first from Storage & Data, then re-import after reinstalling to restore them.';

  @override
  String get parentalControlHideExplicitToggle => 'Hide explicit episodes';

  @override
  String get parentalControlUnlockTimeoutLabel => 'Auto re-lock after';

  @override
  String get parentalControlSavePin => 'Save';

  @override
  String get parentalControlUnlock => 'Unlock';

  @override
  String get parentalControlCancel => 'Cancel';

  @override
  String get parentalControlSettingsUnavailable =>
      'Settings unavailable — restart the app.';

  @override
  String get parentalControlRestrictedRedirect =>
      'Restricted Mode is on. Open the gate from Settings.';

  @override
  String get parentalControlUnlockTimeout1Min => '1 min';

  @override
  String get parentalControlUnlockTimeout5Min => '5 min';

  @override
  String get parentalControlUnlockTimeout15Min => '15 min';

  @override
  String get parentalControlSettingsSaveError =>
      'Could not save the change. Please try again.';

  @override
  String get podcastSettingsSaveFailed => 'Couldn\'t save the setting.';

  @override
  String get parentalControlToggleFailed =>
      'Could not change the setting. Please try again.';

  @override
  String get parentalControlAccessDenied =>
      'Restricted Mode is on. Unlock from Settings to continue.';

  @override
  String get episodeDetailPlay => 'Play';

  @override
  String episodeDetailPlayWithDuration(String duration) {
    return 'Play · $duration';
  }

  @override
  String get episodeDetailResume => 'Resume';

  @override
  String get episodeDetailPause => 'Pause';

  @override
  String get episodeDetailPlayAgain => 'Play again';

  @override
  String get episodeDetailAbout => 'About this episode';

  @override
  String get episodeDetailShowMore => 'Show more';

  @override
  String get episodeDetailShowLess => 'Show less';

  @override
  String get episodeDetailPlaybackRecord => 'Playback history';

  @override
  String episodeDetailTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String get episodeDetailOpenPodcast => 'Open podcast';

  @override
  String get episodeDetailAddToEnd => 'Add to end of queue';

  @override
  String get carUpNextTab => 'Up Next';

  @override
  String get carInProgressTab => 'In Progress';

  @override
  String get carStationsTab => 'Stations';

  @override
  String get carLibraryTab => 'Library';

  @override
  String get carDownloadsTab => 'Downloads';

  @override
  String get carUpNextEmpty => 'Nothing up next';

  @override
  String get carStationsEmpty => 'No stations yet';

  @override
  String get carLibraryEmpty => 'No subscriptions yet';

  @override
  String get carDownloadsEmpty => 'No downloaded episodes';

  @override
  String get carPodcastEmpty => 'No episodes';

  @override
  String get carLoadFailed => 'Couldn\'t load this list';

  @override
  String get feedLinkAddByUrl => 'Add by RSS feed URL';

  @override
  String get feedLinkDialogHint => 'Feed URL or podcast link';

  @override
  String get feedLinkDialogInvalid =>
      'Enter a web link, such as https://example.com/feed.xml';

  @override
  String get feedLinkOpen => 'Open';

  @override
  String get feedLinkPanelTitle => 'Open podcast from this link';

  @override
  String feedLinkErrorUnsupported(String platform) {
    return '$platform links don\'t include an RSS feed. Paste the show\'s RSS feed URL instead.';
  }

  @override
  String get feedLinkErrorNotFound =>
      'Couldn\'t find an RSS feed for this podcast.';

  @override
  String get feedLinkErrorNotFeed => 'This link isn\'t a podcast RSS feed.';

  @override
  String get feedLinkErrorServer =>
      'The server couldn\'t return the feed. Try again later.';

  @override
  String get settingsDeviceSyncTitle => 'Sync Across Devices';

  @override
  String get settingsDeviceSyncSubtitle =>
      'Subscriptions and progress on all your devices';

  @override
  String get syncIntro =>
      'Keep subscriptions, play progress, and stations the same on all your devices. Your queue and downloads stay separate on each device. Everything is encrypted on the device; the sync server can\'t read it.';

  @override
  String get syncTurnOn => 'Turn On Sync';

  @override
  String get syncTurnOnSubtitle => 'Start with this device\'s library';

  @override
  String get syncJoin => 'Join from Another Device';

  @override
  String get syncJoinSubtitle => 'Scan a QR code or enter a recovery code';

  @override
  String get syncStatusHeader => 'Status';

  @override
  String get syncStatusOff => 'Off';

  @override
  String get syncStatusIdle => 'On';

  @override
  String get syncStatusConnecting => 'Connecting…';

  @override
  String get syncStatusConnected => 'Up to date';

  @override
  String get syncStatusRetrying => 'Can\'t reach the sync server. Retrying…';

  @override
  String get syncStatusFailed => 'Stopped';

  @override
  String get syncFailedRemoved =>
      'Another of your devices removed this one from sync. To sync it again, turn sync off, then join with the new code from one of your other devices.';

  @override
  String get syncFailedTooOld => 'Update Audiflow to keep syncing.';

  @override
  String get syncFailedSetup =>
      'Setup didn\'t finish. Turn sync off, then on again.';

  @override
  String get syncFailedUnreadable =>
      'A change from another device couldn\'t be read. Update Audiflow on all your devices.';

  @override
  String get syncFailedTooManyDevices =>
      'This sync already has as many devices as it can. Remove one from another device, then turn sync off here and join again.';

  @override
  String get syncFailedDeviceTaken =>
      'This device is still in this sync\'s device list from before. Remove it on another device, then turn sync off here and join again with the new code.';

  @override
  String get syncFailedOther =>
      'Sync stopped. It tries again when you next open the app.';

  @override
  String get syncAddDevice => 'Add a Device';

  @override
  String get syncAddDeviceSubtitle => 'Show the QR code and recovery code';

  @override
  String get syncDevicesHeader => 'Devices';

  @override
  String get syncDevicesEmpty => 'The list appears once this device connects.';

  @override
  String get syncThisDevice => 'This device';

  @override
  String get syncTurnOff => 'Turn Off Sync on This Device';

  @override
  String get syncTurnOffTitle => 'Turn off sync?';

  @override
  String get syncTurnOffContent =>
      'This device stops syncing and keeps its library as it is. Your other devices keep syncing.';

  @override
  String get syncTurnOffAction => 'Turn Off';

  @override
  String get syncActionFailed => 'Couldn\'t change sync. Try again.';

  @override
  String get syncQrInstructions =>
      'On the other device, open Settings > Sync Across Devices > Join from Another Device and scan this code.';

  @override
  String get syncRecoveryCodeHeader => 'Recovery Code';

  @override
  String get syncRecoveryCodeShow => 'Show Recovery Code';

  @override
  String get syncRecoveryCodeWarning =>
      'Anyone with this code or the QR code can read your synced data. Write it down and keep it private: it brings your library back if you lose all your devices.';

  @override
  String get syncJoinTitle => 'Join Sync';

  @override
  String get syncScanInstructions =>
      'Scan the QR code shown on your other device under Add a Device.';

  @override
  String get syncScanInvalid => 'That isn\'t an Audiflow sync code.';

  @override
  String get syncCameraUnavailable =>
      'The camera isn\'t available. Allow camera access in Settings, or enter the recovery code.';

  @override
  String get syncEnterCode => 'Enter Recovery Code';

  @override
  String get syncEnterCodeHint => 'XXXX-XXXX-…';

  @override
  String get syncEnterCodeInvalid =>
      'That code doesn\'t check out. Check each character and try again.';

  @override
  String get syncJoinConfirmTitle => 'Join sync?';

  @override
  String get syncJoinConfirmContent =>
      'This device\'s library merges with your other devices\'. Where they differ, the newer change wins, so podcasts unsubscribed on another device are unsubscribed here too.';

  @override
  String get syncJoinAction => 'Join';

  @override
  String get syncTurnOnConfirmTitle => 'Turn on sync?';

  @override
  String get syncTurnOnConfirmContent =>
      'A new sync starts with this device\'s library. If another device already syncs, join it instead.';

  @override
  String get syncTurnOnSplitTitle => 'Start a new sync?';

  @override
  String get syncTurnOnSplitContent =>
      'Your devices already sync together. Starting a new sync here separates this device from them: they stop sharing subscriptions, progress, and settings with it.\n\nTo sync with them again, choose Join Instead and scan the QR code from Add a Device on one of them.';

  @override
  String get syncTurnOnSplitAction => 'Start New Sync';

  @override
  String get syncTurnOnJoinInstead => 'Join Instead';

  @override
  String get syncDevicesFooter =>
      'Tap this device to rename it. Tap another device to remove it from sync, for example one you lost or sold.';

  @override
  String get syncDevicesFooterAlone => 'Tap this device to rename it.';

  @override
  String get syncRenameTitle => 'Name of This Device';

  @override
  String get syncRenameLabel => 'Name';

  @override
  String get syncRenameAction => 'Save';

  @override
  String get syncRenameFailed => 'Couldn\'t rename the device. Try again.';

  @override
  String syncRemoveTitle(String name) {
    return 'Remove “$name”?';
  }

  @override
  String get syncRemoveContent =>
      'It stops syncing. The QR code and recovery code change, so it can only join again with the new code: if you keep the recovery code, save the new one from Add a Device. Your other devices keep syncing.';

  @override
  String get syncRemoveAction => 'Remove';

  @override
  String get syncRemoveNeedsConnection =>
      'Removing a device needs a connection. Try again once sync is connected.';

  @override
  String syncRemoved(String name) {
    return 'Removed “$name”. The recovery code has changed.';
  }

  @override
  String get syncRemoveFailed => 'Couldn\'t remove the device. Try again.';
}
