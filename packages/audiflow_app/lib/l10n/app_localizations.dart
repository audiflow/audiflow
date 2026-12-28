import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  /// Common cancel action
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Common retry action
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Common clear action
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Common OK action
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Common delete action
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Common loading text
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// Feature not yet available
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get commonComingSoon;

  /// Common done action
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// User-facing message for a failure caused by no or unstable network connectivity
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect. Check your internet connection and try again.'**
  String get errorNetwork;

  /// User-facing fallback message for any unexpected failure; never shows internal error details
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again later.'**
  String get errorGeneric;

  /// User-facing message when the feed host answers that the feed is not found or not accessible (HTTP 4xx)
  ///
  /// In en, this message translates to:
  /// **'This feed is unavailable. The publisher may have moved or removed the show.'**
  String get errorFeedUnavailable;

  /// Settings screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Appearance category title
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceTitle;

  /// Appearance category subtitle
  ///
  /// In en, this message translates to:
  /// **'Theme, language, text size, haptics'**
  String get settingsAppearanceSubtitle;

  /// Playback category title
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlaybackTitle;

  /// Playback category subtitle
  ///
  /// In en, this message translates to:
  /// **'Speed, skipping, auto-complete'**
  String get settingsPlaybackSubtitle;

  /// Downloads category title
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get settingsDownloadsTitle;

  /// Downloads category subtitle
  ///
  /// In en, this message translates to:
  /// **'WiFi, auto-delete, concurrency'**
  String get settingsDownloadsSubtitle;

  /// Feed sync category title
  ///
  /// In en, this message translates to:
  /// **'Feed Sync'**
  String get settingsFeedSyncTitle;

  /// Feed sync category subtitle
  ///
  /// In en, this message translates to:
  /// **'Refresh interval, background sync'**
  String get settingsFeedSyncSubtitle;

  /// Storage category title
  ///
  /// In en, this message translates to:
  /// **'Storage & Data'**
  String get settingsStorageTitle;

  /// Storage category subtitle
  ///
  /// In en, this message translates to:
  /// **'Cache, OPML, data management'**
  String get settingsStorageSubtitle;

  /// About category title
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutTitle;

  /// About category subtitle
  ///
  /// In en, this message translates to:
  /// **'Version, licenses, support'**
  String get settingsAboutSubtitle;

  /// Parental control settings grid card title
  ///
  /// In en, this message translates to:
  /// **'Parental Control'**
  String get settingsParentalControlTitle;

  /// Parental control settings grid card subtitle
  ///
  /// In en, this message translates to:
  /// **'PIN, restricted mode, re-lock timer'**
  String get settingsParentalControlSubtitle;

  /// Theme mode section label
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get appearanceThemeMode;

  /// Light theme option
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceThemeLight;

  /// Dark theme option
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceThemeDark;

  /// System theme option
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceThemeSystem;

  /// Language setting label
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get appearanceLanguage;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get appearanceLanguageEnglish;

  /// Japanese language option
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get appearanceLanguageJapanese;

  /// Text size section label
  ///
  /// In en, this message translates to:
  /// **'Text Size'**
  String get appearanceTextSize;

  /// Small text size option
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get appearanceTextSmall;

  /// Medium text size option
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get appearanceTextMedium;

  /// Large text size option
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get appearanceTextLarge;

  /// Text size preview label
  ///
  /// In en, this message translates to:
  /// **'Preview text at current size'**
  String get appearancePreviewText;

  /// Playback speed setting label
  ///
  /// In en, this message translates to:
  /// **'Default Playback Speed'**
  String get playbackDefaultSpeed;

  /// Skip forward setting label
  ///
  /// In en, this message translates to:
  /// **'Skip Forward (seconds)'**
  String get playbackSkipForward;

  /// Skip backward setting label
  ///
  /// In en, this message translates to:
  /// **'Skip Backward (seconds)'**
  String get playbackSkipBackward;

  /// Auto-complete threshold label
  ///
  /// In en, this message translates to:
  /// **'Auto-Complete Threshold'**
  String get playbackAutoCompleteThreshold;

  /// Continuous playback setting title
  ///
  /// In en, this message translates to:
  /// **'Continuous Playback'**
  String get playbackContinuousTitle;

  /// Continuous playback setting subtitle
  ///
  /// In en, this message translates to:
  /// **'Auto-play the next episode in the queue'**
  String get playbackContinuousSubtitle;

  /// Auto-play order setting title
  ///
  /// In en, this message translates to:
  /// **'Auto-Play Order'**
  String get playbackAutoPlayOrderTitle;

  /// Auto-play order setting subtitle
  ///
  /// In en, this message translates to:
  /// **'Episode order when auto-queuing from a podcast list'**
  String get playbackAutoPlayOrderSubtitle;

  /// Auto-play order: chronological
  ///
  /// In en, this message translates to:
  /// **'Oldest First'**
  String get playbackAutoPlayOrderOldestFirst;

  /// Auto-play order: screen order
  ///
  /// In en, this message translates to:
  /// **'As Displayed'**
  String get playbackAutoPlayOrderAsDisplayed;

  /// Menu entry for play order preference
  ///
  /// In en, this message translates to:
  /// **'Play order'**
  String get playOrderMenuTitle;

  /// Menu entry for showing the podcast description
  ///
  /// In en, this message translates to:
  /// **'Podcast info'**
  String get podcastDetailDescriptionMenuTitle;

  /// Menu entry that opens the audio sheet for this podcast
  ///
  /// In en, this message translates to:
  /// **'Audio settings'**
  String get podcastDetailAudioSettingsMenuTitle;

  /// Title for the podcast description modal sheet
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get podcastDetailDescriptionSheetTitle;

  /// Shown when the podcast has no description
  ///
  /// In en, this message translates to:
  /// **'No description available'**
  String get podcastDetailNoDescription;

  /// Tooltip for the podcast settings icon button
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get podcastDetailSettingsTooltip;

  /// Title for the podcast settings modal sheet
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get podcastDetailSettingsSheetTitle;

  /// Podcast play order option inheriting the app-wide setting, showing the value it resolves to
  ///
  /// In en, this message translates to:
  /// **'Follow global setting ({resolvedOrder})'**
  String playOrderFollowGlobal(String resolvedOrder);

  /// Playlist or series play order option inheriting from the level above, showing the value it resolves to
  ///
  /// In en, this message translates to:
  /// **'Follow parent setting ({resolvedOrder})'**
  String playOrderFollowParent(String resolvedOrder);

  /// Play order: chronological
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get playOrderOldestFirst;

  /// Play order: screen order
  ///
  /// In en, this message translates to:
  /// **'As displayed'**
  String get playOrderAsDisplayed;

  /// Note under the As displayed play order option explaining it follows the list sort
  ///
  /// In en, this message translates to:
  /// **'Follows the list order (newest or oldest first)'**
  String get playOrderAsDisplayedSubtitle;

  /// Title for the notification interruption behavior setting
  ///
  /// In en, this message translates to:
  /// **'Notification Interruption'**
  String get playbackDuckInterruptionBehaviorTitle;

  /// Subtitle for the notification interruption behavior setting
  ///
  /// In en, this message translates to:
  /// **'How to react when a short sound (like a notification) plays'**
  String get playbackDuckInterruptionBehaviorSubtitle;

  /// Duck interruption option: keep playing at lower volume
  ///
  /// In en, this message translates to:
  /// **'Lower volume'**
  String get playbackDuckInterruptionBehaviorDuck;

  /// Duck interruption option: pause playback
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playbackDuckInterruptionBehaviorPause;

  /// WiFi-only downloads setting title
  ///
  /// In en, this message translates to:
  /// **'WiFi-Only Downloads'**
  String get downloadsWifiOnlyTitle;

  /// WiFi-only downloads subtitle
  ///
  /// In en, this message translates to:
  /// **'Only download episodes over WiFi'**
  String get downloadsWifiOnlySubtitle;

  /// Auto-delete setting title
  ///
  /// In en, this message translates to:
  /// **'Auto-Delete After Played'**
  String get downloadsAutoDeleteTitle;

  /// Auto-delete subtitle
  ///
  /// In en, this message translates to:
  /// **'Remove auto-downloaded episodes 24 hours after you finish them'**
  String get downloadsAutoDeleteSubtitle;

  /// Setting title for how many unplayed auto-downloads to keep per podcast
  ///
  /// In en, this message translates to:
  /// **'Auto-Download Keep Count'**
  String get downloadsKeepCountTitle;

  /// Setting subtitle for the auto-download keep count
  ///
  /// In en, this message translates to:
  /// **'Unplayed auto-downloaded episodes to keep per podcast; older ones are removed'**
  String get downloadsKeepCountSubtitle;

  /// Keep count choice in the picker
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String downloadsKeepCountOption(int count);

  /// Per-podcast keep count choice that follows the global setting
  ///
  /// In en, this message translates to:
  /// **'Default ({count})'**
  String downloadsKeepCountFollowGlobal(int count);

  /// Podcast settings row shown while auto-download is paused for inactivity
  ///
  /// In en, this message translates to:
  /// **'Auto-download paused'**
  String get podcastAutoDownloadPausedTitle;

  /// Explains why auto-download paused and how it resumes
  ///
  /// In en, this message translates to:
  /// **'Paused because you haven\'t played this podcast lately. Playing an episode resumes it.'**
  String get podcastAutoDownloadPausedSubtitle;

  /// Button that resumes paused auto-download
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get podcastAutoDownloadResume;

  /// Max concurrent downloads label
  ///
  /// In en, this message translates to:
  /// **'Max Concurrent Downloads'**
  String get downloadsMaxConcurrent;

  /// Auto-sync setting title
  ///
  /// In en, this message translates to:
  /// **'Auto-Sync'**
  String get feedSyncAutoSyncTitle;

  /// Auto-sync subtitle
  ///
  /// In en, this message translates to:
  /// **'Automatically refresh podcast feeds'**
  String get feedSyncAutoSyncSubtitle;

  /// Sync interval setting label
  ///
  /// In en, this message translates to:
  /// **'Sync Interval'**
  String get feedSyncInterval;

  /// 30 minute sync interval
  ///
  /// In en, this message translates to:
  /// **'30 min'**
  String get feedSyncInterval30min;

  /// 1 hour sync interval
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get feedSyncInterval1hour;

  /// 2 hours sync interval
  ///
  /// In en, this message translates to:
  /// **'2 hours'**
  String get feedSyncInterval2hours;

  /// 4 hours sync interval
  ///
  /// In en, this message translates to:
  /// **'4 hours'**
  String get feedSyncInterval4hours;

  /// WiFi-only sync setting title
  ///
  /// In en, this message translates to:
  /// **'WiFi-Only Sync'**
  String get feedSyncWifiOnlyTitle;

  /// WiFi-only sync subtitle
  ///
  /// In en, this message translates to:
  /// **'Only sync feeds over WiFi'**
  String get feedSyncWifiOnlySubtitle;

  /// Notify new episodes setting title
  ///
  /// In en, this message translates to:
  /// **'New episode notifications'**
  String get feedSyncNotifyNewEpisodesTitle;

  /// Notify new episodes setting subtitle
  ///
  /// In en, this message translates to:
  /// **'Show a notification when new episodes are found during background refresh'**
  String get feedSyncNotifyNewEpisodesSubtitle;

  /// 15 minute sync interval
  ///
  /// In en, this message translates to:
  /// **'Every 15 minutes'**
  String get feedSyncInterval15min;

  /// 3 hours sync interval
  ///
  /// In en, this message translates to:
  /// **'Every 3 hours'**
  String get feedSyncInterval3hours;

  /// 6 hours sync interval
  ///
  /// In en, this message translates to:
  /// **'Every 6 hours'**
  String get feedSyncInterval6hours;

  /// 12 hours sync interval
  ///
  /// In en, this message translates to:
  /// **'Every 12 hours'**
  String get feedSyncInterval12hours;

  /// Title for notification permission dialog
  ///
  /// In en, this message translates to:
  /// **'Permission required'**
  String get notificationPermissionRequiredTitle;

  /// Body for notification permission dialog
  ///
  /// In en, this message translates to:
  /// **'Notification permission was denied. Please enable it in system settings.'**
  String get notificationPermissionRequiredMessage;

  /// Button to open system settings for permissions
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get notificationPermissionOpenSettings;

  /// Image cache setting title
  ///
  /// In en, this message translates to:
  /// **'Image Cache'**
  String get storageImageCache;

  /// Image cache subtitle
  ///
  /// In en, this message translates to:
  /// **'Clear temporary files and cached images'**
  String get storageImageCacheSubtitle;

  /// Clear cache button label
  ///
  /// In en, this message translates to:
  /// **'Clear Cache'**
  String get storageClearCache;

  /// Clear cache dialog title
  ///
  /// In en, this message translates to:
  /// **'Clear Cache?'**
  String get storageClearCacheTitle;

  /// Clear cache dialog content
  ///
  /// In en, this message translates to:
  /// **'This will delete all temporary files and cached images. They will be re-downloaded as needed.'**
  String get storageClearCacheContent;

  /// Cache cleared snackbar
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get storageCacheCleared;

  /// Stream cache setting title
  ///
  /// In en, this message translates to:
  /// **'Playback Cache'**
  String get storageStreamCache;

  /// Stream cache subtitle
  ///
  /// In en, this message translates to:
  /// **'{size} of {limit} used. Audio kept while streaming; downloads are not included.'**
  String storageStreamCacheSubtitle(String size, String limit);

  /// Stream cache subtitle while the size is unknown
  ///
  /// In en, this message translates to:
  /// **'Audio kept while streaming; downloads are not included.'**
  String get storageStreamCacheSubtitleNoSize;

  /// Clear stream cache dialog title
  ///
  /// In en, this message translates to:
  /// **'Clear Playback Cache?'**
  String get storageClearStreamCacheTitle;

  /// Clear stream cache dialog content
  ///
  /// In en, this message translates to:
  /// **'Audio kept from streamed episodes will be fetched again when you play them. Downloads are not affected.'**
  String get storageClearStreamCacheContent;

  /// Stream cache cleared snackbar
  ///
  /// In en, this message translates to:
  /// **'Playback cache cleared'**
  String get storageStreamCacheCleared;

  /// Stream cache clear failure snackbar
  ///
  /// In en, this message translates to:
  /// **'Could not clear the playback cache'**
  String get storageStreamCacheClearFailed;

  /// Podcast cache setting title
  ///
  /// In en, this message translates to:
  /// **'Podcast Cache'**
  String get storagePodcastCache;

  /// Podcast cache setting subtitle
  ///
  /// In en, this message translates to:
  /// **'Clear smart playlist groupings and force feed re-sync'**
  String get storagePodcastCacheSubtitle;

  /// Clear podcast cache dialog title
  ///
  /// In en, this message translates to:
  /// **'Clear Podcast Cache?'**
  String get storageClearPodcastCacheTitle;

  /// Clear podcast cache dialog content
  ///
  /// In en, this message translates to:
  /// **'This will reset smart playlist groupings and re-download feeds on next visit. Your play history and preferences are kept.'**
  String get storageClearPodcastCacheContent;

  /// Podcast cache cleared snackbar
  ///
  /// In en, this message translates to:
  /// **'Podcast cache cleared'**
  String get storagePodcastCacheCleared;

  /// Search history setting title
  ///
  /// In en, this message translates to:
  /// **'Search History'**
  String get storageSearchHistory;

  /// Search history subtitle
  ///
  /// In en, this message translates to:
  /// **'Clear search suggestions'**
  String get storageSearchHistorySubtitle;

  /// Clear search history dialog title
  ///
  /// In en, this message translates to:
  /// **'Clear Search History?'**
  String get storageClearSearchHistoryTitle;

  /// Clear search history dialog content
  ///
  /// In en, this message translates to:
  /// **'This will remove all saved search suggestions.'**
  String get storageClearSearchHistoryContent;

  /// Search history cleared snackbar
  ///
  /// In en, this message translates to:
  /// **'Search history cleared'**
  String get storageSearchHistoryCleared;

  /// Export subscriptions setting title
  ///
  /// In en, this message translates to:
  /// **'Export Subscriptions'**
  String get storageExportTitle;

  /// Export subscriptions subtitle
  ///
  /// In en, this message translates to:
  /// **'Save subscriptions as OPML file'**
  String get storageExportSubtitle;

  /// Export button label
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get storageExport;

  /// Empty export snackbar
  ///
  /// In en, this message translates to:
  /// **'No subscriptions to export'**
  String get storageExportEmpty;

  /// Export success snackbar
  ///
  /// In en, this message translates to:
  /// **'Subscriptions exported'**
  String get storageExportSuccess;

  /// Export error snackbar
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get storageExportError;

  /// Title of the tile that saves a backup of all user data to a file
  ///
  /// In en, this message translates to:
  /// **'Export Backup'**
  String get storageBackupExportTitle;

  /// Subtitle of the backup export tile
  ///
  /// In en, this message translates to:
  /// **'Save subscriptions, progress, stations, and settings to a file'**
  String get storageBackupExportSubtitle;

  /// Snackbar after the backup file was shared or saved
  ///
  /// In en, this message translates to:
  /// **'Backup exported'**
  String get storageBackupExportSuccess;

  /// Snackbar after export when some subscribed podcasts had no stable key yet and were left out
  ///
  /// In en, this message translates to:
  /// **'Backup exported. {count, plural, =1{1 podcast was} other{{count} podcasts were}} left out because its feed has not loaded yet; refresh it and export again'**
  String storageBackupExportPartial(int count);

  /// Snackbar when building or sharing the backup file failed
  ///
  /// In en, this message translates to:
  /// **'Could not create the backup. Your data was not changed'**
  String get storageBackupExportError;

  /// Title of the tile that restores user data from a backup file
  ///
  /// In en, this message translates to:
  /// **'Restore from Backup'**
  String get storageBackupRestoreTitle;

  /// Subtitle of the backup restore tile
  ///
  /// In en, this message translates to:
  /// **'Merge a backup file into this device'**
  String get storageBackupRestoreSubtitle;

  /// Button that picks a backup file to restore
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get storageBackupRestore;

  /// Error when the picked file is not a backup
  ///
  /// In en, this message translates to:
  /// **'This is not an Audiflow backup file'**
  String get storageBackupNotABackup;

  /// Error when the backup file is truncated or fails its checksum
  ///
  /// In en, this message translates to:
  /// **'The backup file is damaged'**
  String get storageBackupDamaged;

  /// Error when the backup format is newer than this app
  ///
  /// In en, this message translates to:
  /// **'This file was made by a newer version of Audiflow. Please update the app'**
  String get storageBackupTooNew;

  /// Error when the picked file could not be read at all
  ///
  /// In en, this message translates to:
  /// **'Could not read the file'**
  String get storageBackupUnreadable;

  /// Title of the screen that confirms a restore
  ///
  /// In en, this message translates to:
  /// **'Restore Backup'**
  String get backupRestoreConfirmTitle;

  /// When and where the backup was made
  ///
  /// In en, this message translates to:
  /// **'Created {date} on {platform}'**
  String backupRestoreCreated(String date, String platform);

  /// Podcast count in a backup
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 podcast} other{{count} podcasts}}'**
  String backupRestorePodcasts(int count);

  /// Episode count in a backup
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode with progress} other{{count} episodes with progress}}'**
  String backupRestoreEpisodes(int count);

  /// Station count in a backup
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 station} other{{count} stations}}'**
  String backupRestoreStations(int count);

  /// Explains that restore merges rather than replaces
  ///
  /// In en, this message translates to:
  /// **'Restoring merges the backup into this device. Anything changed here more recently than the backup stays. To start from the backup alone, reset all data first.'**
  String get backupRestoreMergeNote;

  /// Button that starts the restore
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// Snackbar after a successful restore
  ///
  /// In en, this message translates to:
  /// **'Backup restored. Podcasts update as their feeds load'**
  String get backupRestoreSuccess;

  /// Snackbar when the restore failed; retrying the same file is safe
  ///
  /// In en, this message translates to:
  /// **'Restore did not finish. Try again'**
  String get backupRestoreFailed;

  /// Shown once at launch after the app restored the data the OS carried over from the previous device
  ///
  /// In en, this message translates to:
  /// **'Your data was carried over from your previous device'**
  String get continuityRestoreNotice;

  /// PIN sheet headline when restoring a backup
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get parentalControlPinEntryReasonRestoreBackup;

  /// PIN sheet headline when joining device sync
  ///
  /// In en, this message translates to:
  /// **'Join sync from another device'**
  String get parentalControlPinEntryReasonSyncJoin;

  /// Import subscriptions setting title
  ///
  /// In en, this message translates to:
  /// **'Import Subscriptions'**
  String get storageImportTitle;

  /// Import subscriptions subtitle
  ///
  /// In en, this message translates to:
  /// **'Import from OPML file'**
  String get storageImportSubtitle;

  /// Import button label
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get storageImport;

  /// Danger zone section title
  ///
  /// In en, this message translates to:
  /// **'Danger Zone'**
  String get storageDangerZone;

  /// Reset data setting title
  ///
  /// In en, this message translates to:
  /// **'Reset All Data'**
  String get storageResetTitle;

  /// Reset data subtitle
  ///
  /// In en, this message translates to:
  /// **'Delete all data and reset app to initial state'**
  String get storageResetSubtitle;

  /// Reset dialog title
  ///
  /// In en, this message translates to:
  /// **'Reset All Data?'**
  String get storageResetDialogTitle;

  /// Reset dialog content
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete all your data including subscriptions, downloads, playback history, and settings.'**
  String get storageResetDialogContent;

  /// Reset confirmation prompt
  ///
  /// In en, this message translates to:
  /// **'Type RESET to confirm:'**
  String get storageResetTypeConfirm;

  /// Reset button label
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get storageResetButton;

  /// Reset complete snackbar
  ///
  /// In en, this message translates to:
  /// **'Data reset complete'**
  String get storageResetComplete;

  /// Reset failed snackbar
  ///
  /// In en, this message translates to:
  /// **'Reset failed'**
  String get storageResetFailed;

  /// Import complete dialog title
  ///
  /// In en, this message translates to:
  /// **'Import Complete'**
  String get storageImportComplete;

  /// Import success count
  ///
  /// In en, this message translates to:
  /// **'Imported {count} podcasts'**
  String storageImportedCount(int count);

  /// Already subscribed count
  ///
  /// In en, this message translates to:
  /// **'{count} already subscribed'**
  String storageAlreadySubscribedCount(int count);

  /// Import failure count
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String storageFailedCount(int count);

  /// Version label
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// Licenses label
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get aboutLicenses;

  /// Send feedback label
  ///
  /// In en, this message translates to:
  /// **'Send Feedback'**
  String get aboutSendFeedback;

  /// Snackbar when launching the feedback URL fails
  ///
  /// In en, this message translates to:
  /// **'Could not open the feedback page'**
  String get aboutSendFeedbackLaunchFailed;

  /// Rate app label
  ///
  /// In en, this message translates to:
  /// **'Rate the App'**
  String get aboutRateApp;

  /// Snackbar when launching the store URL fails
  ///
  /// In en, this message translates to:
  /// **'Could not open the store'**
  String get aboutRateAppLaunchFailed;

  /// Title of the auto-shown rate prompt
  ///
  /// In en, this message translates to:
  /// **'Enjoying audiflow?'**
  String get reviewPromptTitle;

  /// Body of the auto-shown rate prompt
  ///
  /// In en, this message translates to:
  /// **'If audiflow has earned a spot on your phone, a quick rating helps other listeners discover it.'**
  String get reviewPromptBody;

  /// Primary action: open the store listing now
  ///
  /// In en, this message translates to:
  /// **'Rate now'**
  String get reviewPromptRateNow;

  /// Defer the prompt; ask again after the next milestone
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get reviewPromptLater;

  /// Permanently silence the auto-prompt
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again'**
  String get reviewPromptDontAskAgain;

  /// Library screen title
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// Sync result with errors
  ///
  /// In en, this message translates to:
  /// **'Synced {successCount} feeds, {errorCount} failed'**
  String librarySyncResult(int successCount, int errorCount);

  /// Sync success message
  ///
  /// In en, this message translates to:
  /// **'Synced {count} feeds'**
  String librarySyncSuccess(int count);

  /// Library section title for in-progress episodes
  ///
  /// In en, this message translates to:
  /// **'Continue listening'**
  String get libraryContinueListening;

  /// Accessibility label of the dot on a Library row with episodes since the last visit
  ///
  /// In en, this message translates to:
  /// **'New episodes'**
  String get libraryNewEpisodes;

  /// Hint of the field that filters the Library's podcasts by title or author
  ///
  /// In en, this message translates to:
  /// **'Filter podcasts'**
  String get libraryFilterHint;

  /// Shown when the Library filter matches no podcast
  ///
  /// In en, this message translates to:
  /// **'No podcasts match'**
  String get libraryFilterNoMatch;

  /// Library section title for subscribed podcasts
  ///
  /// In en, this message translates to:
  /// **'Podcasts'**
  String get libraryPodcastsSection;

  /// When the podcast last got a new episode
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String libraryUpdatedOn(String date);

  /// Empty library title
  ///
  /// In en, this message translates to:
  /// **'No subscriptions yet'**
  String get libraryEmpty;

  /// Empty library subtitle
  ///
  /// In en, this message translates to:
  /// **'Search for podcasts and subscribe to see them here'**
  String get libraryEmptySubtitle;

  /// Library load error message
  ///
  /// In en, this message translates to:
  /// **'Failed to load subscriptions'**
  String get libraryLoadError;

  /// Sort podcasts by latest episode date
  ///
  /// In en, this message translates to:
  /// **'Latest episode'**
  String get librarySortByLatestEpisode;

  /// Sort podcasts by subscription date
  ///
  /// In en, this message translates to:
  /// **'Subscription date'**
  String get librarySortBySubscribedAt;

  /// Sort podcasts alphabetically
  ///
  /// In en, this message translates to:
  /// **'Alphabetical'**
  String get librarySortByAlphabetical;

  /// Tooltip for the podcast sort menu button
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get librarySortTooltip;

  /// Search screen title
  ///
  /// In en, this message translates to:
  /// **'Search Podcasts'**
  String get searchTitle;

  /// Search input hint
  ///
  /// In en, this message translates to:
  /// **'Search podcasts...'**
  String get searchHint;

  /// Search initial state title
  ///
  /// In en, this message translates to:
  /// **'Search for podcasts'**
  String get searchInitialTitle;

  /// Search initial state subtitle
  ///
  /// In en, this message translates to:
  /// **'Enter a keyword to discover podcasts'**
  String get searchInitialSubtitle;

  /// Search empty state title
  ///
  /// In en, this message translates to:
  /// **'No podcasts found'**
  String get searchEmpty;

  /// Search empty state subtitle
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get searchEmptySubtitle;

  /// Network unavailable error
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Check your internet connection.'**
  String get searchErrorUnavailable;

  /// Search timeout error
  ///
  /// In en, this message translates to:
  /// **'Search timed out. Please try again.'**
  String get searchErrorTimeout;

  /// Rate limit error
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a moment.'**
  String get searchErrorRateLimit;

  /// Invalid search term error
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid search term.'**
  String get searchErrorInvalid;

  /// Generic search error
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get searchErrorGeneric;

  /// Inline error banner when refresh fails but previous results exist
  ///
  /// In en, this message translates to:
  /// **'Search failed. Showing previous results.'**
  String get searchErrorBanner;

  /// Accessibility label for search refresh progress indicator
  ///
  /// In en, this message translates to:
  /// **'Loading new results'**
  String get searchRefreshingLabel;

  /// Label for search region picker
  ///
  /// In en, this message translates to:
  /// **'Search Region'**
  String get searchRegionLabel;

  /// Current search region indicator
  ///
  /// In en, this message translates to:
  /// **'Searching in {country}'**
  String searchRegionCurrent(String country);

  /// Title for region picker bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Select Region'**
  String get searchRegionPickerTitle;

  /// Subtitle for region picker
  ///
  /// In en, this message translates to:
  /// **'iTunes store to search for podcasts'**
  String get searchRegionPickerSubtitle;

  /// Queue screen title, and the heading of Android Auto's queue list
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueTitle;

  /// Up next section header
  ///
  /// In en, this message translates to:
  /// **'UP NEXT'**
  String get queueUpNext;

  /// Swipe and accessibility action removing an episode from the queue
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get queueRemove;

  /// Accessibility label of the downloaded indicator on a queue row
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get queueDownloadedLabel;

  /// Queue row long-press menu item: start a download
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get queueMenuDownload;

  /// Queue row long-press menu item: pause the running download
  ///
  /// In en, this message translates to:
  /// **'Pause download'**
  String get queueMenuPauseDownload;

  /// Queue row long-press menu item: resume a paused download
  ///
  /// In en, this message translates to:
  /// **'Resume download'**
  String get queueMenuResumeDownload;

  /// Queue row long-press menu item: cancel a waiting download
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get queueMenuCancelDownload;

  /// Queue row long-press menu item: retry a failed download
  ///
  /// In en, this message translates to:
  /// **'Retry download'**
  String get queueMenuRetryDownload;

  /// Queue row long-press menu item: delete the downloaded file
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get queueMenuDeleteDownload;

  /// Queue row swipe action: start a download
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get queueSwipeDownload;

  /// Queue row swipe action: pause the running download
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get queueSwipePause;

  /// Queue row swipe action: resume a paused download
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get queueSwipeResume;

  /// Queue row swipe action: cancel a waiting download
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get queueSwipeCancel;

  /// Queue row swipe action: retry a failed download
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get queueSwipeRetry;

  /// Queue row swipe action: delete the downloaded file
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get queueSwipeDelete;

  /// Empty queue title
  ///
  /// In en, this message translates to:
  /// **'Queue is empty'**
  String get queueEmpty;

  /// Empty queue subtitle
  ///
  /// In en, this message translates to:
  /// **'Add episodes to your queue from the library or podcast pages'**
  String get queueEmptySubtitle;

  /// Queue load error message
  ///
  /// In en, this message translates to:
  /// **'Failed to load queue'**
  String get queueLoadError;

  /// Clear queue tooltip
  ///
  /// In en, this message translates to:
  /// **'Clear queue'**
  String get queueClearTooltip;

  /// Clear queue confirmation
  ///
  /// In en, this message translates to:
  /// **'Confirm?'**
  String get queueClearConfirm;

  /// Menu action to queue this episode and the ones after it in the list to play next
  ///
  /// In en, this message translates to:
  /// **'Play next from here'**
  String get playNextFromHere;

  /// Menu action to add this episode and the ones after it in the list to the end of the queue
  ///
  /// In en, this message translates to:
  /// **'Add to queue from here'**
  String get addToQueueFromHere;

  /// Snackbar after queuing several episodes to play next
  ///
  /// In en, this message translates to:
  /// **'{count} episodes playing next'**
  String queuePlayingNextCount(int count);

  /// Snackbar after adding several episodes to the queue
  ///
  /// In en, this message translates to:
  /// **'Added {count} episodes to queue'**
  String queueAddedToQueueCount(int count);

  /// Added to queue snackbar
  ///
  /// In en, this message translates to:
  /// **'Added to queue'**
  String get queueAddedToQueue;

  /// Playing next snackbar
  ///
  /// In en, this message translates to:
  /// **'Playing next'**
  String get queuePlayingNext;

  /// Add to queue button tooltip
  ///
  /// In en, this message translates to:
  /// **'Add to queue (long press for Play Next)'**
  String get queueAddToQueueTooltip;

  /// Close player accessibility label
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get playerCloseLabel;

  /// Now playing title
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get playerNowPlaying;

  /// No audio playing message
  ///
  /// In en, this message translates to:
  /// **'No audio playing'**
  String get playerNoAudio;

  /// Episode artwork accessibility label
  ///
  /// In en, this message translates to:
  /// **'Episode artwork'**
  String get playerArtworkLabel;

  /// Button on the temporary pill shown after a seek jump; returns to the position before the jump
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get playerSeekUndoGoBack;

  /// Accessibility label for the close button on the go-back pill
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get playerSeekUndoDismiss;

  /// Rewind accessibility label
  ///
  /// In en, this message translates to:
  /// **'Rewind {seconds} seconds'**
  String playerRewindLabel(int seconds);

  /// Forward accessibility label
  ///
  /// In en, this message translates to:
  /// **'Forward {seconds} seconds'**
  String playerForwardLabel(int seconds);

  /// Mini player subtitle when an episode failed to load or play
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this episode'**
  String get playerLoadFailed;

  /// Full player notice when an episode failed to load or play
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this episode. Tap play to try again.'**
  String get playerLoadFailedRetry;

  /// Mini player subtitle when an episode failed to load and the device has no network
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get playerLoadFailedOffline;

  /// Full player notice when an episode failed to load and the device has no network
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Connect to the internet, then tap play.'**
  String get playerLoadFailedOfflineRetry;

  /// Loading accessibility label
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get playerLoadingLabel;

  /// Pause accessibility label
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPauseLabel;

  /// Play accessibility label
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlayLabel;

  /// Accessibility label for the full player's Audio button; speed is pre-formatted like 1.3x
  ///
  /// In en, this message translates to:
  /// **'Audio settings, playback speed {speed}'**
  String playerAudioButtonLabel(String speed);

  /// Tooltip and accessibility label for the full player's button that opens the system audio output picker
  ///
  /// In en, this message translates to:
  /// **'Audio output'**
  String get playerAudioOutputLabel;

  /// Snackbar shown when neither the system output picker nor Bluetooth settings could be opened
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open audio output settings'**
  String get playerAudioOutputUnavailable;

  /// Title of the player's audio settings sheet
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audioSheetTitle;

  /// Podcast settings sheet section holding display options (hide explicit)
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get podcastSettingsDisplaySection;

  /// Section heading for playback speed in the audio sheet
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get audioSheetSpeedSection;

  /// Switch at the top of the audio sheet that makes its settings apply to one podcast only
  ///
  /// In en, this message translates to:
  /// **'Custom for this podcast'**
  String get audioSheetPodcastOverride;

  /// Caption under the per-podcast switch when it is on
  ///
  /// In en, this message translates to:
  /// **'This podcast only'**
  String get audioSheetScopePodcast;

  /// Caption under the per-podcast switch when it is off
  ///
  /// In en, this message translates to:
  /// **'Applies to all podcasts'**
  String get audioSheetScopeGlobal;

  /// Section heading for silence skipping and voice boost in the audio sheet (Android only)
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get audioSheetEffectsSection;

  /// Switch that skips silent passages during playback
  ///
  /// In en, this message translates to:
  /// **'Shorten silences'**
  String get audioSheetSkipSilence;

  /// Caption under the silence skipping switch
  ///
  /// In en, this message translates to:
  /// **'Skips quiet gaps between words'**
  String get audioSheetSkipSilenceCaption;

  /// Switch that raises playback loudness so speech is easier to hear
  ///
  /// In en, this message translates to:
  /// **'Voice boost'**
  String get audioSheetVoiceBoost;

  /// Caption under the voice boost switch
  ///
  /// In en, this message translates to:
  /// **'Makes quiet speech louder'**
  String get audioSheetVoiceBoostCaption;

  /// Chip label for normal (1.0x) playback speed
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get playbackSpeedNormal;

  /// Seek bar label while scrubbing at half speed
  ///
  /// In en, this message translates to:
  /// **'Scrubbing (half speed)'**
  String get playerScrubSpeedHalf;

  /// Seek bar label while scrubbing at quarter speed
  ///
  /// In en, this message translates to:
  /// **'Scrubbing (quarter speed)'**
  String get playerScrubSpeedQuarter;

  /// Seek bar label while scrubbing at one-eighth speed
  ///
  /// In en, this message translates to:
  /// **'Scrubbing (fine)'**
  String get playerScrubSpeedFine;

  /// Mini player accessibility label
  ///
  /// In en, this message translates to:
  /// **'Now playing: {title} by {podcast}'**
  String playerNowPlayingLabel(String title, String podcast);

  /// Feed URL missing title
  ///
  /// In en, this message translates to:
  /// **'Feed URL not available'**
  String get podcastDetailFeedUrlMissing;

  /// Feed URL missing subtitle
  ///
  /// In en, this message translates to:
  /// **'This podcast does not have a feed URL'**
  String get podcastDetailFeedUrlMissingSubtitle;

  /// Episode load error
  ///
  /// In en, this message translates to:
  /// **'Failed to load episodes'**
  String get podcastDetailLoadError;

  /// Snackbar on the podcast page when the feed refresh fails but stored episodes are listed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh episodes. Showing saved episodes.'**
  String get podcastDetailRefreshFailed;

  /// Ungrouped playlist label
  ///
  /// In en, this message translates to:
  /// **'Ungrouped'**
  String get podcastDetailUngrouped;

  /// Subscribed button label
  ///
  /// In en, this message translates to:
  /// **'Subscribed'**
  String get podcastDetailSubscribed;

  /// Subscribe button label
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get podcastDetailSubscribe;

  /// Podcast detail menu entry that unsubscribes
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe'**
  String get podcastDetailUnsubscribe;

  /// Short share label for the podcast detail menu tile
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get podcastDetailShareShort;

  /// Tooltip for the search button in the podcast detail navigation
  ///
  /// In en, this message translates to:
  /// **'Search episodes'**
  String get podcastDetailSearchTooltip;

  /// Hint text for the episode search field in the podcast detail navigation
  ///
  /// In en, this message translates to:
  /// **'Search episodes'**
  String get podcastDetailSearchHint;

  /// Tooltip for the overflow menu button in the podcast detail navigation
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get podcastDetailMoreTooltip;

  /// Search no results
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get podcastDetailNoResults;

  /// Filter no results title
  ///
  /// In en, this message translates to:
  /// **'No matching episodes'**
  String get podcastDetailNoMatchingEpisodes;

  /// Filter no results subtitle
  ///
  /// In en, this message translates to:
  /// **'Try a different filter'**
  String get podcastDetailTryDifferentFilter;

  /// Empty episode list title
  ///
  /// In en, this message translates to:
  /// **'No episodes found'**
  String get podcastDetailNoEpisodes;

  /// Empty playlist subtitle
  ///
  /// In en, this message translates to:
  /// **'This playlist has no episodes'**
  String get podcastDetailPlaylistEmpty;

  /// Episode count label
  ///
  /// In en, this message translates to:
  /// **'{count} episodes'**
  String podcastDetailEpisodeCount(int count);

  /// Group count label
  ///
  /// In en, this message translates to:
  /// **'{count} series'**
  String podcastDetailGroupCount(int count);

  /// Sort order oldest first
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get podcastDetailOldestFirst;

  /// Sort order newest first
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get podcastDetailNewestFirst;

  /// Compact pill duration label in minutes (e.g. 8m)
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String episodePillDurationMinutes(int minutes);

  /// Episode filter menu choice: show all episodes
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get episodeFilterAll;

  /// Episode filter menu choice: show unplayed episodes
  ///
  /// In en, this message translates to:
  /// **'Unplayed'**
  String get episodeFilterUnplayed;

  /// Episode filter menu choice: show partially played episodes
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get episodeFilterInProgress;

  /// Episode filter menu choice: show played episodes
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get episodeFilterPlayed;

  /// Episode filter menu choice: show downloaded episodes
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get episodeFilterDownloaded;

  /// Replace queue dialog title
  ///
  /// In en, this message translates to:
  /// **'Replace queue?'**
  String get episodeReplaceQueueTitle;

  /// Replace queue dialog content
  ///
  /// In en, this message translates to:
  /// **'Starting playback will replace your current queue with episodes from this list.'**
  String get episodeReplaceQueueContent;

  /// Clear queue dialog title shown before playing a single episode
  ///
  /// In en, this message translates to:
  /// **'Clear queue?'**
  String get episodeClearQueueTitle;

  /// Dialog content when playing a single episode would clear the queue
  ///
  /// In en, this message translates to:
  /// **'Starting playback will clear your current queue.'**
  String get episodeClearQueueContent;

  /// Replace button label
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get episodeReplace;

  /// Download cancelled snackbar
  ///
  /// In en, this message translates to:
  /// **'Download cancelled'**
  String get downloadCancelled;

  /// Download retrying snackbar
  ///
  /// In en, this message translates to:
  /// **'Retrying download'**
  String get downloadRetrying;

  /// Download started snackbar
  ///
  /// In en, this message translates to:
  /// **'Download started'**
  String get downloadStarted;

  /// Delete download dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete download?'**
  String get downloadDeleteTitle;

  /// Delete download dialog content
  ///
  /// In en, this message translates to:
  /// **'The downloaded file will be removed.'**
  String get downloadDeleteContent;

  /// Download deleted snackbar
  ///
  /// In en, this message translates to:
  /// **'Download deleted'**
  String get downloadDeleted;

  /// Menu item and tooltip that turns an auto download into one the listener keeps, so retention never removes it
  ///
  /// In en, this message translates to:
  /// **'Keep download'**
  String get downloadKeep;

  /// Snackbar after keeping an auto download
  ///
  /// In en, this message translates to:
  /// **'Download kept. It won\'t be removed automatically.'**
  String get downloadKept;

  /// Download management tile label marking a download created by auto-download, which retention may remove
  ///
  /// In en, this message translates to:
  /// **'Auto-downloaded'**
  String get downloadOriginAuto;

  /// Navigate to download management
  ///
  /// In en, this message translates to:
  /// **'Manage Downloads'**
  String get downloadManageTitle;

  /// Download management screen title
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloadScreenTitle;

  /// Error loading downloads
  ///
  /// In en, this message translates to:
  /// **'Failed to load downloads'**
  String get downloadLoadError;

  /// Tooltip for the bulk delete menu button on the download management screen
  ///
  /// In en, this message translates to:
  /// **'Delete downloads'**
  String get downloadBulkDeleteTooltip;

  /// Bulk delete menu item for completed downloads
  ///
  /// In en, this message translates to:
  /// **'Delete completed'**
  String get downloadBulkDeleteCompleted;

  /// Bulk delete menu item for pending and paused downloads
  ///
  /// In en, this message translates to:
  /// **'Delete pending and paused'**
  String get downloadBulkDeleteQueued;

  /// Bulk delete menu item for failed and cancelled downloads
  ///
  /// In en, this message translates to:
  /// **'Delete failed and cancelled'**
  String get downloadBulkDeleteFailed;

  /// Bulk delete menu item for every download regardless of status
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get downloadBulkDeleteAll;

  /// Confirmation dialog body before bulk deleting downloads
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 download will be deleted. This cannot be undone.} other{{count} downloads will be deleted. This cannot be undone.}}'**
  String downloadBulkDeleteConfirm(int count);

  /// Snackbar after bulk deleting downloads
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted 1 download} other{Deleted {count} downloads}}'**
  String downloadBulkDeleted(int count);

  /// Download status group header
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloadStatusDownloading;

  /// Download status group header
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get downloadStatusPending;

  /// Download status group header
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get downloadStatusPaused;

  /// Download status group header
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get downloadStatusCompleted;

  /// Download status group header
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get downloadStatusFailed;

  /// Download status group header
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get downloadStatusCancelled;

  /// Empty state for download management
  ///
  /// In en, this message translates to:
  /// **'No downloads'**
  String get downloadEmptyTitle;

  /// Section header with count
  ///
  /// In en, this message translates to:
  /// **'{status} ({count})'**
  String downloadSectionCount(String status, int count);

  /// Menu item to batch download episodes
  ///
  /// In en, this message translates to:
  /// **'Download all episodes'**
  String get downloadAllEpisodes;

  /// Batch download confirmation dialog title
  ///
  /// In en, this message translates to:
  /// **'Download episodes?'**
  String get downloadAllConfirmTitle;

  /// Batch download confirmation body
  ///
  /// In en, this message translates to:
  /// **'Download {count} episodes.'**
  String downloadAllConfirmContent(int count);

  /// Note when episode count exceeds batch limit
  ///
  /// In en, this message translates to:
  /// **'Limited to first {limit} episodes.'**
  String downloadAllLimitNote(int limit);

  /// Snackbar after batch download
  ///
  /// In en, this message translates to:
  /// **'Queued {count} downloads'**
  String downloadAllQueued(int count);

  /// Menu item to cancel active downloads
  ///
  /// In en, this message translates to:
  /// **'Cancel downloads'**
  String get downloadCancelAll;

  /// Snackbar after cancelling batch downloads
  ///
  /// In en, this message translates to:
  /// **'Cancelled {count} downloads'**
  String downloadCancelAllDone(int count);

  /// Menu item to resume paused downloads
  ///
  /// In en, this message translates to:
  /// **'Resume downloads'**
  String get downloadResumeAll;

  /// Snackbar after resuming batch downloads
  ///
  /// In en, this message translates to:
  /// **'Resumed {count} downloads'**
  String downloadResumeAllDone(int count);

  /// Settings label for batch download limit
  ///
  /// In en, this message translates to:
  /// **'Max Batch Download'**
  String get downloadsBatchLimitTitle;

  /// Settings subtitle for batch download limit
  ///
  /// In en, this message translates to:
  /// **'Maximum number of episodes to download at once'**
  String get downloadsBatchLimitSubtitle;

  /// OPML import screen title
  ///
  /// In en, this message translates to:
  /// **'Import Podcasts'**
  String get opmlImportTitle;

  /// Snackbar when an OPML file cannot be read or is not valid OPML
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this file'**
  String get opmlFileUnreadable;

  /// Progress text while a chosen OPML file is read and parsed
  ///
  /// In en, this message translates to:
  /// **'Reading file...'**
  String get opmlImportReadingFile;

  /// Snackbar after cancelling the filtered OPML file picker
  ///
  /// In en, this message translates to:
  /// **'Didn\'t see your file?'**
  String get opmlPickerFileNotListed;

  /// Snackbar action that reopens the OPML file picker without a filter
  ///
  /// In en, this message translates to:
  /// **'Show all files'**
  String get opmlPickerShowAllFiles;

  /// Snackbar when an OPML file contains no podcast feeds
  ///
  /// In en, this message translates to:
  /// **'No podcast feeds found in the file'**
  String get opmlNoFeedsFound;

  /// Already subscribed label in OPML import
  ///
  /// In en, this message translates to:
  /// **'Already subscribed'**
  String get opmlAlreadySubscribed;

  /// Import selected button with count
  ///
  /// In en, this message translates to:
  /// **'Import Selected ({count})'**
  String opmlImportSelected(int count);

  /// NewsConnect weekday episodes playlist name
  ///
  /// In en, this message translates to:
  /// **'Daily News'**
  String get smartPlaylistDailyNews;

  /// NewsConnect non-weekday episodes playlist name
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get smartPlaylistPrograms;

  /// COTEN Radio extras playlist name
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get smartPlaylistExtras;

  /// Catch-all playlist name for uncategorized episodes
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get smartPlaylistOthers;

  /// Section header for smart playlists in podcast detail
  ///
  /// In en, this message translates to:
  /// **'Smart Playlists'**
  String get smartPlaylistSectionTitle;

  /// Label for episodes view tab
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get episodesLabel;

  /// Podcast detail segment that shows the series (smart playlist) view
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get podcastDetailSeriesTab;

  /// Label for smart playlists view tab
  ///
  /// In en, this message translates to:
  /// **'Smart Playlists'**
  String get smartPlaylistsLabel;

  /// Title for episode detail screen
  ///
  /// In en, this message translates to:
  /// **'Episode details'**
  String get episodeDetails;

  /// Tooltip for share episode button
  ///
  /// In en, this message translates to:
  /// **'Share episode'**
  String get shareEpisode;

  /// Action to mark episode as played
  ///
  /// In en, this message translates to:
  /// **'Mark as played'**
  String get markAsPlayed;

  /// Podcast menu item opening the show's website in the browser
  ///
  /// In en, this message translates to:
  /// **'Open website'**
  String get podcastOpenWebsite;

  /// Snackbar when the show's website cannot be opened
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the website'**
  String get podcastOpenWebsiteFailed;

  /// Podcast menu item marking every episode played
  ///
  /// In en, this message translates to:
  /// **'Mark all played'**
  String get podcastMarkAllPlayed;

  /// Podcast menu item marking every episode not played
  ///
  /// In en, this message translates to:
  /// **'Mark all unplayed'**
  String get podcastMarkAllUnplayed;

  /// Confirmation before marking every episode played
  ///
  /// In en, this message translates to:
  /// **'Mark all {count} episodes of this podcast as played?'**
  String podcastMarkAllPlayedConfirm(int count);

  /// Confirmation before marking every episode not played
  ///
  /// In en, this message translates to:
  /// **'Mark all {count} episodes of this podcast as unplayed?'**
  String podcastMarkAllUnplayedConfirm(int count);

  /// Confirmation before marking every episode of a series played
  ///
  /// In en, this message translates to:
  /// **'Mark all {count} episodes of this series as played?'**
  String seriesMarkAllPlayedConfirm(int count);

  /// Confirmation before marking every episode of a series not played
  ///
  /// In en, this message translates to:
  /// **'Mark all {count} episodes of this series as unplayed?'**
  String seriesMarkAllUnplayedConfirm(int count);

  /// Snackbar when marking all episodes stops partway
  ///
  /// In en, this message translates to:
  /// **'Some episodes couldn\'t be updated'**
  String get podcastMarkAllFailed;

  /// Snackbar after marking every episode played
  ///
  /// In en, this message translates to:
  /// **'Marked all episodes as played'**
  String get podcastMarkAllPlayedDone;

  /// Snackbar after marking every episode not played
  ///
  /// In en, this message translates to:
  /// **'Marked all episodes as unplayed'**
  String get podcastMarkAllUnplayedDone;

  /// Action to mark episode as unplayed
  ///
  /// In en, this message translates to:
  /// **'Mark as unplayed'**
  String get markAsUnplayed;

  /// Tooltip for more actions button on episode detail
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get episodeMoreActions;

  /// Action to add episode to playback queue
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get addToQueue;

  /// Relative date label for today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// Relative date label for yesterday
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// Episode count for smart playlist group card
  ///
  /// In en, this message translates to:
  /// **'{count} episodes'**
  String groupEpisodeCount(int count);

  /// Duration with hours and minutes for group card
  ///
  /// In en, this message translates to:
  /// **'{hours}h{minutes}m'**
  String groupDurationHoursMinutes(int hours, int minutes);

  /// Duration in minutes for group card
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String groupDurationMinutes(int minutes);

  /// Series row status when no episode has been started
  ///
  /// In en, this message translates to:
  /// **'Unplayed'**
  String get seriesStatusUnplayed;

  /// Series row status with played and total episode counts
  ///
  /// In en, this message translates to:
  /// **'{played}/{total} played'**
  String seriesStatusPartlyPlayed(int played, int total);

  /// Series row status when every episode is played
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get seriesStatusPlayed;

  /// Accessibility label of the series hero artwork, which opens it full screen
  ///
  /// In en, this message translates to:
  /// **'View series artwork'**
  String get seriesViewArtwork;

  /// Series hero button resuming the in-progress episode
  ///
  /// In en, this message translates to:
  /// **'Resume #{number}'**
  String seriesResumeEpisode(int number);

  /// Series hero button starting the next unplayed episode
  ///
  /// In en, this message translates to:
  /// **'Play #{number}'**
  String seriesPlayEpisode(int number);

  /// Now Playing tab label in player
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get playerTabNowPlaying;

  /// Transcript tab label in player
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get playerTabTranscript;

  /// Player overflow menu item opening the episode detail screen
  ///
  /// In en, this message translates to:
  /// **'Episode details'**
  String get playerEpisodeDetails;

  /// Player overflow menu item opening the podcast screen
  ///
  /// In en, this message translates to:
  /// **'Go to podcast'**
  String get playerGoToPodcast;

  /// Tooltip of the player header overflow button
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get playerMoreTooltip;

  /// Transcript loading message
  ///
  /// In en, this message translates to:
  /// **'Loading transcript...'**
  String get playerTranscriptLoading;

  /// No transcript available message
  ///
  /// In en, this message translates to:
  /// **'No transcript available'**
  String get playerTranscriptEmpty;

  /// Title of the chapter list sheet, and the chapter row label before the first chapter starts
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get playerChaptersTitle;

  /// Accessibility label for the current chapter row in the player
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}: {title}. Show chapter list'**
  String playerCurrentChapterLabel(int number, String title);

  /// Accessibility label for a chapter in the chapter list
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}: {title}, starts at {time}'**
  String playerChapterItemLabel(int number, String title, String time);

  /// Jump to current position button label
  ///
  /// In en, this message translates to:
  /// **'Jump to current'**
  String get playerTranscriptJumpToCurrent;

  /// Accessibility label for transcript indicator icon
  ///
  /// In en, this message translates to:
  /// **'Transcript available'**
  String get episodeTranscriptAvailable;

  /// Screen-reader label for the dot marking a new episode
  ///
  /// In en, this message translates to:
  /// **'New episode'**
  String get episodeNewLabel;

  /// Pill label shown on a fully-played episode
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get episodePillCompleted;

  /// Pill label for an episode with playback progress, showing remaining time
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String episodePillRemaining(String time);

  /// Per-podcast auto-download toggle title
  ///
  /// In en, this message translates to:
  /// **'Auto-download new episodes'**
  String get podcastAutoDownloadTitle;

  /// Per-podcast auto-download toggle subtitle
  ///
  /// In en, this message translates to:
  /// **'Download new episodes automatically during background refresh'**
  String get podcastAutoDownloadSubtitle;

  /// Section title for Stations
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get stationSectionTitle;

  /// Button label for creating a new station
  ///
  /// In en, this message translates to:
  /// **'New Station'**
  String get stationNew;

  /// Inline action label next to the Stations section header for creating a new station
  ///
  /// In en, this message translates to:
  /// **'Add station'**
  String get stationAdd;

  /// Shown on the station list screen when stations fail to load
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your stations.'**
  String get stationListLoadError;

  /// Stations section header link opening the full station list
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get stationShowAll;

  /// Label for station name input field
  ///
  /// In en, this message translates to:
  /// **'Station Name'**
  String get stationName;

  /// Placeholder hint for station name input
  ///
  /// In en, this message translates to:
  /// **'e.g., News, Tech, Comedy'**
  String get stationNameHint;

  /// Label for podcasts in a station
  ///
  /// In en, this message translates to:
  /// **'Podcasts'**
  String get stationPodcasts;

  /// Label for station filters section
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get stationFilters;

  /// Label for playback order setting
  ///
  /// In en, this message translates to:
  /// **'Playback Order'**
  String get stationPlaybackOrder;

  /// Option to sort episodes newest first
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get stationNewest;

  /// Option to sort episodes oldest first
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get stationOldest;

  /// Filter option for all episodes
  ///
  /// In en, this message translates to:
  /// **'All Episodes'**
  String get stationFilterAll;

  /// Filter option for unplayed episodes
  ///
  /// In en, this message translates to:
  /// **'Unplayed'**
  String get stationFilterUnplayed;

  /// Filter option for episodes in progress
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get stationFilterInProgress;

  /// Filter option for downloaded episodes only
  ///
  /// In en, this message translates to:
  /// **'Downloaded Only'**
  String get stationFilterDownloaded;

  /// Filter option for favorited episodes only
  ///
  /// In en, this message translates to:
  /// **'Favorites Only'**
  String get stationFilterFavorited;

  /// Label for duration filter section
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get stationFilterDuration;

  /// Filter for episodes shorter than specified minutes
  ///
  /// In en, this message translates to:
  /// **'Shorter than {minutes} min'**
  String stationFilterShorterThan(int minutes);

  /// Filter for episodes longer than specified minutes
  ///
  /// In en, this message translates to:
  /// **'Longer than {minutes} min'**
  String stationFilterLongerThan(int minutes);

  /// Filter for recently published episodes
  ///
  /// In en, this message translates to:
  /// **'Published within {days} days'**
  String stationFilterPublishedWithin(int days);

  /// Error message when station limit is reached
  ///
  /// In en, this message translates to:
  /// **'Station limit reached ({max})'**
  String stationLimitReached(int max);

  /// Confirmation message for deleting a station
  ///
  /// In en, this message translates to:
  /// **'Delete this station?'**
  String get stationDeleteConfirm;

  /// Episode count display with plural forms
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No episodes} =1{1 episode} other{{count} episodes}}'**
  String stationEpisodeCount(int count);

  /// Podcast count display with plural forms
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 podcast} other{{count} podcasts}}'**
  String stationPodcastCount(int count);

  /// Message displayed when station has no matching episodes
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up!'**
  String get stationEmpty;

  /// Button label to play all episodes in station
  ///
  /// In en, this message translates to:
  /// **'Play All'**
  String get stationPlayAll;

  /// Hint shown when user has no stations
  ///
  /// In en, this message translates to:
  /// **'No stations yet. Tap + to create one.'**
  String get stationNoStationsYet;

  /// Hint shown when user has no subscriptions
  ///
  /// In en, this message translates to:
  /// **'No subscriptions yet.'**
  String get stationNoSubscriptionsYet;

  /// Subtitle for empty station state
  ///
  /// In en, this message translates to:
  /// **'New episodes will appear here automatically.'**
  String get stationEmptySubtitle;

  /// App bar title for editing a station
  ///
  /// In en, this message translates to:
  /// **'Edit Station'**
  String get stationEditTitle;

  /// Shown in the station editor when the station fails to load
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this station.'**
  String get stationLoadError;

  /// Name a new station starts with; number is the smallest one no station uses
  ///
  /// In en, this message translates to:
  /// **'Station {number}'**
  String stationDefaultName(int number);

  /// Delete station button label
  ///
  /// In en, this message translates to:
  /// **'Delete Station'**
  String get stationDelete;

  /// Delete confirmation dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete Station'**
  String get stationDeleteTitle;

  /// Delete confirmation dialog body
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this station? This cannot be undone.'**
  String get stationDeleteBody;

  /// Toggle label for hiding playback-completed episodes
  ///
  /// In en, this message translates to:
  /// **'Hide completed episodes'**
  String get stationFilterHideCompletedLabel;

  /// Label for downloaded filter toggle
  ///
  /// In en, this message translates to:
  /// **'Downloaded only'**
  String get stationFilterDownloadedLabel;

  /// Label for favorited filter toggle
  ///
  /// In en, this message translates to:
  /// **'Favorited only'**
  String get stationFilterFavoritedLabel;

  /// Section title for duration filter
  ///
  /// In en, this message translates to:
  /// **'Duration Filter'**
  String get stationDurationFilter;

  /// Duration filter operator label
  ///
  /// In en, this message translates to:
  /// **'Shorter than'**
  String get stationShorterThan;

  /// Duration filter operator label
  ///
  /// In en, this message translates to:
  /// **'Longer than'**
  String get stationLongerThan;

  /// Suffix label for duration minutes input
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get stationDurationMinutesSuffix;

  /// Section title for sort order
  ///
  /// In en, this message translates to:
  /// **'Episode Order'**
  String get stationEpisodeOrder;

  /// Sort option label
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get stationNewestFirst;

  /// Sort option label
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get stationOldestFirst;

  /// Tooltip for edit button
  ///
  /// In en, this message translates to:
  /// **'Edit station'**
  String get stationEditTooltip;

  /// App bar title for station not found screen
  ///
  /// In en, this message translates to:
  /// **'Station Not Found'**
  String get stationNotFoundTitle;

  /// Body text for station not found screen
  ///
  /// In en, this message translates to:
  /// **'Station data not available'**
  String get stationNotFoundMessage;

  /// Label for episodes in station
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get stationEpisodes;

  /// Show only the latest episode
  ///
  /// In en, this message translates to:
  /// **'Latest only'**
  String get stationLatestOnly;

  /// Show latest N episodes (2+)
  ///
  /// In en, this message translates to:
  /// **'Latest {count}'**
  String stationLatestN(int count);

  /// Option to show all episodes
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get stationAllEpisodes;

  /// Segment in the episode-limit sheet that limits a podcast to its latest N episodes; N is typed on the keypad below
  ///
  /// In en, this message translates to:
  /// **'Latest N'**
  String get stationEpisodeLimitLatestSegment;

  /// Subtitle of the episode-limit sheet when it edits the station-wide default
  ///
  /// In en, this message translates to:
  /// **'Default for this station'**
  String get stationEpisodeLimitStationSubtitle;

  /// Unit shown after the large number in the episode-limit sheet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{episode} other{episodes}}'**
  String stationEpisodeLimitUnit(int count);

  /// Button that saves the typed episode count in the episode-limit sheet
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get stationEpisodeLimitSet;

  /// Option to group episodes by podcast
  ///
  /// In en, this message translates to:
  /// **'Group by podcast'**
  String get stationGroupByPodcast;

  /// Label for podcast ordering selector when grouping is enabled
  ///
  /// In en, this message translates to:
  /// **'Podcast order'**
  String get stationPodcastOrder;

  /// Sort podcasts by subscription date, oldest first
  ///
  /// In en, this message translates to:
  /// **'Subscribe (old)'**
  String get stationPodcastSortSubscribeOld;

  /// Sort podcasts by subscription date, newest first
  ///
  /// In en, this message translates to:
  /// **'Subscribe (new)'**
  String get stationPodcastSortSubscribeNew;

  /// Sort podcasts by name ascending
  ///
  /// In en, this message translates to:
  /// **'Name A-Z'**
  String get stationPodcastSortNameAz;

  /// Sort podcasts by name descending
  ///
  /// In en, this message translates to:
  /// **'Name Z-A'**
  String get stationPodcastSortNameZa;

  /// Manual podcast ordering
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get stationPodcastSortManual;

  /// Button to enter reorder mode
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get stationReorder;

  /// Button to finish reordering
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get stationReorderDone;

  /// Prompt to select podcasts
  ///
  /// In en, this message translates to:
  /// **'Select podcasts...'**
  String get stationSelectPodcasts;

  /// Show selected/total podcasts count
  ///
  /// In en, this message translates to:
  /// **'{selected} / {total}'**
  String stationSelectPodcastsCount(int selected, int total);

  /// Title for podcast picker dialog
  ///
  /// In en, this message translates to:
  /// **'Select Podcasts'**
  String get stationPickerTitle;

  /// Placeholder for podcast search input
  ///
  /// In en, this message translates to:
  /// **'Search podcasts...'**
  String get stationPickerSearch;

  /// Show count of subscribed podcasts
  ///
  /// In en, this message translates to:
  /// **'{count} subscribed'**
  String stationPickerSubscribed(int count);

  /// Show count of search results
  ///
  /// In en, this message translates to:
  /// **'{count} results'**
  String stationPickerResults(int count);

  /// Sort search results by name ascending
  ///
  /// In en, this message translates to:
  /// **'Name A-Z'**
  String get stationPickerSortNameAz;

  /// Sort search results by name descending
  ///
  /// In en, this message translates to:
  /// **'Name Z-A'**
  String get stationPickerSortNameZa;

  /// Sort by subscription date, newest first
  ///
  /// In en, this message translates to:
  /// **'Recently subscribed'**
  String get stationPickerSortRecentlySubscribed;

  /// Sort by update date, newest first
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get stationPickerSortRecentlyUpdated;

  /// Default station with episode limit label
  ///
  /// In en, this message translates to:
  /// **'Default ({label})'**
  String stationDefault(String label);

  /// Default station showing all episodes
  ///
  /// In en, this message translates to:
  /// **'Default (All)'**
  String get stationDefaultAll;

  /// Go back button label
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get commonGoBack;

  /// Snackbar when deep link podcast resolution fails
  ///
  /// In en, this message translates to:
  /// **'Podcast not found'**
  String get deepLinkPodcastNotFound;

  /// Snackbar when episode resolution fails
  ///
  /// In en, this message translates to:
  /// **'Episode not found'**
  String get deepLinkEpisodeNotFound;

  /// Snackbar on network failure during deep link resolution
  ///
  /// In en, this message translates to:
  /// **'Could not load, check your connection'**
  String get deepLinkNetworkError;

  /// Loading screen text during deep link resolution
  ///
  /// In en, this message translates to:
  /// **'Opening link...'**
  String get deepLinkLoading;

  /// Tooltip for podcast share button
  ///
  /// In en, this message translates to:
  /// **'Share podcast'**
  String get sharePodcast;

  /// Undo action label
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Confirm action label
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Cancel action label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Navigation bar label for search tab
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// Navigation bar label for library tab
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// Navigation bar label for queue tab
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get navQueue;

  /// Navigation bar label for settings tab
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// Action to add episode to play next in queue
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get playNext;

  /// Action to download an episode
  ///
  /// In en, this message translates to:
  /// **'Download episode'**
  String get downloadEpisode;

  /// Action to navigate to episode detail
  ///
  /// In en, this message translates to:
  /// **'Go to episode'**
  String get goToEpisode;

  /// Action to remove a downloaded episode
  ///
  /// In en, this message translates to:
  /// **'Remove download'**
  String get removeDownload;

  /// Label for completion count in statistics table
  ///
  /// In en, this message translates to:
  /// **'Times completed'**
  String get statsTimesCompleted;

  /// Label for play count in statistics table
  ///
  /// In en, this message translates to:
  /// **'Times started'**
  String get statsTimesStarted;

  /// Label for total content duration listened
  ///
  /// In en, this message translates to:
  /// **'Total listened'**
  String get statsTotalListened;

  /// Label for total wall-clock listening time
  ///
  /// In en, this message translates to:
  /// **'Realtime'**
  String get statsRealtime;

  /// Label for first playback date
  ///
  /// In en, this message translates to:
  /// **'First played'**
  String get statsFirstPlayed;

  /// Label for most recent playback date
  ///
  /// In en, this message translates to:
  /// **'Last played'**
  String get statsLastPlayed;

  /// Shown when episode has never been played
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get statsNever;

  /// Snackbar shown after copying text to clipboard
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get commonCopiedToClipboard;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Control what data audiflow collects'**
  String get settingsPrivacySubtitle;

  /// No description provided for @settingsAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share usage data'**
  String get settingsAnalyticsTitle;

  /// No description provided for @settingsAnalyticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous usage events help us improve audiflow. No ads, no personal data.'**
  String get settingsAnalyticsSubtitle;

  /// Settings grid card title for developer preferences
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get settingsDeveloperTitle;

  /// Settings grid card subtitle for developer preferences
  ///
  /// In en, this message translates to:
  /// **'Presets and debug info'**
  String get settingsDeveloperSubtitle;

  /// Tappable row label linking to the contribute guide
  ///
  /// In en, this message translates to:
  /// **'Contribute presets'**
  String get developerContributeLabel;

  /// Subtitle below the contribute link, describing the guide page it opens
  ///
  /// In en, this message translates to:
  /// **'How to ask questions and contribute'**
  String get developerContributeRepo;

  /// Toggle title for developer info in episode detail
  ///
  /// In en, this message translates to:
  /// **'Show developer info'**
  String get developerShowInfoTitle;

  /// Toggle subtitle explaining what developer info shows
  ///
  /// In en, this message translates to:
  /// **'Display RSS feed URL and preset link in episode details'**
  String get developerShowInfoSubtitle;

  /// Developer settings action that posts sample new-episode notifications
  ///
  /// In en, this message translates to:
  /// **'Send test notifications'**
  String get developerTestNotificationsTitle;

  /// Subtitle explaining which notifications the test action posts
  ///
  /// In en, this message translates to:
  /// **'Newest episode of each podcast, up to 3'**
  String get developerTestNotificationsSubtitle;

  /// Developer settings entry and screen title for the non-production preview of redesign components
  ///
  /// In en, this message translates to:
  /// **'Design components'**
  String get developerDesignGalleryTitle;

  /// Subtitle of the design components entry in developer settings
  ///
  /// In en, this message translates to:
  /// **'Preview redesign components'**
  String get developerDesignGallerySubtitle;

  /// Tooltip for the button that switches the design components preview between light and dark themes
  ///
  /// In en, this message translates to:
  /// **'Toggle light and dark'**
  String get developerDesignGalleryToggleBrightness;

  /// Developer settings entry and screen title for the non-production screen that plays each haptic token
  ///
  /// In en, this message translates to:
  /// **'Haptics catalog'**
  String get developerHapticsCatalogTitle;

  /// Subtitle of the haptics catalog entry in developer settings
  ///
  /// In en, this message translates to:
  /// **'Play each haptic token'**
  String get developerHapticsCatalogSubtitle;

  /// Label on a haptic token row meaning the token still plays when haptics are set to Reduced
  ///
  /// In en, this message translates to:
  /// **'Also in Reduced'**
  String get developerHapticsPlaysInReduced;

  /// Note on the warning haptic row: Android plays nothing for it by design
  ///
  /// In en, this message translates to:
  /// **'Silent on Android'**
  String get developerHapticsSilentOnAndroid;

  /// Label of the haptic feedback level setting (On / Reduced / Off) in Appearance settings
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get appearanceHaptics;

  /// Haptic feedback level option: every haptic plays
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsHapticsLevelOn;

  /// Haptic feedback level option: only important haptics play
  ///
  /// In en, this message translates to:
  /// **'Reduced'**
  String get settingsHapticsLevelReduced;

  /// Haptic feedback level option: no haptics play
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsHapticsLevelOff;

  /// Note under the locked haptic feedback level selector on a device without haptic hardware
  ///
  /// In en, this message translates to:
  /// **'This device does not support haptic feedback'**
  String get settingsHapticsUnsupported;

  /// Snackbar after test notifications were posted
  ///
  /// In en, this message translates to:
  /// **'Sent {count} test notifications'**
  String developerTestNotificationsSent(int count);

  /// Snackbar when no subscribed podcast has an episode to notify about
  ///
  /// In en, this message translates to:
  /// **'No podcast episodes to notify about'**
  String get developerTestNotificationsNone;

  /// Snackbar when posting test notifications failed
  ///
  /// In en, this message translates to:
  /// **'Failed to send test notifications'**
  String get developerTestNotificationsFailed;

  /// Snackbar when the test notifications cannot be posted because notification permission is not granted
  ///
  /// In en, this message translates to:
  /// **'Notifications are not allowed for this app'**
  String get developerTestNotificationsPermissionDenied;

  /// Section header for the preset list
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get developerPatternsHeader;

  /// Section label in episode detail for developer info
  ///
  /// In en, this message translates to:
  /// **'Developer info'**
  String get developerSectionLabel;

  /// Label for the RSS feed URL field
  ///
  /// In en, this message translates to:
  /// **'RSS Feed URL'**
  String get developerRssFeedUrl;

  /// Copy button label
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get developerCopyLabel;

  /// Label for the matching preset link field
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get developerPatternLabel;

  /// Shown when no preset matches the podcast
  ///
  /// In en, this message translates to:
  /// **'Not defined — add one?'**
  String get developerPatternNotDefined;

  /// Sleep timer sheet title
  ///
  /// In en, this message translates to:
  /// **'Sleep Timer'**
  String get sleepTimerTitle;

  /// Cancel the active sleep timer
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sleepTimerOff;

  /// Stop when the current episode ends
  ///
  /// In en, this message translates to:
  /// **'End of episode'**
  String get sleepTimerEndOfEpisode;

  /// Stop when the current chapter ends
  ///
  /// In en, this message translates to:
  /// **'End of chapter'**
  String get sleepTimerEndOfChapter;

  /// First-time label for the minutes entry
  ///
  /// In en, this message translates to:
  /// **'Set minutes'**
  String get sleepTimerSetMinutes;

  /// First-time label for the episodes entry
  ///
  /// In en, this message translates to:
  /// **'Set episodes'**
  String get sleepTimerSetEpisodes;

  /// Remembered minutes label
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} minute} other{{count} minutes}}'**
  String sleepTimerMinutesLabel(int count);

  /// Remembered episodes label
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} episode} other{{count} episodes}}'**
  String sleepTimerEpisodesLabel(int count);

  /// Chip label when end-of-episode is active
  ///
  /// In en, this message translates to:
  /// **'Sleep · Episode end'**
  String get sleepTimerChipEpisodeEnd;

  /// Chip label when end-of-chapter is active
  ///
  /// In en, this message translates to:
  /// **'Sleep · Chapter end'**
  String get sleepTimerChipChapterEnd;

  /// Chip label for N-episode timer
  ///
  /// In en, this message translates to:
  /// **'Sleep · {count} eps left'**
  String sleepTimerChipEpisodesLeft(int count);

  /// Prefix shown before duration countdown on the chip
  ///
  /// In en, this message translates to:
  /// **'Sleep · '**
  String get sleepTimerChipDurationPrefix;

  /// Compact chip label (no prefix) when end-of-episode is active
  ///
  /// In en, this message translates to:
  /// **'Episode end'**
  String get sleepTimerShortEpisodeEnd;

  /// Compact chip label (no prefix) when end-of-chapter is active
  ///
  /// In en, this message translates to:
  /// **'Chapter end'**
  String get sleepTimerShortChapterEnd;

  /// Compact chip label (no prefix) for N-episode timer
  ///
  /// In en, this message translates to:
  /// **'{count} eps left'**
  String sleepTimerShortEpisodesLeft(int count);

  /// Snackbar shown when a timer fires in the foreground
  ///
  /// In en, this message translates to:
  /// **'Sleep timer ended'**
  String get sleepTimerFiredSnackbar;

  /// Snackbar shown when a timer is cancelled because the listener left the episode or chapter it refers to
  ///
  /// In en, this message translates to:
  /// **'Sleep timer cancelled'**
  String get sleepTimerCancelledSnackbar;

  /// Numeric input panel title for minutes
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get sleepTimerNumericMinutesTitle;

  /// Numeric input panel title for episodes
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get sleepTimerNumericEpisodesTitle;

  /// Primary CTA on the numeric input panel
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get sleepTimerStart;

  /// Accessibility label for the sleep-timer icon button
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimerIconLabel;

  /// Sleep timer sheet card header for end-of-episode / end-of-chapter options
  ///
  /// In en, this message translates to:
  /// **'Stop on'**
  String get sleepTimerStopOnHeader;

  /// Sleep timer sheet card header for the minutes / episodes options
  ///
  /// In en, this message translates to:
  /// **'Stop after'**
  String get sleepTimerStopAfterHeader;

  /// Trailing control that opens the numeric keypad for a remembered value
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get sleepTimerEdit;

  /// Sleep timer sheet status line for an active duration timer
  ///
  /// In en, this message translates to:
  /// **'Stopping in {remaining} (at {time})'**
  String sleepTimerStatusDuration(String remaining, String time);

  /// Sleep timer sheet status line for an active end-of-episode timer
  ///
  /// In en, this message translates to:
  /// **'Stops at end of episode'**
  String get sleepTimerStatusEndOfEpisode;

  /// Sleep timer sheet status line for an active end-of-chapter timer
  ///
  /// In en, this message translates to:
  /// **'Stops at end of chapter'**
  String get sleepTimerStatusEndOfChapter;

  /// Sleep timer sheet status line for an active episode-count timer
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} episode left} other{{count} episodes left}}'**
  String sleepTimerStatusEpisodesLeft(int count);

  /// Screen reader label for the sleep-timer icon and the seek bar sleep countdown while a timer is active
  ///
  /// In en, this message translates to:
  /// **'Sleep timer, {status}'**
  String sleepTimerSemanticsLabel(String status);

  /// Joins the sleep timer's stop condition and its time left for screen readers
  ///
  /// In en, this message translates to:
  /// **'{status}, {timeLeft}'**
  String sleepTimerSemanticsStatusAndTimeLeft(String status, String timeLeft);

  /// Screen reader phrase for an active end-of-episode timer
  ///
  /// In en, this message translates to:
  /// **'stops at end of episode'**
  String get sleepTimerSemanticsEndOfEpisode;

  /// Screen reader phrase for an active end-of-chapter timer
  ///
  /// In en, this message translates to:
  /// **'stops at end of chapter'**
  String get sleepTimerSemanticsEndOfChapter;

  /// Screen reader phrase for an active episode-count timer; count includes the current episode
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{stops at end of this episode} other{stops after {count} episodes}}'**
  String sleepTimerSemanticsEpisodes(int count);

  /// Screen reader phrase for the time until the sleep timer stops playback
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String sleepTimerSemanticsTimeLeft(String time);

  /// Screen reader phrase when the time left covers only the current episode and further episodes of unknown length follow
  ///
  /// In en, this message translates to:
  /// **'{time} left, plus {count, plural, one{1 more episode} other{{count} more episodes}}'**
  String sleepTimerSemanticsTimeLeftPlusEpisodes(String time, int count);

  /// Spoken hours part of the sleep timer's time left
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} hour} other{{count} hours}}'**
  String sleepTimerSpokenHours(int count);

  /// Spoken time left under a minute
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} second} other{{count} seconds}}'**
  String sleepTimerSpokenSeconds(int count);

  /// Joins spoken hours and minutes, e.g. 1 hour 5 minutes
  ///
  /// In en, this message translates to:
  /// **'{hours} {minutes}'**
  String sleepTimerSpokenHoursMinutes(String hours, String minutes);

  /// Skip button on the onboarding carousel
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingCarouselSkip;

  /// Next button on the onboarding carousel
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingCarouselNext;

  /// Final button on the last onboarding carousel page
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingCarouselGetStarted;

  /// Title of carousel page about search-first model
  ///
  /// In en, this message translates to:
  /// **'Search, don\'t browse.'**
  String get onboardingPageSearchTitle;

  /// Body of carousel page about search-first model
  ///
  /// In en, this message translates to:
  /// **'audiflow has no top-10 charts. Type a podcast name, host, or topic — and subscribe.'**
  String get onboardingPageSearchBody;

  /// Title of carousel page about stations
  ///
  /// In en, this message translates to:
  /// **'Make stations.'**
  String get onboardingPageStationsTitle;

  /// Body of carousel page about stations
  ///
  /// In en, this message translates to:
  /// **'Mix episodes from multiple podcasts. Try a Morning Commute station of news + tech.'**
  String get onboardingPageStationsBody;

  /// Title of carousel page about smart playlists
  ///
  /// In en, this message translates to:
  /// **'Smart playlists, by theme.'**
  String get onboardingPageSmartPlaylistsTitle;

  /// Body of carousel page about smart playlists
  ///
  /// In en, this message translates to:
  /// **'Episodes grouped by topic — interviews, deep dives, weekly recaps — curated by the audiflow community.'**
  String get onboardingPageSmartPlaylistsBody;

  /// Title of the carousel page about device sync
  ///
  /// In en, this message translates to:
  /// **'Your podcasts and progress, on any device'**
  String get onboardingPageSyncTitle;

  /// Carousel sync page checklist item
  ///
  /// In en, this message translates to:
  /// **'Your subscriptions'**
  String get onboardingSyncSubscriptions;

  /// Carousel sync page checklist item
  ///
  /// In en, this message translates to:
  /// **'Play positions and played episodes'**
  String get onboardingSyncProgress;

  /// Carousel sync page checklist item
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get onboardingSyncStations;

  /// Sync page: what sync leaves out
  ///
  /// In en, this message translates to:
  /// **'Your queue and downloads stay separate on each device.'**
  String get onboardingSyncNotSynced;

  /// Carousel sync page line under the checklist about encryption
  ///
  /// In en, this message translates to:
  /// **'Encrypted on your device. No account needed.'**
  String get onboardingSyncPrivacy;

  /// Carousel sync page choice: start a new sync from this device
  ///
  /// In en, this message translates to:
  /// **'This is my first device'**
  String get onboardingSyncStartTitle;

  /// Subtitle of the start-new-sync choice
  ///
  /// In en, this message translates to:
  /// **'Start syncing from this device'**
  String get onboardingSyncStartSubtitle;

  /// Carousel sync page choice: join an existing sync
  ///
  /// In en, this message translates to:
  /// **'I use audiflow on another device'**
  String get onboardingSyncJoinTitle;

  /// Subtitle of the join choice
  ///
  /// In en, this message translates to:
  /// **'Join with a QR code or recovery code'**
  String get onboardingSyncJoinSubtitle;

  /// Carousel sync page button that skips sync setup
  ///
  /// In en, this message translates to:
  /// **'Set up later'**
  String get onboardingSyncLater;

  /// Carousel sync page message when sync is already on
  ///
  /// In en, this message translates to:
  /// **'Sync is on for this device. You can change this in Settings.'**
  String get onboardingSyncOnMessage;

  /// Sync page for existing users: start a new sync
  ///
  /// In en, this message translates to:
  /// **'Start syncing from this device'**
  String get syncIntroStartTitle;

  /// Sync page for existing users: starting on two devices makes two separate syncs
  ///
  /// In en, this message translates to:
  /// **'Choose this on your first device only'**
  String get syncIntroStartSubtitle;

  /// Sync page for existing users: join an existing sync
  ///
  /// In en, this message translates to:
  /// **'Join another device\'s sync'**
  String get syncIntroJoinTitle;

  /// Subtitle of the join choice for existing users
  ///
  /// In en, this message translates to:
  /// **'For your other devices, with a QR code or recovery code'**
  String get syncIntroJoinSubtitle;

  /// Snackbar after turning sync on from the sync page
  ///
  /// In en, this message translates to:
  /// **'Sync is on. Add other devices from Settings > Sync Across Devices.'**
  String get syncIntroStarted;

  /// Tooltip of the sync page's close button
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get syncIntroClose;

  /// Title of the Getting Started hub
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get gettingStartedTitle;

  /// Hub card: migration entry point
  ///
  /// In en, this message translates to:
  /// **'Migrate from another app'**
  String get gettingStartedMigrateTitle;

  /// Hub card subtitle: migration
  ///
  /// In en, this message translates to:
  /// **'Bring your subscriptions from Apple Podcasts, Pocket Casts, and others.'**
  String get gettingStartedMigrateSubtitle;

  /// Hub card: search explainer
  ///
  /// In en, this message translates to:
  /// **'Find podcasts'**
  String get gettingStartedSearchTitle;

  /// Hub card subtitle: search
  ///
  /// In en, this message translates to:
  /// **'Search by name, host, or topic — audiflow has no charts.'**
  String get gettingStartedSearchSubtitle;

  /// Hub card: stations
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get gettingStartedStationsTitle;

  /// Hub card subtitle: stations
  ///
  /// In en, this message translates to:
  /// **'Combine episodes from multiple podcasts into one playlist.'**
  String get gettingStartedStationsSubtitle;

  /// Hub card: device sync
  ///
  /// In en, this message translates to:
  /// **'Device sync'**
  String get gettingStartedDeviceSyncTitle;

  /// Hub card subtitle: device sync
  ///
  /// In en, this message translates to:
  /// **'Keep subscriptions, play positions, and stations the same on all your devices.'**
  String get gettingStartedDeviceSyncSubtitle;

  /// Hub card: smart playlists
  ///
  /// In en, this message translates to:
  /// **'Smart playlists'**
  String get gettingStartedSmartPlaylistsTitle;

  /// Hub card subtitle: smart playlists
  ///
  /// In en, this message translates to:
  /// **'Theme-based groupings curated by the community.'**
  String get gettingStartedSmartPlaylistsSubtitle;

  /// Replay onboarding carousel from hub
  ///
  /// In en, this message translates to:
  /// **'Show intro again'**
  String get gettingStartedReplayCarousel;

  /// Migration guide screen title
  ///
  /// In en, this message translates to:
  /// **'Migrate from another app'**
  String get migrationGuideTitle;

  /// Migration guide import call-to-action heading
  ///
  /// In en, this message translates to:
  /// **'Already have an OPML file?'**
  String get migrationImportCtaTitle;

  /// Migration guide import call-to-action button
  ///
  /// In en, this message translates to:
  /// **'Import it now'**
  String get migrationImportCtaButton;

  /// Where the OPML import lives in settings
  ///
  /// In en, this message translates to:
  /// **'You can import an OPML file any time from Settings > Storage & Data > Import Subscriptions.'**
  String get migrationImportLocationHint;

  /// Migration guide intro text
  ///
  /// In en, this message translates to:
  /// **'Most podcast apps export your subscriptions as an OPML file. Get the file from your old app, then share it with audiflow.'**
  String get migrationGuideIntro;

  /// Label preceding step list
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get migrationStepsLabel;

  /// Generic open-link button label
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get migrationOpenLinkLabel;

  /// Migration source: Apple Podcasts
  ///
  /// In en, this message translates to:
  /// **'From Apple Podcasts'**
  String get migrationApplePodcastsTitle;

  /// Migration source intro: Apple Podcasts
  ///
  /// In en, this message translates to:
  /// **'Apple Podcasts has no built-in export. A community shortcut produces an OPML file you can share with audiflow.'**
  String get migrationApplePodcastsBody;

  /// Section label: Apple Podcasts iOS
  ///
  /// In en, this message translates to:
  /// **'On iPhone or iPad'**
  String get migrationApplePodcastsIosLabel;

  /// Apple Podcasts iOS step 1
  ///
  /// In en, this message translates to:
  /// **'Open the shortcut link below on your iPhone or iPad.'**
  String get migrationApplePodcastsIosStep1;

  /// Apple Podcasts iOS step 2
  ///
  /// In en, this message translates to:
  /// **'Tap \'Get Shortcut\' to add it to the Shortcuts app.'**
  String get migrationApplePodcastsIosStep2;

  /// Apple Podcasts iOS step 3
  ///
  /// In en, this message translates to:
  /// **'Run the shortcut. It saves your subscriptions as an .opml file.'**
  String get migrationApplePodcastsIosStep3;

  /// Apple Podcasts iOS step 4
  ///
  /// In en, this message translates to:
  /// **'Open the saved file and tap Share → audiflow.'**
  String get migrationApplePodcastsIosStep4;

  /// Section label: Apple Podcasts macOS
  ///
  /// In en, this message translates to:
  /// **'On Mac'**
  String get migrationApplePodcastsMacLabel;

  /// Apple Podcasts macOS instructions
  ///
  /// In en, this message translates to:
  /// **'The same shortcut runs on macOS. Advanced users can also extract feeds directly from the Apple Podcasts SQLite library.'**
  String get migrationApplePodcastsMacBody;

  /// Button: open Apple Podcasts shortcut
  ///
  /// In en, this message translates to:
  /// **'Open community shortcut'**
  String get migrationApplePodcastsOpenShortcut;

  /// Migration source: Pocket Casts
  ///
  /// In en, this message translates to:
  /// **'From Pocket Casts'**
  String get migrationPocketCastsTitle;

  /// Section label: Pocket Casts web
  ///
  /// In en, this message translates to:
  /// **'On the web'**
  String get migrationPocketCastsWebLabel;

  /// Pocket Casts web step 1
  ///
  /// In en, this message translates to:
  /// **'Open pocketcasts.com in a browser and sign in.'**
  String get migrationPocketCastsWebStep1;

  /// Pocket Casts web step 2
  ///
  /// In en, this message translates to:
  /// **'Go to Settings → Import & Export.'**
  String get migrationPocketCastsWebStep2;

  /// Pocket Casts web step 3
  ///
  /// In en, this message translates to:
  /// **'Choose Export OPML and download the file.'**
  String get migrationPocketCastsWebStep3;

  /// Pocket Casts web step 4
  ///
  /// In en, this message translates to:
  /// **'Open the file on your phone and share it with audiflow.'**
  String get migrationPocketCastsWebStep4;

  /// Section label: Pocket Casts mobile
  ///
  /// In en, this message translates to:
  /// **'In the mobile app'**
  String get migrationPocketCastsAppLabel;

  /// Pocket Casts mobile body
  ///
  /// In en, this message translates to:
  /// **'In the Pocket Casts app (iOS or Android): Profile → Settings → Import & Export → Export OPML.'**
  String get migrationPocketCastsAppBody;

  /// Button: open Pocket Casts web
  ///
  /// In en, this message translates to:
  /// **'Open Pocket Casts on web'**
  String get migrationPocketCastsOpenWeb;

  /// Migration source: Overcast
  ///
  /// In en, this message translates to:
  /// **'From Overcast'**
  String get migrationOvercastTitle;

  /// Overcast intro
  ///
  /// In en, this message translates to:
  /// **'Overcast is iOS-only. Export from the web account page.'**
  String get migrationOvercastBody;

  /// Overcast step 1
  ///
  /// In en, this message translates to:
  /// **'Open overcast.fm and sign in.'**
  String get migrationOvercastStep1;

  /// Overcast step 2
  ///
  /// In en, this message translates to:
  /// **'Scroll to the bottom of the Account page.'**
  String get migrationOvercastStep2;

  /// Overcast step 3
  ///
  /// In en, this message translates to:
  /// **'Tap \'Export OPML\' to download the file.'**
  String get migrationOvercastStep3;

  /// Overcast step 4
  ///
  /// In en, this message translates to:
  /// **'Share the file with audiflow from the Files app.'**
  String get migrationOvercastStep4;

  /// Button: open Overcast web
  ///
  /// In en, this message translates to:
  /// **'Open Overcast on web'**
  String get migrationOvercastOpen;

  /// Migration source: Castbox
  ///
  /// In en, this message translates to:
  /// **'From Castbox'**
  String get migrationCastboxTitle;

  /// Castbox body
  ///
  /// In en, this message translates to:
  /// **'In the Castbox app: Profile → Settings → Backup & Restore → Export. Then share the file with audiflow.'**
  String get migrationCastboxBody;

  /// Migration source: Spotify
  ///
  /// In en, this message translates to:
  /// **'From Spotify'**
  String get migrationSpotifyTitle;

  /// Spotify body
  ///
  /// In en, this message translates to:
  /// **'Spotify does not support OPML export. You will need to find your podcasts again via search — open audiflow\'s Search tab and look up each show by name.'**
  String get migrationSpotifyBody;

  /// Migration source: other / generic
  ///
  /// In en, this message translates to:
  /// **'From other apps'**
  String get migrationOtherTitle;

  /// Generic OPML guidance
  ///
  /// In en, this message translates to:
  /// **'Look for \'Export OPML\' or \'Backup\' in your app\'s settings, then share the OPML file with audiflow.'**
  String get migrationOtherBody;

  /// Settings tile: Getting Started hub
  ///
  /// In en, this message translates to:
  /// **'Getting Started'**
  String get settingsGettingStartedTitle;

  /// Settings tile subtitle
  ///
  /// In en, this message translates to:
  /// **'Migrate from another app, learn the basics'**
  String get settingsGettingStartedSubtitle;

  /// Default force-update title
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get forceUpdateDefaultTitle;

  /// Default hard-update body
  ///
  /// In en, this message translates to:
  /// **'A newer version of Audiflow is required to continue.'**
  String get forceUpdateDefaultBody;

  /// Default soft-update body
  ///
  /// In en, this message translates to:
  /// **'A newer version of Audiflow is available.'**
  String get forceUpdateDefaultSoftBody;

  /// Security-critical title
  ///
  /// In en, this message translates to:
  /// **'Security Update Required'**
  String get forceUpdateSecurityCriticalTitle;

  /// Security-critical body
  ///
  /// In en, this message translates to:
  /// **'Please update Audiflow to address an important security issue.'**
  String get forceUpdateSecurityCriticalBody;

  /// Security-critical soft body
  ///
  /// In en, this message translates to:
  /// **'An important security update is available.'**
  String get forceUpdateSecurityCriticalSoftBody;

  /// Breaking change title
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get forceUpdateBreakingChangeTitle;

  /// Breaking change body
  ///
  /// In en, this message translates to:
  /// **'Audiflow has changes that require an updated app to continue.'**
  String get forceUpdateBreakingChangeBody;

  /// Breaking change soft body
  ///
  /// In en, this message translates to:
  /// **'An update with required changes is available.'**
  String get forceUpdateBreakingChangeSoftBody;

  /// OS drift title
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get forceUpdateOsDriftTitle;

  /// OS drift body
  ///
  /// In en, this message translates to:
  /// **'Please update Audiflow to keep up with the latest platform requirements.'**
  String get forceUpdateOsDriftBody;

  /// OS drift soft body
  ///
  /// In en, this message translates to:
  /// **'A newer version is available with platform improvements.'**
  String get forceUpdateOsDriftSoftBody;

  /// Maintenance title
  ///
  /// In en, this message translates to:
  /// **'Under Maintenance'**
  String get forceUpdateMaintenanceTitle;

  /// Maintenance body
  ///
  /// In en, this message translates to:
  /// **'Audiflow is temporarily unavailable. Please try again later.'**
  String get forceUpdateMaintenanceBody;

  /// Update now button
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get forceUpdateActionUpdateNow;

  /// Later (dismiss soft banner)
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get forceUpdateActionLater;

  /// Retry maintenance check
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get forceUpdateActionRetry;

  /// Quit app (Android only)
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get forceUpdateActionQuit;

  /// First-launch privacy consent screen title
  ///
  /// In en, this message translates to:
  /// **'Welcome to audiflow'**
  String get consentTitle;

  /// Short intro shown above the summary bullets
  ///
  /// In en, this message translates to:
  /// **'Before you get started, here is how audiflow handles your data.'**
  String get consentIntro;

  /// Summary bullet about usage analytics
  ///
  /// In en, this message translates to:
  /// **'We collect anonymous usage and playback information to improve the app.'**
  String get consentSummaryUsage;

  /// Summary bullet about crash reporting
  ///
  /// In en, this message translates to:
  /// **'Crash and error reports are sent to help us fix bugs.'**
  String get consentSummaryCrash;

  /// Summary bullet stating no direct PII collected
  ///
  /// In en, this message translates to:
  /// **'We do not collect your name, email, or phone number.'**
  String get consentSummaryNoPii;

  /// Summary bullet about opt-out availability
  ///
  /// In en, this message translates to:
  /// **'You can turn off analytics any time in Settings.'**
  String get consentSummaryOptOut;

  /// Button/link that opens the full policy in an in-app browser
  ///
  /// In en, this message translates to:
  /// **'Read full Privacy Policy'**
  String get consentReadFullLink;

  /// Checkbox label gating the Continue button
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Privacy Policy'**
  String get consentAgreeCheckbox;

  /// Primary button to accept and proceed past consent
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get consentContinueButton;

  /// Privacy settings tile that opens the full privacy policy in an in-app browser
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacyPolicyLinkTitle;

  /// Privacy policy tile subtitle
  ///
  /// In en, this message translates to:
  /// **'Read the full policy'**
  String get settingsPrivacyPolicyLinkSubtitle;

  /// Parental control settings screen title
  ///
  /// In en, this message translates to:
  /// **'Parental Control'**
  String get parentalControlTitle;

  /// Restricted mode toggle label
  ///
  /// In en, this message translates to:
  /// **'Restricted Mode'**
  String get parentalControlEnable;

  /// Restricted mode toggle subtitle
  ///
  /// In en, this message translates to:
  /// **'Hide discovery and lock subscription changes'**
  String get parentalControlEnableSubtitle;

  /// PIN setup screen title
  ///
  /// In en, this message translates to:
  /// **'Set a PIN'**
  String get parentalControlPinSetupTitle;

  /// PIN setup screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Enter a 4-8 digit PIN'**
  String get parentalControlPinSetupSubtitle;

  /// Snackbar shown after first-time PIN setup. Setting a PIN enables Restricted Mode automatically, so this confirms both in one message.
  ///
  /// In en, this message translates to:
  /// **'PIN saved. Restricted Mode is now on.'**
  String get parentalControlSetupCompleteNotice;

  /// Confirm PIN field label
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get parentalControlPinConfirm;

  /// Change PIN list tile label
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get parentalControlPinChange;

  /// New PIN field label
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get parentalControlPinNew;

  /// PIN sheet headline when subscribing
  ///
  /// In en, this message translates to:
  /// **'Subscribe to this podcast'**
  String get parentalControlPinEntryReasonSubscribe;

  /// PIN sheet headline when unsubscribing
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe from this podcast'**
  String get parentalControlPinEntryReasonUnsubscribe;

  /// PIN sheet headline when importing OPML
  ///
  /// In en, this message translates to:
  /// **'Import OPML'**
  String get parentalControlPinEntryReasonOpmlImport;

  /// PIN sheet headline for deep link
  ///
  /// In en, this message translates to:
  /// **'Open this link'**
  String get parentalControlPinEntryReasonDeepLink;

  /// PIN sheet headline for parental settings
  ///
  /// In en, this message translates to:
  /// **'Change Parental Control'**
  String get parentalControlPinEntryReasonParentalSettings;

  /// PIN sheet headline for developer settings
  ///
  /// In en, this message translates to:
  /// **'Open Developer settings'**
  String get parentalControlPinEntryReasonDeveloperSettings;

  /// PIN sheet headline when resetting all app data
  ///
  /// In en, this message translates to:
  /// **'Reset all app data'**
  String get parentalControlPinEntryReasonResetData;

  /// Placeholder text in the PIN entry field — terse, since the prompt above already names which PIN.
  ///
  /// In en, this message translates to:
  /// **'4–8 digits'**
  String get parentalControlPinEntryHint;

  /// Subtitle on the PIN entry sheet explaining which PIN is being requested.
  ///
  /// In en, this message translates to:
  /// **'Enter your Parental Control PIN to continue.'**
  String get parentalControlPinEntryPrompt;

  /// Wrong-PIN error shown with remaining attempt count before lockout.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN. {remaining} attempts remaining.'**
  String parentalControlPinIncorrect(int remaining);

  /// Lockout error shown with seconds remaining until PIN entry is re-enabled.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds}s.'**
  String parentalControlLockoutCountdown(int seconds);

  /// Generic error when PIN verification fails due to storage error (not wrong PIN).
  ///
  /// In en, this message translates to:
  /// **'Could not verify PIN. Please try again.'**
  String get parentalControlPinSheetError;

  /// Forgot PIN help text. Reset-all-data is itself PIN-gated under Restricted Mode, so the honest recovery is OS-level uninstall; OPML export preserves the subscription list across the reinstall.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN? There is no in-app recovery. Uninstall and reinstall the app to clear the PIN — this also clears subscriptions, downloads, and history. Export your subscriptions to an OPML file first from Storage & Data, then re-import after reinstalling to restore them.'**
  String get parentalControlForgotPinBanner;

  /// Toggle to hide explicit episodes
  ///
  /// In en, this message translates to:
  /// **'Hide explicit episodes'**
  String get parentalControlHideExplicitToggle;

  /// Unlock timeout dropdown label
  ///
  /// In en, this message translates to:
  /// **'Auto re-lock after'**
  String get parentalControlUnlockTimeoutLabel;

  /// Button label to store the PIN locally on the PIN setup and change screens. The PIN is saved on-device only, never sent anywhere.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get parentalControlSavePin;

  /// Button label to confirm the entered PIN and unlock on the PIN entry sheet.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get parentalControlUnlock;

  /// Cancel button label on PIN entry sheet
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get parentalControlCancel;

  /// Error text when parental control settings cannot be loaded
  ///
  /// In en, this message translates to:
  /// **'Settings unavailable — restart the app.'**
  String get parentalControlSettingsUnavailable;

  /// Message shown when redirected due to restricted mode
  ///
  /// In en, this message translates to:
  /// **'Restricted Mode is on. Open the gate from Settings.'**
  String get parentalControlRestrictedRedirect;

  /// Unlock timeout dropdown option (1 minute).
  ///
  /// In en, this message translates to:
  /// **'1 min'**
  String get parentalControlUnlockTimeout1Min;

  /// Unlock timeout dropdown option (5 minutes).
  ///
  /// In en, this message translates to:
  /// **'5 min'**
  String get parentalControlUnlockTimeout5Min;

  /// Unlock timeout dropdown option (15 minutes).
  ///
  /// In en, this message translates to:
  /// **'15 min'**
  String get parentalControlUnlockTimeout15Min;

  /// Snackbar shown when a parental control setting fails to persist.
  ///
  /// In en, this message translates to:
  /// **'Could not save the change. Please try again.'**
  String get parentalControlSettingsSaveError;

  /// Snackbar when a podcast setting fails to save
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the setting.'**
  String get podcastSettingsSaveFailed;

  /// Snackbar shown when toggling hide-explicit fails.
  ///
  /// In en, this message translates to:
  /// **'Could not change the setting. Please try again.'**
  String get parentalControlToggleFailed;

  /// Snackbar shown when a gated action is denied (gate not unlocked).
  ///
  /// In en, this message translates to:
  /// **'Restricted Mode is on. Unlock from Settings to continue.'**
  String get parentalControlAccessDenied;

  /// Episode detail primary button for an unplayed episode without a known duration
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get episodeDetailPlay;

  /// Episode detail primary button for an unplayed episode
  ///
  /// In en, this message translates to:
  /// **'Play · {duration}'**
  String episodeDetailPlayWithDuration(String duration);

  /// Episode detail primary button for an episode in progress
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get episodeDetailResume;

  /// Episode detail primary button while the episode plays
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get episodeDetailPause;

  /// Episode detail primary button for a played episode
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get episodeDetailPlayAgain;

  /// Title of the show notes card on episode detail
  ///
  /// In en, this message translates to:
  /// **'About this episode'**
  String get episodeDetailAbout;

  /// Expands the clamped show notes
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get episodeDetailShowMore;

  /// Collapses the expanded show notes
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get episodeDetailShowLess;

  /// Header of the playback record section on episode detail
  ///
  /// In en, this message translates to:
  /// **'Playback history'**
  String get episodeDetailPlaybackRecord;

  /// Count value in the playback record
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time} other{{count} times}}'**
  String episodeDetailTimes(int count);

  /// Episode detail menu item that opens the podcast
  ///
  /// In en, this message translates to:
  /// **'Open podcast'**
  String get episodeDetailOpenPodcast;

  /// Queue choice on episode detail that appends the episode
  ///
  /// In en, this message translates to:
  /// **'Add to end of queue'**
  String get episodeDetailAddToEnd;

  /// CarPlay list of the playback queue
  ///
  /// In en, this message translates to:
  /// **'Up Next'**
  String get carUpNextTab;

  /// Android Auto tab listing episodes started but not finished
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get carInProgressTab;

  /// In-car (CarPlay, Android Auto) tab listing the user's stations
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get carStationsTab;

  /// In-car (CarPlay, Android Auto) tab listing subscribed podcasts
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get carLibraryTab;

  /// In-car (CarPlay, Android Auto) tab listing downloaded episodes
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get carDownloadsTab;

  /// In-car (CarPlay, Android Auto) empty Up Next list
  ///
  /// In en, this message translates to:
  /// **'Nothing up next'**
  String get carUpNextEmpty;

  /// In-car (CarPlay, Android Auto) empty Stations list
  ///
  /// In en, this message translates to:
  /// **'No stations yet'**
  String get carStationsEmpty;

  /// In-car (CarPlay, Android Auto) empty Library list
  ///
  /// In en, this message translates to:
  /// **'No subscriptions yet'**
  String get carLibraryEmpty;

  /// In-car (CarPlay, Android Auto) empty Downloads list
  ///
  /// In en, this message translates to:
  /// **'No downloaded episodes'**
  String get carDownloadsEmpty;

  /// In-car (CarPlay, Android Auto) empty episode list of a podcast
  ///
  /// In en, this message translates to:
  /// **'No episodes'**
  String get carPodcastEmpty;

  /// In-car (CarPlay, Android Auto) list shown when its data failed to load
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this list'**
  String get carLoadFailed;

  /// Search screen button and dialog title for adding a podcast by its RSS feed URL
  ///
  /// In en, this message translates to:
  /// **'Add by RSS feed URL'**
  String get feedLinkAddByUrl;

  /// Hint in the add-by-URL dialog field
  ///
  /// In en, this message translates to:
  /// **'Feed URL or podcast link'**
  String get feedLinkDialogHint;

  /// Error under the add-by-URL field when the text is not a link
  ///
  /// In en, this message translates to:
  /// **'Enter a web link, such as https://example.com/feed.xml'**
  String get feedLinkDialogInvalid;

  /// Add-by-URL dialog confirm action and the action that opens a pasted feed link
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get feedLinkOpen;

  /// Title shown in search when the field holds a feed URL or podcast link
  ///
  /// In en, this message translates to:
  /// **'Open podcast from this link'**
  String get feedLinkPanelTitle;

  /// Error when the pasted link is from a service that does not expose RSS, such as Spotify
  ///
  /// In en, this message translates to:
  /// **'{platform} links don\'t include an RSS feed. Paste the show\'s RSS feed URL instead.'**
  String feedLinkErrorUnsupported(String platform);

  /// Error when a podcast app link has no RSS feed in the directory
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find an RSS feed for this podcast.'**
  String get feedLinkErrorNotFound;

  /// Error when the pasted URL answers with something other than a podcast RSS feed
  ///
  /// In en, this message translates to:
  /// **'This link isn\'t a podcast RSS feed.'**
  String get feedLinkErrorNotFeed;

  /// Error when the feed host answers with a server error
  ///
  /// In en, this message translates to:
  /// **'The server couldn\'t return the feed. Try again later.'**
  String get feedLinkErrorServer;

  /// Settings row for syncing the library between the user's devices
  ///
  /// In en, this message translates to:
  /// **'Sync Across Devices'**
  String get settingsDeviceSyncTitle;

  /// Subtitle of the device sync settings row
  ///
  /// In en, this message translates to:
  /// **'Subscriptions and progress on all your devices'**
  String get settingsDeviceSyncSubtitle;

  /// Explains device sync on its settings screen while sync is off
  ///
  /// In en, this message translates to:
  /// **'Keep subscriptions, play progress, and stations the same on all your devices. Your queue and downloads stay separate on each device. Everything is encrypted on the device; the sync server can\'t read it.'**
  String get syncIntro;

  /// Starts a new sync account with this device's library
  ///
  /// In en, this message translates to:
  /// **'Turn On Sync'**
  String get syncTurnOn;

  /// Subtitle of the turn on sync row
  ///
  /// In en, this message translates to:
  /// **'Start with this device\'s library'**
  String get syncTurnOnSubtitle;

  /// Joins the sync account another device already uses
  ///
  /// In en, this message translates to:
  /// **'Join from Another Device'**
  String get syncJoin;

  /// Subtitle of the join row
  ///
  /// In en, this message translates to:
  /// **'Scan a QR code or enter a recovery code'**
  String get syncJoinSubtitle;

  /// Header of the sync status section
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get syncStatusHeader;

  /// Sync phase: off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get syncStatusOff;

  /// Sync phase: on, not connected because the app is in the background
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get syncStatusIdle;

  /// Sync phase: connecting and catching up
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get syncStatusConnecting;

  /// Sync phase: connected and caught up
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncStatusConnected;

  /// Sync phase: a connection failed and is retried
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the sync server. Retrying…'**
  String get syncStatusRetrying;

  /// Sync phase: the server refused this device
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get syncStatusFailed;

  /// Why sync stopped: the device is no longer enrolled
  ///
  /// In en, this message translates to:
  /// **'Another of your devices removed this one from sync. To sync it again, turn sync off, then join with the new code from one of your other devices.'**
  String get syncFailedRemoved;

  /// Why sync stopped: the app version is too old
  ///
  /// In en, this message translates to:
  /// **'Update Audiflow to keep syncing.'**
  String get syncFailedTooOld;

  /// Why sync stopped: creating the account was cut short
  ///
  /// In en, this message translates to:
  /// **'Setup didn\'t finish. Turn sync off, then on again.'**
  String get syncFailedSetup;

  /// Why sync stopped: a frame could not be decrypted or decoded
  ///
  /// In en, this message translates to:
  /// **'A change from another device couldn\'t be read. Update Audiflow on all your devices.'**
  String get syncFailedUnreadable;

  /// Why joining failed: the account has reached its device limit
  ///
  /// In en, this message translates to:
  /// **'This sync already has as many devices as it can. Remove one from another device, then turn sync off here and join again.'**
  String get syncFailedTooManyDevices;

  /// Why joining failed: the relay lists this device id with a different key
  ///
  /// In en, this message translates to:
  /// **'This device is still in this sync\'s device list from before. Remove it on another device, then turn sync off here and join again with the new code.'**
  String get syncFailedDeviceTaken;

  /// Why sync stopped: any other refusal
  ///
  /// In en, this message translates to:
  /// **'Sync stopped. It tries again when you next open the app.'**
  String get syncFailedOther;

  /// Opens the QR code for another device to scan
  ///
  /// In en, this message translates to:
  /// **'Add a Device'**
  String get syncAddDevice;

  /// Subtitle of the add device row
  ///
  /// In en, this message translates to:
  /// **'Show the QR code and recovery code'**
  String get syncAddDeviceSubtitle;

  /// Header of the list of synced devices
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get syncDevicesHeader;

  /// Shown when the device list is not known yet
  ///
  /// In en, this message translates to:
  /// **'The list appears once this device connects.'**
  String get syncDevicesEmpty;

  /// Marks the current device in the device list
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get syncThisDevice;

  /// Stops sync on this device only
  ///
  /// In en, this message translates to:
  /// **'Turn Off Sync on This Device'**
  String get syncTurnOff;

  /// Title of the turn off confirmation
  ///
  /// In en, this message translates to:
  /// **'Turn off sync?'**
  String get syncTurnOffTitle;

  /// Body of the turn off confirmation
  ///
  /// In en, this message translates to:
  /// **'This device stops syncing and keeps its library as it is. Your other devices keep syncing.'**
  String get syncTurnOffContent;

  /// Confirms turning sync off
  ///
  /// In en, this message translates to:
  /// **'Turn Off'**
  String get syncTurnOffAction;

  /// Snackbar when turning sync on, off, or joining fails locally
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change sync. Try again.'**
  String get syncActionFailed;

  /// How to use the QR code
  ///
  /// In en, this message translates to:
  /// **'On the other device, open Settings > Sync Across Devices > Join from Another Device and scan this code.'**
  String get syncQrInstructions;

  /// Header of the recovery code section
  ///
  /// In en, this message translates to:
  /// **'Recovery Code'**
  String get syncRecoveryCodeHeader;

  /// Reveals the recovery code
  ///
  /// In en, this message translates to:
  /// **'Show Recovery Code'**
  String get syncRecoveryCodeShow;

  /// Warning under the recovery code
  ///
  /// In en, this message translates to:
  /// **'Anyone with this code or the QR code can read your synced data. Write it down and keep it private: it brings your library back if you lose all your devices.'**
  String get syncRecoveryCodeWarning;

  /// Title of the join screen
  ///
  /// In en, this message translates to:
  /// **'Join Sync'**
  String get syncJoinTitle;

  /// How to scan
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code shown on your other device under Add a Device.'**
  String get syncScanInstructions;

  /// Snackbar when a scanned QR code is not a sync code
  ///
  /// In en, this message translates to:
  /// **'That isn\'t an Audiflow sync code.'**
  String get syncScanInvalid;

  /// Shown when the scanner cannot start
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t available. Allow camera access in Settings, or enter the recovery code.'**
  String get syncCameraUnavailable;

  /// Opens recovery code entry
  ///
  /// In en, this message translates to:
  /// **'Enter Recovery Code'**
  String get syncEnterCode;

  /// Hint text in the recovery code field
  ///
  /// In en, this message translates to:
  /// **'XXXX-XXXX-…'**
  String get syncEnterCodeHint;

  /// Error under the recovery code field
  ///
  /// In en, this message translates to:
  /// **'That code doesn\'t check out. Check each character and try again.'**
  String get syncEnterCodeInvalid;

  /// Title of the join confirmation
  ///
  /// In en, this message translates to:
  /// **'Join sync?'**
  String get syncJoinConfirmTitle;

  /// Body of the join confirmation
  ///
  /// In en, this message translates to:
  /// **'This device\'s library merges with your other devices\'. Where they differ, the newer change wins, so podcasts unsubscribed on another device are unsubscribed here too.'**
  String get syncJoinConfirmContent;

  /// Confirms joining
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get syncJoinAction;

  /// Title of the turn on confirmation
  ///
  /// In en, this message translates to:
  /// **'Turn on sync?'**
  String get syncTurnOnConfirmTitle;

  /// Body of the turn on confirmation
  ///
  /// In en, this message translates to:
  /// **'A new sync starts with this device\'s library. If another device already syncs, join it instead.'**
  String get syncTurnOnConfirmContent;

  /// Title of the warning shown before starting a new sync when the user already has one
  ///
  /// In en, this message translates to:
  /// **'Start a new sync?'**
  String get syncTurnOnSplitTitle;

  /// Body of the warning shown before starting a new sync when the user already has one
  ///
  /// In en, this message translates to:
  /// **'Your devices already sync together. Starting a new sync here separates this device from them: they stop sharing subscriptions, progress, and settings with it.\n\nTo sync with them again, choose Join Instead and scan the QR code from Add a Device on one of them.'**
  String get syncTurnOnSplitContent;

  /// Destructive button that starts a separate new sync anyway
  ///
  /// In en, this message translates to:
  /// **'Start New Sync'**
  String get syncTurnOnSplitAction;

  /// Button that opens the join screen instead of starting a new sync
  ///
  /// In en, this message translates to:
  /// **'Join Instead'**
  String get syncTurnOnJoinInstead;

  /// Footer of the device list when it has other devices: how to rename this one and remove another
  ///
  /// In en, this message translates to:
  /// **'Tap this device to rename it. Tap another device to remove it from sync, for example one you lost or sold.'**
  String get syncDevicesFooter;

  /// Footer of the device list when this device is the only one
  ///
  /// In en, this message translates to:
  /// **'Tap this device to rename it.'**
  String get syncDevicesFooterAlone;

  /// Title of the dialog that renames this device in the sync device list
  ///
  /// In en, this message translates to:
  /// **'Name of This Device'**
  String get syncRenameTitle;

  /// Label of the device name field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get syncRenameLabel;

  /// Confirms the new device name
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get syncRenameAction;

  /// Snackbar when renaming this device fails
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t rename the device. Try again.'**
  String get syncRenameFailed;

  /// Title of the remove device confirmation
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”?'**
  String syncRemoveTitle(String name);

  /// Body of the remove device confirmation
  ///
  /// In en, this message translates to:
  /// **'It stops syncing. The QR code and recovery code change, so it can only join again with the new code: if you keep the recovery code, save the new one from Add a Device. Your other devices keep syncing.'**
  String get syncRemoveContent;

  /// Confirms removing a device from sync
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get syncRemoveAction;

  /// Snackbar when a device is tapped for removal while sync is not connected
  ///
  /// In en, this message translates to:
  /// **'Removing a device needs a connection. Try again once sync is connected.'**
  String get syncRemoveNeedsConnection;

  /// Snackbar after a device was removed from sync
  ///
  /// In en, this message translates to:
  /// **'Removed “{name}”. The recovery code has changed.'**
  String syncRemoved(String name);

  /// Snackbar when removing a device fails
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove the device. Try again.'**
  String get syncRemoveFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
