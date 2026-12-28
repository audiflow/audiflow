// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonRetry => '再試行';

  @override
  String get commonClear => 'クリア';

  @override
  String get commonOk => 'OK';

  @override
  String get commonDelete => '削除';

  @override
  String get commonLoading => '読み込み中...';

  @override
  String get commonComingSoon => '近日公開';

  @override
  String get commonDone => '完了';

  @override
  String get errorNetwork => '接続できませんでした。インターネット接続を確認して、もう一度お試しください。';

  @override
  String get errorGeneric => '問題が発生しました。しばらくしてから再試行してください。';

  @override
  String get errorFeedUnavailable =>
      'このフィードは利用できません。配信元で番組が移動または削除された可能性があります。';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsAppearanceTitle => '外観';

  @override
  String get settingsAppearanceSubtitle => 'テーマ、言語、文字サイズ、触覚';

  @override
  String get settingsPlaybackTitle => '再生';

  @override
  String get settingsPlaybackSubtitle => '速度、スキップ、自動完了';

  @override
  String get settingsDownloadsTitle => 'ダウンロード';

  @override
  String get settingsDownloadsSubtitle => 'WiFi、自動削除、同時ダウンロード数';

  @override
  String get settingsFeedSyncTitle => 'フィード同期';

  @override
  String get settingsFeedSyncSubtitle => '更新間隔、バックグラウンド同期';

  @override
  String get settingsStorageTitle => 'ストレージとデータ';

  @override
  String get settingsStorageSubtitle => 'キャッシュ、OPML、データ管理';

  @override
  String get settingsAboutTitle => 'アプリについて';

  @override
  String get settingsAboutSubtitle => 'バージョン、ライセンス、サポート';

  @override
  String get settingsParentalControlTitle => 'ペアレンタルコントロール';

  @override
  String get settingsParentalControlSubtitle => 'PIN、制限モード、再ロックタイマー';

  @override
  String get appearanceThemeMode => 'テーマモード';

  @override
  String get appearanceThemeLight => 'ライト';

  @override
  String get appearanceThemeDark => 'ダーク';

  @override
  String get appearanceThemeSystem => 'システム';

  @override
  String get appearanceLanguage => '言語';

  @override
  String get appearanceLanguageEnglish => 'English';

  @override
  String get appearanceLanguageJapanese => '日本語';

  @override
  String get appearanceTextSize => '文字サイズ';

  @override
  String get appearanceTextSmall => '小';

  @override
  String get appearanceTextMedium => '中';

  @override
  String get appearanceTextLarge => '大';

  @override
  String get appearancePreviewText => '現在のサイズでのプレビュー';

  @override
  String get playbackDefaultSpeed => 'デフォルト再生速度';

  @override
  String get playbackSkipForward => 'スキップ（秒）';

  @override
  String get playbackSkipBackward => '巻き戻し（秒）';

  @override
  String get playbackAutoCompleteThreshold => '自動完了しきい値';

  @override
  String get playbackContinuousTitle => '連続再生';

  @override
  String get playbackContinuousSubtitle => 'キュー内の次のエピソードを自動再生';

  @override
  String get playbackAutoPlayOrderTitle => '自動再生の順序';

  @override
  String get playbackAutoPlayOrderSubtitle => 'エピソードリストからの自動キュー追加時の順序';

  @override
  String get playbackAutoPlayOrderOldestFirst => '古い順';

  @override
  String get playbackAutoPlayOrderAsDisplayed => '表示順';

  @override
  String get playOrderMenuTitle => '再生順序';

  @override
  String get podcastDetailDescriptionMenuTitle => '番組情報';

  @override
  String get podcastDetailAudioSettingsMenuTitle => 'オーディオ設定';

  @override
  String get podcastDetailDescriptionSheetTitle => '概要';

  @override
  String get podcastDetailNoDescription => '概要はありません';

  @override
  String get podcastDetailSettingsTooltip => '設定';

  @override
  String get podcastDetailSettingsSheetTitle => '設定';

  @override
  String playOrderFollowGlobal(String resolvedOrder) {
    return '全体設定に従う（$resolvedOrder）';
  }

  @override
  String playOrderFollowParent(String resolvedOrder) {
    return '上位の設定に従う（$resolvedOrder）';
  }

  @override
  String get playOrderOldestFirst => '古い順';

  @override
  String get playOrderAsDisplayed => '表示順';

  @override
  String get playOrderAsDisplayedSubtitle => 'リストの並び順（新しい順・古い順）に従います';

  @override
  String get playbackDuckInterruptionBehaviorTitle => '通知音での挙動';

  @override
  String get playbackDuckInterruptionBehaviorSubtitle => '通知音など短い割り込みにどう反応するか';

  @override
  String get playbackDuckInterruptionBehaviorDuck => '音量を下げる';

  @override
  String get playbackDuckInterruptionBehaviorPause => '一時停止';

  @override
  String get downloadsWifiOnlyTitle => 'WiFiのみダウンロード';

  @override
  String get downloadsWifiOnlySubtitle => 'WiFi接続時のみダウンロード';

  @override
  String get downloadsAutoDeleteTitle => '再生後に自動削除';

  @override
  String get downloadsAutoDeleteSubtitle => '自動ダウンロードしたエピソードを、再生が終わって24時間後に削除';

  @override
  String get downloadsKeepCountTitle => '自動ダウンロードの保持件数';

  @override
  String get downloadsKeepCountSubtitle =>
      '番組ごとに、まだ聴いていない自動ダウンロードをこの件数まで残し、古いものから削除します';

  @override
  String downloadsKeepCountOption(int count) {
    return '$count件';
  }

  @override
  String downloadsKeepCountFollowGlobal(int count) {
    return '全体設定に従う（$count件）';
  }

  @override
  String get podcastAutoDownloadPausedTitle => '自動ダウンロードを一時停止中';

  @override
  String get podcastAutoDownloadPausedSubtitle =>
      'しばらく再生していないため停止しました。エピソードを再生すると再開します。';

  @override
  String get podcastAutoDownloadResume => '再開';

  @override
  String get downloadsMaxConcurrent => '最大同時ダウンロード数';

  @override
  String get feedSyncAutoSyncTitle => '自動同期';

  @override
  String get feedSyncAutoSyncSubtitle => 'ポッドキャストフィードを自動更新';

  @override
  String get feedSyncInterval => '同期間隔';

  @override
  String get feedSyncInterval30min => '30分';

  @override
  String get feedSyncInterval1hour => '1時間';

  @override
  String get feedSyncInterval2hours => '2時間';

  @override
  String get feedSyncInterval4hours => '4時間';

  @override
  String get feedSyncWifiOnlyTitle => 'WiFiのみ同期';

  @override
  String get feedSyncWifiOnlySubtitle => 'WiFi接続時のみフィードを同期';

  @override
  String get feedSyncNotifyNewEpisodesTitle => '新しいエピソードの通知';

  @override
  String get feedSyncNotifyNewEpisodesSubtitle =>
      'バックグラウンド更新で新しいエピソードが見つかったときに通知を表示';

  @override
  String get feedSyncInterval15min => '15分ごと';

  @override
  String get feedSyncInterval3hours => '3時間ごと';

  @override
  String get feedSyncInterval6hours => '6時間ごと';

  @override
  String get feedSyncInterval12hours => '12時間ごと';

  @override
  String get notificationPermissionRequiredTitle => '権限が必要です';

  @override
  String get notificationPermissionRequiredMessage =>
      '通知の権限が拒否されました。システム設定から有効にしてください。';

  @override
  String get notificationPermissionOpenSettings => '設定を開く';

  @override
  String get storageImageCache => '画像キャッシュ';

  @override
  String get storageImageCacheSubtitle => '一時ファイルとキャッシュ画像を削除';

  @override
  String get storageClearCache => 'キャッシュをクリア';

  @override
  String get storageClearCacheTitle => 'キャッシュをクリアしますか？';

  @override
  String get storageClearCacheContent =>
      'すべての一時ファイルとキャッシュ画像が削除されます。必要に応じて再ダウンロードされます。';

  @override
  String get storageCacheCleared => 'キャッシュをクリアしました';

  @override
  String get storageStreamCache => '再生キャッシュ';

  @override
  String storageStreamCacheSubtitle(String size, String limit) {
    return '$limit のうち $size を使用中。ストリーミング再生の音声を保存します（ダウンロードは含みません）';
  }

  @override
  String get storageStreamCacheSubtitleNoSize =>
      'ストリーミング再生の音声を保存します（ダウンロードは含みません）';

  @override
  String get storageClearStreamCacheTitle => '再生キャッシュを消去しますか？';

  @override
  String get storageClearStreamCacheContent =>
      'ストリーミング再生で保存した音声は、次に再生するときに取得し直します。ダウンロード済みのエピソードには影響しません。';

  @override
  String get storageStreamCacheCleared => '再生キャッシュを消去しました';

  @override
  String get storageStreamCacheClearFailed => '再生キャッシュを消去できませんでした';

  @override
  String get storagePodcastCache => 'ポッドキャストキャッシュ';

  @override
  String get storagePodcastCacheSubtitle => 'スマートプレイリストのグループ分けをリセットし、フィードを再取得';

  @override
  String get storageClearPodcastCacheTitle => 'ポッドキャストキャッシュをクリアしますか？';

  @override
  String get storageClearPodcastCacheContent =>
      'スマートプレイリストのグループ分けがリセットされ、次回アクセス時にフィードが再ダウンロードされます。再生履歴と設定は保持されます。';

  @override
  String get storagePodcastCacheCleared => 'ポッドキャストキャッシュをクリアしました';

  @override
  String get storageSearchHistory => '検索履歴';

  @override
  String get storageSearchHistorySubtitle => '検索候補をクリア';

  @override
  String get storageClearSearchHistoryTitle => '検索履歴をクリアしますか？';

  @override
  String get storageClearSearchHistoryContent => '保存された検索候補がすべて削除されます。';

  @override
  String get storageSearchHistoryCleared => '検索履歴をクリアしました';

  @override
  String get storageExportTitle => '購読をエクスポート';

  @override
  String get storageExportSubtitle => 'OPMLファイルとして保存';

  @override
  String get storageExport => 'エクスポート';

  @override
  String get storageExportEmpty => 'エクスポートする購読がありません';

  @override
  String get storageExportSuccess => '購読をエクスポートしました';

  @override
  String get storageExportError => 'エクスポートに失敗しました';

  @override
  String get storageBackupExportTitle => 'バックアップを書き出す';

  @override
  String get storageBackupExportSubtitle => '購読、再生位置、ステーション、設定をファイルに保存します';

  @override
  String get storageBackupExportSuccess => 'バックアップを書き出しました';

  @override
  String storageBackupExportPartial(int count) {
    return 'バックアップを書き出しました。フィードをまだ読み込めていないため、$count件のポッドキャストは含まれていません。更新してから再度書き出してください';
  }

  @override
  String get storageBackupExportError => 'バックアップを作成できませんでした。データは変更されていません';

  @override
  String get storageBackupRestoreTitle => 'バックアップから復元';

  @override
  String get storageBackupRestoreSubtitle => 'バックアップファイルをこの端末に統合します';

  @override
  String get storageBackupRestore => '復元';

  @override
  String get storageBackupNotABackup => 'Audiflow のバックアップファイルではありません';

  @override
  String get storageBackupDamaged => 'バックアップファイルが壊れています';

  @override
  String get storageBackupTooNew =>
      '新しいバージョンの Audiflow で作られたファイルです。アプリを更新してください';

  @override
  String get storageBackupUnreadable => 'ファイルを読み込めませんでした';

  @override
  String get backupRestoreConfirmTitle => 'バックアップを復元';

  @override
  String backupRestoreCreated(String date, String platform) {
    return '$dateに$platformで作成';
  }

  @override
  String backupRestorePodcasts(int count) {
    return 'ポッドキャスト $count件';
  }

  @override
  String backupRestoreEpisodes(int count) {
    return '再生記録のあるエピソード $count件';
  }

  @override
  String backupRestoreStations(int count) {
    return 'ステーション $count件';
  }

  @override
  String get backupRestoreMergeNote =>
      '復元すると、バックアップの内容がこの端末に統合されます。バックアップより後にこの端末で変更した内容はそのまま残ります。バックアップの内容だけにしたい場合は、先にすべてのデータをリセットしてください。';

  @override
  String get backupRestoreAction => '復元';

  @override
  String get backupRestoreSuccess => '復元しました。フィードを読み込むとポッドキャストが更新されます';

  @override
  String get backupRestoreFailed => '復元を完了できませんでした。もう一度お試しください';

  @override
  String get continuityRestoreNotice => '以前のデバイスからデータを引き継ぎました';

  @override
  String get parentalControlPinEntryReasonRestoreBackup => 'バックアップから復元';

  @override
  String get parentalControlPinEntryReasonSyncJoin => 'ほかの端末の同期に参加';

  @override
  String get storageImportTitle => '購読をインポート';

  @override
  String get storageImportSubtitle => 'OPMLファイルからインポート';

  @override
  String get storageImport => 'インポート';

  @override
  String get storageDangerZone => '危険ゾーン';

  @override
  String get storageResetTitle => 'すべてのデータをリセット';

  @override
  String get storageResetSubtitle => 'すべてのデータを削除して初期状態に戻す';

  @override
  String get storageResetDialogTitle => 'すべてのデータをリセットしますか？';

  @override
  String get storageResetDialogContent =>
      '購読、ダウンロード、再生履歴、設定を含むすべてのデータが完全に削除されます。';

  @override
  String get storageResetTypeConfirm => '確認のため RESET と入力:';

  @override
  String get storageResetButton => 'リセット';

  @override
  String get storageResetComplete => 'データのリセットが完了しました';

  @override
  String get storageResetFailed => 'リセットに失敗しました';

  @override
  String get storageImportComplete => 'インポート完了';

  @override
  String storageImportedCount(int count) {
    return '$count件のポッドキャストをインポートしました';
  }

  @override
  String storageAlreadySubscribedCount(int count) {
    return '$count件は購読済み';
  }

  @override
  String storageFailedCount(int count) {
    return '$count件が失敗';
  }

  @override
  String get aboutVersion => 'バージョン';

  @override
  String get aboutLicenses => 'オープンソースライセンス';

  @override
  String get aboutSendFeedback => 'フィードバックを送る';

  @override
  String get aboutSendFeedbackLaunchFailed => 'フィードバックページを開けませんでした';

  @override
  String get aboutRateApp => 'アプリを評価';

  @override
  String get aboutRateAppLaunchFailed => 'ストアを開けませんでした';

  @override
  String get reviewPromptTitle => 'audiflow はいかがですか？';

  @override
  String get reviewPromptBody => 'audiflow を気に入っていただけたら、評価で他のリスナーにも教えてあげてください。';

  @override
  String get reviewPromptRateNow => '今すぐ評価';

  @override
  String get reviewPromptLater => 'あとで';

  @override
  String get reviewPromptDontAskAgain => '今後表示しない';

  @override
  String get libraryTitle => 'ライブラリ';

  @override
  String librarySyncResult(int successCount, int errorCount) {
    return '$successCount件のフィードを同期、$errorCount件が失敗';
  }

  @override
  String librarySyncSuccess(int count) {
    return '$count件のフィードを同期しました';
  }

  @override
  String get libraryContinueListening => '続きから再生';

  @override
  String get libraryNewEpisodes => '新着エピソードあり';

  @override
  String get libraryFilterHint => '番組を絞り込む';

  @override
  String get libraryFilterNoMatch => '一致する番組はありません';

  @override
  String get libraryPodcastsSection => 'ポッドキャスト';

  @override
  String libraryUpdatedOn(String date) {
    return '$date更新';
  }

  @override
  String get libraryEmpty => '購読がありません';

  @override
  String get libraryEmptySubtitle => 'ポッドキャストを検索して購読しましょう';

  @override
  String get libraryLoadError => '購読の読み込みに失敗しました';

  @override
  String get librarySortByLatestEpisode => '最新エピソード順';

  @override
  String get librarySortBySubscribedAt => '登録日順';

  @override
  String get librarySortByAlphabetical => '名前順';

  @override
  String get librarySortTooltip => '並び替え';

  @override
  String get searchTitle => 'ポッドキャストを検索';

  @override
  String get searchHint => 'ポッドキャストを検索...';

  @override
  String get searchInitialTitle => 'ポッドキャストを検索';

  @override
  String get searchInitialSubtitle => 'キーワードを入力してポッドキャストを探す';

  @override
  String get searchEmpty => 'ポッドキャストが見つかりません';

  @override
  String get searchEmptySubtitle => '別の検索ワードをお試しください';

  @override
  String get searchErrorUnavailable => '接続できません。インターネット接続を確認してください。';

  @override
  String get searchErrorTimeout => '検索がタイムアウトしました。もう一度お試しください。';

  @override
  String get searchErrorRateLimit => 'リクエストが多すぎます。しばらくお待ちください。';

  @override
  String get searchErrorInvalid => '有効な検索ワードを入力してください。';

  @override
  String get searchErrorGeneric => 'エラーが発生しました。もう一度お試しください。';

  @override
  String get searchErrorBanner => '検索に失敗しました。以前の結果を表示しています。';

  @override
  String get searchRefreshingLabel => '新しい結果を読み込み中';

  @override
  String get searchRegionLabel => '検索リージョン';

  @override
  String searchRegionCurrent(String country) {
    return '$countryで検索中';
  }

  @override
  String get searchRegionPickerTitle => 'リージョンを選択';

  @override
  String get searchRegionPickerSubtitle => 'ポッドキャストを検索するiTunesストア';

  @override
  String get queueTitle => 'キュー';

  @override
  String get queueUpNext => '次に再生';

  @override
  String get queueRemove => 'キューから削除';

  @override
  String get queueDownloadedLabel => 'ダウンロード済み';

  @override
  String get queueMenuDownload => 'ダウンロード';

  @override
  String get queueMenuPauseDownload => 'ダウンロードを一時停止';

  @override
  String get queueMenuResumeDownload => 'ダウンロードを再開';

  @override
  String get queueMenuCancelDownload => 'ダウンロードをキャンセル';

  @override
  String get queueMenuRetryDownload => 'ダウンロードを再試行';

  @override
  String get queueMenuDeleteDownload => 'ダウンロードを削除';

  @override
  String get queueSwipeDownload => 'ダウンロード';

  @override
  String get queueSwipePause => '一時停止';

  @override
  String get queueSwipeResume => '再開';

  @override
  String get queueSwipeCancel => 'キャンセル';

  @override
  String get queueSwipeRetry => '再試行';

  @override
  String get queueSwipeDelete => '削除';

  @override
  String get queueEmpty => 'キューは空です';

  @override
  String get queueEmptySubtitle => 'ライブラリやポッドキャストページからエピソードを追加';

  @override
  String get queueLoadError => 'キューの読み込みに失敗しました';

  @override
  String get queueClearTooltip => 'キューをクリア';

  @override
  String get queueClearConfirm => '確認？';

  @override
  String get playNextFromHere => 'これ以降を次に再生';

  @override
  String get addToQueueFromHere => 'これ以降をキューに追加';

  @override
  String queuePlayingNextCount(int count) {
    return '$count件を次に再生します';
  }

  @override
  String queueAddedToQueueCount(int count) {
    return '$count件をキューに追加しました';
  }

  @override
  String get queueAddedToQueue => 'キューに追加しました';

  @override
  String get queuePlayingNext => '次に再生します';

  @override
  String get queueAddToQueueTooltip => 'キューに追加（長押しで次に再生）';

  @override
  String get playerCloseLabel => 'プレーヤーを閉じる';

  @override
  String get playerNowPlaying => '再生中';

  @override
  String get playerNoAudio => '再生中の音声はありません';

  @override
  String get playerArtworkLabel => 'エピソードのアートワーク';

  @override
  String get playerSeekUndoGoBack => '戻る';

  @override
  String get playerSeekUndoDismiss => '閉じる';

  @override
  String playerRewindLabel(int seconds) {
    return '$seconds秒巻き戻し';
  }

  @override
  String playerForwardLabel(int seconds) {
    return '$seconds秒早送り';
  }

  @override
  String get playerLoadFailed => '再生できませんでした';

  @override
  String get playerLoadFailedRetry => '再生できませんでした。再生ボタンでもう一度お試しください。';

  @override
  String get playerLoadFailedOffline => 'オフラインです';

  @override
  String get playerLoadFailedOfflineRetry =>
      'オフラインです。インターネットに接続してから、再生ボタンを押してください。';

  @override
  String get playerLoadingLabel => '読み込み中';

  @override
  String get playerPauseLabel => '一時停止';

  @override
  String get playerPlayLabel => '再生';

  @override
  String playerAudioButtonLabel(String speed) {
    return 'オーディオ設定、再生速度 $speed';
  }

  @override
  String get playerAudioOutputLabel => '出力先';

  @override
  String get playerAudioOutputUnavailable => '出力先の設定を開けませんでした';

  @override
  String get audioSheetTitle => 'オーディオ';

  @override
  String get podcastSettingsDisplaySection => '表示';

  @override
  String get audioSheetSpeedSection => '再生速度';

  @override
  String get audioSheetPodcastOverride => 'この番組専用の設定';

  @override
  String get audioSheetScopePodcast => 'この番組だけに適用';

  @override
  String get audioSheetScopeGlobal => 'すべての番組に適用';

  @override
  String get audioSheetEffectsSection => 'エフェクト';

  @override
  String get audioSheetSkipSilence => '無音を短縮';

  @override
  String get audioSheetSkipSilenceCaption => '話の合間の無音を飛ばします';

  @override
  String get audioSheetVoiceBoost => 'ボイスブースト';

  @override
  String get audioSheetVoiceBoostCaption => '小さな声を聞き取りやすくします';

  @override
  String get playbackSpeedNormal => '標準';

  @override
  String get playerScrubSpeedHalf => '半速スクラブ';

  @override
  String get playerScrubSpeedQuarter => '1/4速スクラブ';

  @override
  String get playerScrubSpeedFine => '微調整スクラブ';

  @override
  String playerNowPlayingLabel(String title, String podcast) {
    return '再生中: $title - $podcast';
  }

  @override
  String get podcastDetailFeedUrlMissing => 'フィードURLがありません';

  @override
  String get podcastDetailFeedUrlMissingSubtitle => 'このポッドキャストにはフィードURLがありません';

  @override
  String get podcastDetailLoadError => 'エピソードの読み込みに失敗しました';

  @override
  String get podcastDetailRefreshFailed =>
      'エピソードを更新できませんでした。保存済みのエピソードを表示しています。';

  @override
  String get podcastDetailUngrouped => '未分類';

  @override
  String get podcastDetailSubscribed => '購読中';

  @override
  String get podcastDetailSubscribe => '購読する';

  @override
  String get podcastDetailUnsubscribe => '購読解除';

  @override
  String get podcastDetailShareShort => '共有';

  @override
  String get podcastDetailSearchTooltip => 'エピソードを検索';

  @override
  String get podcastDetailSearchHint => 'エピソードを検索';

  @override
  String get podcastDetailMoreTooltip => 'その他';

  @override
  String get podcastDetailNoResults => '結果が見つかりません';

  @override
  String get podcastDetailNoMatchingEpisodes => '一致するエピソードがありません';

  @override
  String get podcastDetailTryDifferentFilter => '別のフィルターをお試しください';

  @override
  String get podcastDetailNoEpisodes => 'エピソードが見つかりません';

  @override
  String get podcastDetailPlaylistEmpty => 'このプレイリストにはエピソードがありません';

  @override
  String podcastDetailEpisodeCount(int count) {
    return '$countエピソード';
  }

  @override
  String podcastDetailGroupCount(int count) {
    return '$countシリーズ';
  }

  @override
  String get podcastDetailOldestFirst => '古い順';

  @override
  String get podcastDetailNewestFirst => '新しい順';

  @override
  String episodePillDurationMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String get episodeFilterAll => 'すべて';

  @override
  String get episodeFilterUnplayed => '未再生';

  @override
  String get episodeFilterInProgress => '再生途中';

  @override
  String get episodeFilterPlayed => '再生済み';

  @override
  String get episodeFilterDownloaded => 'ダウンロード済み';

  @override
  String get episodeReplaceQueueTitle => 'キューを置き換えますか？';

  @override
  String get episodeReplaceQueueContent =>
      '再生を開始すると、現在のキューがこのリストのエピソードに置き換わります。';

  @override
  String get episodeClearQueueTitle => 'キューをクリアしますか？';

  @override
  String get episodeClearQueueContent => '再生を開始すると、現在のキューがクリアされます。';

  @override
  String get episodeReplace => '置き換え';

  @override
  String get downloadCancelled => 'ダウンロードをキャンセルしました';

  @override
  String get downloadRetrying => 'ダウンロードを再試行中';

  @override
  String get downloadStarted => 'ダウンロードを開始しました';

  @override
  String get downloadDeleteTitle => 'ダウンロードを削除しますか？';

  @override
  String get downloadDeleteContent => 'ダウンロードしたファイルが削除されます。';

  @override
  String get downloadDeleted => 'ダウンロードを削除しました';

  @override
  String get downloadKeep => 'ダウンロードを保持';

  @override
  String get downloadKept => 'ダウンロードを保持しました。自動では削除されません';

  @override
  String get downloadOriginAuto => '自動ダウンロード';

  @override
  String get downloadManageTitle => 'ダウンロード管理';

  @override
  String get downloadScreenTitle => 'ダウンロード';

  @override
  String get downloadLoadError => 'ダウンロードの読み込みに失敗しました';

  @override
  String get downloadBulkDeleteTooltip => 'ダウンロードを削除';

  @override
  String get downloadBulkDeleteCompleted => '完了済みを削除';

  @override
  String get downloadBulkDeleteQueued => '待機中・一時停止中を削除';

  @override
  String get downloadBulkDeleteFailed => '失敗・キャンセル済みを削除';

  @override
  String get downloadBulkDeleteAll => 'すべて削除';

  @override
  String downloadBulkDeleteConfirm(int count) {
    return '$count件のダウンロードを削除します。この操作は取り消せません。';
  }

  @override
  String downloadBulkDeleted(int count) {
    return '$count件のダウンロードを削除しました';
  }

  @override
  String get downloadStatusDownloading => 'ダウンロード中';

  @override
  String get downloadStatusPending => '待機中';

  @override
  String get downloadStatusPaused => '一時停止';

  @override
  String get downloadStatusCompleted => '完了';

  @override
  String get downloadStatusFailed => '失敗';

  @override
  String get downloadStatusCancelled => 'キャンセル';

  @override
  String get downloadEmptyTitle => 'ダウンロードはありません';

  @override
  String downloadSectionCount(String status, int count) {
    return '$status（$count）';
  }

  @override
  String get downloadAllEpisodes => '全エピソードをダウンロード';

  @override
  String get downloadAllConfirmTitle => 'エピソードをダウンロードしますか？';

  @override
  String downloadAllConfirmContent(int count) {
    return '$count件のエピソードをダウンロードします。';
  }

  @override
  String downloadAllLimitNote(int limit) {
    return '最初の$limit件に制限されます。';
  }

  @override
  String downloadAllQueued(int count) {
    return '$count件のダウンロードをキューに追加';
  }

  @override
  String get downloadCancelAll => 'ダウンロードをキャンセル';

  @override
  String downloadCancelAllDone(int count) {
    return '$count件のダウンロードをキャンセルしました';
  }

  @override
  String get downloadResumeAll => 'ダウンロードを再開';

  @override
  String downloadResumeAllDone(int count) {
    return '$count件のダウンロードを再開しました';
  }

  @override
  String get downloadsBatchLimitTitle => '一括ダウンロード上限';

  @override
  String get downloadsBatchLimitSubtitle => '一度にダウンロードするエピソードの最大数';

  @override
  String get opmlImportTitle => 'ポッドキャストをインポート';

  @override
  String get opmlFileUnreadable => 'このファイルを読み込めませんでした';

  @override
  String get opmlImportReadingFile => 'ファイルを読み込んでいます...';

  @override
  String get opmlPickerFileNotListed => 'ファイルが見つかりませんでしたか?';

  @override
  String get opmlPickerShowAllFiles => 'すべてのファイルを表示';

  @override
  String get opmlNoFeedsFound => 'ファイルにポッドキャストのフィードが見つかりませんでした';

  @override
  String get opmlAlreadySubscribed => '購読済み';

  @override
  String opmlImportSelected(int count) {
    return '選択をインポート ($count)';
  }

  @override
  String get smartPlaylistDailyNews => '平日版';

  @override
  String get smartPlaylistPrograms => '特集';

  @override
  String get smartPlaylistExtras => '番外編';

  @override
  String get smartPlaylistOthers => 'その他';

  @override
  String get smartPlaylistSectionTitle => 'スマートプレイリスト';

  @override
  String get episodesLabel => 'エピソード';

  @override
  String get podcastDetailSeriesTab => 'シリーズ';

  @override
  String get smartPlaylistsLabel => 'スマートプレイリスト';

  @override
  String get episodeDetails => 'エピソード詳細';

  @override
  String get shareEpisode => 'エピソードを共有';

  @override
  String get markAsPlayed => '再生済みにする';

  @override
  String get podcastOpenWebsite => 'ウェブサイトを開く';

  @override
  String get podcastOpenWebsiteFailed => 'ウェブサイトを開けませんでした';

  @override
  String get podcastMarkAllPlayed => 'すべて再生済みにする';

  @override
  String get podcastMarkAllUnplayed => 'すべて未再生にする';

  @override
  String podcastMarkAllPlayedConfirm(int count) {
    return 'この番組の$count件のエピソードをすべて再生済みにしますか？';
  }

  @override
  String podcastMarkAllUnplayedConfirm(int count) {
    return 'この番組の$count件のエピソードをすべて未再生にしますか？';
  }

  @override
  String seriesMarkAllPlayedConfirm(int count) {
    return 'このシリーズの$count件のエピソードをすべて再生済みにしますか？';
  }

  @override
  String seriesMarkAllUnplayedConfirm(int count) {
    return 'このシリーズの$count件のエピソードをすべて未再生にしますか？';
  }

  @override
  String get podcastMarkAllFailed => '一部のエピソードを更新できませんでした';

  @override
  String get podcastMarkAllPlayedDone => 'すべて再生済みにしました';

  @override
  String get podcastMarkAllUnplayedDone => 'すべて未再生にしました';

  @override
  String get markAsUnplayed => '未再生にする';

  @override
  String get episodeMoreActions => 'その他のアクション';

  @override
  String get addToQueue => 'キューに追加';

  @override
  String get dateToday => '今日';

  @override
  String get dateYesterday => '昨日';

  @override
  String groupEpisodeCount(int count) {
    return '$countエピソード';
  }

  @override
  String groupDurationHoursMinutes(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String groupDurationMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String get seriesStatusUnplayed => '未再生';

  @override
  String seriesStatusPartlyPlayed(int played, int total) {
    return '$played/$total 再生済み';
  }

  @override
  String get seriesStatusPlayed => '再生済み';

  @override
  String get seriesViewArtwork => 'シリーズのアートワークを表示';

  @override
  String seriesResumeEpisode(int number) {
    return '#$number を続きから再生';
  }

  @override
  String seriesPlayEpisode(int number) {
    return '#$number から再生';
  }

  @override
  String get playerTabNowPlaying => '再生中';

  @override
  String get playerTabTranscript => '書き起こし';

  @override
  String get playerEpisodeDetails => 'エピソードの詳細';

  @override
  String get playerGoToPodcast => '番組を見る';

  @override
  String get playerMoreTooltip => 'その他';

  @override
  String get playerTranscriptLoading => '書き起こしを読み込み中...';

  @override
  String get playerTranscriptEmpty => '書き起こしがありません';

  @override
  String get playerChaptersTitle => 'チャプター';

  @override
  String playerCurrentChapterLabel(int number, String title) {
    return 'チャプター$number: $title。チャプター一覧を表示';
  }

  @override
  String playerChapterItemLabel(int number, String title, String time) {
    return 'チャプター$number: $title、$timeから';
  }

  @override
  String get playerTranscriptJumpToCurrent => '現在位置へ';

  @override
  String get episodeTranscriptAvailable => '書き起こしあり';

  @override
  String get episodeNewLabel => '新着エピソード';

  @override
  String get episodePillCompleted => '再生済み';

  @override
  String episodePillRemaining(String time) {
    return '残り $time';
  }

  @override
  String get podcastAutoDownloadTitle => '新しいエピソードを自動ダウンロード';

  @override
  String get podcastAutoDownloadSubtitle => 'バックグラウンド更新時に新しいエピソードを自動でダウンロード';

  @override
  String get stationSectionTitle => 'ステーション';

  @override
  String get stationNew => '新規ステーション';

  @override
  String get stationAdd => 'ステーションを追加';

  @override
  String get stationListLoadError => 'ステーションを読み込めませんでした。';

  @override
  String get stationShowAll => 'すべて表示';

  @override
  String get stationName => 'ステーション名';

  @override
  String get stationNameHint => '例: ニュース、テック、お笑い';

  @override
  String get stationPodcasts => 'ポッドキャスト';

  @override
  String get stationFilters => 'フィルタ';

  @override
  String get stationPlaybackOrder => '再生順';

  @override
  String get stationNewest => '新しい順';

  @override
  String get stationOldest => '古い順';

  @override
  String get stationFilterAll => '全エピソード';

  @override
  String get stationFilterUnplayed => '未再生';

  @override
  String get stationFilterInProgress => '再生中';

  @override
  String get stationFilterDownloaded => 'ダウンロード済みのみ';

  @override
  String get stationFilterFavorited => 'お気に入りのみ';

  @override
  String get stationFilterDuration => '再生時間';

  @override
  String stationFilterShorterThan(int minutes) {
    return '$minutes分未満';
  }

  @override
  String stationFilterLongerThan(int minutes) {
    return '$minutes分以上';
  }

  @override
  String stationFilterPublishedWithin(int days) {
    return '過去$days日以内';
  }

  @override
  String stationLimitReached(int max) {
    return 'ステーション上限に達しました($max)';
  }

  @override
  String get stationDeleteConfirm => 'このステーションを削除しますか？';

  @override
  String stationEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countエピソード',
      zero: 'エピソードなし',
    );
    return '$_temp0';
  }

  @override
  String stationPodcastCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countポッドキャスト',
    );
    return '$_temp0';
  }

  @override
  String get stationEmpty => 'すべて聴き終わりました!';

  @override
  String get stationPlayAll => 'すべて再生';

  @override
  String get stationNoStationsYet => 'ステーションがありません。+ をタップして作成してください。';

  @override
  String get stationNoSubscriptionsYet => 'まだ購読がありません。';

  @override
  String get stationEmptySubtitle => '新しいエピソードが自動的に表示されます。';

  @override
  String get stationEditTitle => 'ステーションを編集';

  @override
  String get stationLoadError => 'ステーションを読み込めませんでした。';

  @override
  String stationDefaultName(int number) {
    return 'ステーション $number';
  }

  @override
  String get stationDelete => 'ステーションを削除';

  @override
  String get stationDeleteTitle => 'ステーションを削除';

  @override
  String get stationDeleteBody => 'このステーションを削除しますか？この操作は元に戻せません。';

  @override
  String get stationFilterHideCompletedLabel => '再生済みを非表示';

  @override
  String get stationFilterDownloadedLabel => 'ダウンロード済みのみ';

  @override
  String get stationFilterFavoritedLabel => 'お気に入りのみ';

  @override
  String get stationDurationFilter => '再生時間フィルタ';

  @override
  String get stationShorterThan => 'より短い';

  @override
  String get stationLongerThan => 'より長い';

  @override
  String get stationDurationMinutesSuffix => '分';

  @override
  String get stationEpisodeOrder => 'エピソードの順序';

  @override
  String get stationNewestFirst => '新しい順';

  @override
  String get stationOldestFirst => '古い順';

  @override
  String get stationEditTooltip => 'ステーションを編集';

  @override
  String get stationNotFoundTitle => 'ステーションが見つかりません';

  @override
  String get stationNotFoundMessage => 'ステーションのデータが利用できません';

  @override
  String get stationEpisodes => 'エピソード';

  @override
  String get stationLatestOnly => '最新のみ';

  @override
  String stationLatestN(int count) {
    return '最新$count話';
  }

  @override
  String get stationAllEpisodes => 'すべて';

  @override
  String get stationEpisodeLimitLatestSegment => '最新◯話';

  @override
  String get stationEpisodeLimitStationSubtitle => 'このステーションの既定';

  @override
  String stationEpisodeLimitUnit(int count) {
    return '話';
  }

  @override
  String get stationEpisodeLimitSet => '設定';

  @override
  String get stationGroupByPodcast => '番組ごとにまとめる';

  @override
  String get stationPodcastOrder => '番組の並び順';

  @override
  String get stationPodcastSortSubscribeOld => '購読が古い順';

  @override
  String get stationPodcastSortSubscribeNew => '購読が新しい順';

  @override
  String get stationPodcastSortNameAz => '名前順（A-Z）';

  @override
  String get stationPodcastSortNameZa => '名前順（Z-A）';

  @override
  String get stationPodcastSortManual => '手動';

  @override
  String get stationReorder => '並べ替え';

  @override
  String get stationReorderDone => '完了';

  @override
  String get stationSelectPodcasts => 'ポッドキャストを選択...';

  @override
  String stationSelectPodcastsCount(int selected, int total) {
    return '$selected / $total';
  }

  @override
  String get stationPickerTitle => 'ポッドキャストを選択';

  @override
  String get stationPickerSearch => 'ポッドキャストを検索...';

  @override
  String stationPickerSubscribed(int count) {
    return '$count件購読中';
  }

  @override
  String stationPickerResults(int count) {
    return '$count件の結果';
  }

  @override
  String get stationPickerSortNameAz => '名前順（A-Z）';

  @override
  String get stationPickerSortNameZa => '名前順（Z-A）';

  @override
  String get stationPickerSortRecentlySubscribed => '最近購読した順';

  @override
  String get stationPickerSortRecentlyUpdated => '最近更新された順';

  @override
  String stationDefault(String label) {
    return 'デフォルト（$label）';
  }

  @override
  String get stationDefaultAll => 'デフォルト（すべて）';

  @override
  String get commonGoBack => '戻る';

  @override
  String get deepLinkPodcastNotFound => 'ポッドキャストが見つかりません';

  @override
  String get deepLinkEpisodeNotFound => 'エピソードが見つかりません';

  @override
  String get deepLinkNetworkError => '読み込めませんでした。接続を確認してください';

  @override
  String get deepLinkLoading => 'リンクを開いています...';

  @override
  String get sharePodcast => 'ポッドキャストを共有';

  @override
  String get undo => '元に戻す';

  @override
  String get confirm => '確認';

  @override
  String get cancel => 'キャンセル';

  @override
  String get navSearch => '検索';

  @override
  String get navLibrary => 'ライブラリ';

  @override
  String get navQueue => 'キュー';

  @override
  String get navSettings => '設定';

  @override
  String get playNext => '次に再生';

  @override
  String get downloadEpisode => 'エピソードをダウンロード';

  @override
  String get goToEpisode => 'エピソードへ移動';

  @override
  String get removeDownload => 'ダウンロードを削除';

  @override
  String get statsTimesCompleted => '再生完了';

  @override
  String get statsTimesStarted => '再生開始';

  @override
  String get statsTotalListened => '合計再生時間';

  @override
  String get statsRealtime => '実時間';

  @override
  String get statsFirstPlayed => '初回再生';

  @override
  String get statsLastPlayed => '最終再生';

  @override
  String get statsNever => '未再生';

  @override
  String get commonCopiedToClipboard => 'クリップボードにコピーしました';

  @override
  String get settingsPrivacyTitle => 'プライバシー';

  @override
  String get settingsPrivacySubtitle => 'audiflow が収集するデータを管理します';

  @override
  String get settingsAnalyticsTitle => '利用状況の共有';

  @override
  String get settingsAnalyticsSubtitle =>
      '匿名の利用イベントが audiflow の改善に役立ちます。広告や個人情報は収集しません。';

  @override
  String get settingsDeveloperTitle => '開発';

  @override
  String get settingsDeveloperSubtitle => 'プリセットとデバッグ情報';

  @override
  String get developerContributeLabel => 'プリセットに貢献';

  @override
  String get developerContributeRepo => '質問や貢献の方法';

  @override
  String get developerShowInfoTitle => '開発者情報を表示';

  @override
  String get developerShowInfoSubtitle => 'エピソード詳細にRSSフィードURLとプリセットリンクを表示';

  @override
  String get developerTestNotificationsTitle => 'テスト通知を送る';

  @override
  String get developerTestNotificationsSubtitle => '各ポッドキャストの最新エピソード、最大3通';

  @override
  String get developerDesignGalleryTitle => 'デザインコンポーネント';

  @override
  String get developerDesignGallerySubtitle => 'リデザインの部品をプレビュー';

  @override
  String get developerDesignGalleryToggleBrightness => 'ライトとダークを切り替え';

  @override
  String get developerHapticsCatalogTitle => 'ハプティクスカタログ';

  @override
  String get developerHapticsCatalogSubtitle => 'トークンを1つずつ鳴らす';

  @override
  String get developerHapticsPlaysInReduced => '控えめでも鳴る';

  @override
  String get developerHapticsSilentOnAndroid => 'Android では鳴らない';

  @override
  String get appearanceHaptics => '触覚フィードバック';

  @override
  String get settingsHapticsLevelOn => 'オン';

  @override
  String get settingsHapticsLevelReduced => '控えめ';

  @override
  String get settingsHapticsLevelOff => 'オフ';

  @override
  String get settingsHapticsUnsupported => 'この端末は触覚フィードバックに対応していません';

  @override
  String developerTestNotificationsSent(int count) {
    return 'テスト通知を$count通送りました';
  }

  @override
  String get developerTestNotificationsNone => '通知できるエピソードがありません';

  @override
  String get developerTestNotificationsFailed => 'テスト通知の送信に失敗しました';

  @override
  String get developerTestNotificationsPermissionDenied => '通知が許可されていません';

  @override
  String get developerPatternsHeader => 'プリセット';

  @override
  String get developerSectionLabel => '開発者向け情報';

  @override
  String get developerRssFeedUrl => 'RSSフィードURL';

  @override
  String get developerCopyLabel => 'コピー';

  @override
  String get developerPatternLabel => 'プリセット';

  @override
  String get developerPatternNotDefined => '未定義 — 追加しませんか？';

  @override
  String get sleepTimerTitle => 'スリープタイマー';

  @override
  String get sleepTimerOff => 'オフ';

  @override
  String get sleepTimerEndOfEpisode => 'エピソードの終わり';

  @override
  String get sleepTimerEndOfChapter => 'チャプターの終わり';

  @override
  String get sleepTimerSetMinutes => '分数を設定';

  @override
  String get sleepTimerSetEpisodes => 'エピソード数を設定';

  @override
  String sleepTimerMinutesLabel(int count) {
    return '$count分';
  }

  @override
  String sleepTimerEpisodesLabel(int count) {
    return '$countエピソード';
  }

  @override
  String get sleepTimerChipEpisodeEnd => 'スリープ · エピソード末';

  @override
  String get sleepTimerChipChapterEnd => 'スリープ · チャプター末';

  @override
  String sleepTimerChipEpisodesLeft(int count) {
    return 'スリープ · 残り$count本';
  }

  @override
  String get sleepTimerChipDurationPrefix => 'スリープ · ';

  @override
  String get sleepTimerShortEpisodeEnd => 'エピソード末';

  @override
  String get sleepTimerShortChapterEnd => 'チャプター末';

  @override
  String sleepTimerShortEpisodesLeft(int count) {
    return '残り$count本';
  }

  @override
  String get sleepTimerFiredSnackbar => 'スリープタイマーが終了しました';

  @override
  String get sleepTimerCancelledSnackbar => 'スリープタイマーを解除しました';

  @override
  String get sleepTimerNumericMinutesTitle => '分';

  @override
  String get sleepTimerNumericEpisodesTitle => 'エピソード';

  @override
  String get sleepTimerStart => '開始';

  @override
  String get sleepTimerIconLabel => 'スリープタイマー';

  @override
  String get sleepTimerStopOnHeader => '終わりで停止';

  @override
  String get sleepTimerStopAfterHeader => '経過後に停止';

  @override
  String get sleepTimerEdit => '編集';

  @override
  String sleepTimerStatusDuration(String remaining, String time) {
    return 'あと$remainingで停止（$time）';
  }

  @override
  String get sleepTimerStatusEndOfEpisode => 'エピソードの終わりで停止';

  @override
  String get sleepTimerStatusEndOfChapter => 'チャプターの終わりで停止';

  @override
  String sleepTimerStatusEpisodesLeft(int count) {
    return '残り$countエピソード';
  }

  @override
  String sleepTimerSemanticsLabel(String status) {
    return 'スリープタイマー、$status';
  }

  @override
  String sleepTimerSemanticsStatusAndTimeLeft(String status, String timeLeft) {
    return '$status、$timeLeft';
  }

  @override
  String get sleepTimerSemanticsEndOfEpisode => 'エピソードの終わりで停止';

  @override
  String get sleepTimerSemanticsEndOfChapter => 'チャプターの終わりで停止';

  @override
  String sleepTimerSemanticsEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countエピソード後に停止',
      one: 'このエピソードの終わりで停止',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerSemanticsTimeLeft(String time) {
    return '残り$time';
  }

  @override
  String sleepTimerSemanticsTimeLeftPlusEpisodes(String time, int count) {
    return '残り$time、さらに$countエピソード';
  }

  @override
  String sleepTimerSpokenHours(int count) {
    return '$count時間';
  }

  @override
  String sleepTimerSpokenSeconds(int count) {
    return '$count秒';
  }

  @override
  String sleepTimerSpokenHoursMinutes(String hours, String minutes) {
    return '$hours$minutes';
  }

  @override
  String get onboardingCarouselSkip => 'スキップ';

  @override
  String get onboardingCarouselNext => '次へ';

  @override
  String get onboardingCarouselGetStarted => 'はじめる';

  @override
  String get onboardingPageSearchTitle => '検索で見つけよう';

  @override
  String get onboardingPageSearchBody =>
      'audiflow にランキングはありません。番組名・ホスト・トピックで検索して、購読しましょう。';

  @override
  String get onboardingPageStationsTitle => 'ステーションを作る';

  @override
  String get onboardingPageStationsBody =>
      '複数のポッドキャストのエピソードをまとめて再生。たとえば「通勤用ニュース＋テック」のステーション。';

  @override
  String get onboardingPageSmartPlaylistsTitle => 'スマートプレイリスト';

  @override
  String get onboardingPageSmartPlaylistsBody =>
      'テーマでまとめたエピソード（インタビュー、深掘り、週次まとめなど）。コミュニティが整備しています。';

  @override
  String get onboardingPageSyncTitle => '番組と再生位置を、どの端末でも';

  @override
  String get onboardingSyncSubscriptions => '登録中の番組';

  @override
  String get onboardingSyncProgress => '再生位置と再生済み';

  @override
  String get onboardingSyncStations => 'ステーション';

  @override
  String get onboardingSyncNotSynced => 'キューとダウンロードは端末ごとに別々です';

  @override
  String get onboardingSyncPrivacy => '端末で暗号化。アカウント登録は不要';

  @override
  String get onboardingSyncStartTitle => 'はじめて使う';

  @override
  String get onboardingSyncStartSubtitle => 'この端末から同期を始める';

  @override
  String get onboardingSyncJoinTitle => 'ほかの端末で使っている';

  @override
  String get onboardingSyncJoinSubtitle => 'QR コードか復元コードで参加';

  @override
  String get onboardingSyncLater => 'あとで設定する';

  @override
  String get onboardingSyncOnMessage => 'この端末では同期がオンです。設定からいつでも変更できます。';

  @override
  String get syncIntroStartTitle => 'この端末で同期を始める';

  @override
  String get syncIntroStartSubtitle => '1 台目の端末だけで選んでください';

  @override
  String get syncIntroJoinTitle => 'ほかの端末の同期に参加する';

  @override
  String get syncIntroJoinSubtitle => '2 台目から。QR コードか復元コードで参加';

  @override
  String get syncIntroStarted => '同期がオンになりました。ほかの端末は、設定の「端末間の同期」から追加できます。';

  @override
  String get syncIntroClose => '閉じる';

  @override
  String get gettingStartedTitle => 'はじめに';

  @override
  String get gettingStartedMigrateTitle => '他のアプリから移行';

  @override
  String get gettingStartedMigrateSubtitle =>
      'Apple Podcasts、Pocket Casts などから購読を持ち込みましょう。';

  @override
  String get gettingStartedSearchTitle => 'ポッドキャストを探す';

  @override
  String get gettingStartedSearchSubtitle =>
      '番組名・ホスト・トピックで検索。audiflow にランキング機能はありません。';

  @override
  String get gettingStartedStationsTitle => 'ステーション';

  @override
  String get gettingStartedStationsSubtitle =>
      '複数のポッドキャストのエピソードを 1 つのプレイリストにまとめます。';

  @override
  String get gettingStartedDeviceSyncTitle => '端末間の同期';

  @override
  String get gettingStartedDeviceSyncSubtitle =>
      '登録中の番組、再生位置、ステーションをすべての端末で揃えます。';

  @override
  String get gettingStartedSmartPlaylistsTitle => 'スマートプレイリスト';

  @override
  String get gettingStartedSmartPlaylistsSubtitle => 'コミュニティが整備するテーマ別のまとめ。';

  @override
  String get gettingStartedReplayCarousel => 'イントロをもう一度見る';

  @override
  String get migrationGuideTitle => '他のアプリから移行';

  @override
  String get migrationImportCtaTitle => 'OPML ファイルはお手元にありますか？';

  @override
  String get migrationImportCtaButton => '今すぐインポート';

  @override
  String get migrationImportLocationHint =>
      'OPML ファイルは、設定 > ストレージとデータ > 購読をインポート からいつでも取り込めます。';

  @override
  String get migrationGuideIntro =>
      '多くのポッドキャストアプリは購読リストを OPML ファイルとして書き出せます。元のアプリからファイルを取り出して、audiflow に共有してください。';

  @override
  String get migrationStepsLabel => '手順';

  @override
  String get migrationOpenLinkLabel => 'リンクを開く';

  @override
  String get migrationApplePodcastsTitle => 'Apple Podcasts から';

  @override
  String get migrationApplePodcastsBody =>
      'Apple Podcasts には書き出し機能がありませんが、コミュニティ製のショートカットで OPML を生成できます。';

  @override
  String get migrationApplePodcastsIosLabel => 'iPhone / iPad で';

  @override
  String get migrationApplePodcastsIosStep1 =>
      '下記のショートカットのリンクを iPhone または iPad で開きます。';

  @override
  String get migrationApplePodcastsIosStep2 =>
      '「ショートカットを取得」をタップしてショートカット App に追加します。';

  @override
  String get migrationApplePodcastsIosStep3 =>
      'ショートカットを実行すると、購読リストが .opml ファイルとして保存されます。';

  @override
  String get migrationApplePodcastsIosStep4 =>
      '保存されたファイルを開き、共有 → audiflow を選択します。';

  @override
  String get migrationApplePodcastsMacLabel => 'Mac で';

  @override
  String get migrationApplePodcastsMacBody =>
      '同じショートカットは macOS でも動作します。上級者向けには、Apple Podcasts の SQLite ライブラリから直接フィードを抽出する方法もあります。';

  @override
  String get migrationApplePodcastsOpenShortcut => 'コミュニティショートカットを開く';

  @override
  String get migrationPocketCastsTitle => 'Pocket Casts から';

  @override
  String get migrationPocketCastsWebLabel => 'Web で';

  @override
  String get migrationPocketCastsWebStep1 =>
      'ブラウザで pocketcasts.com を開いてログインします。';

  @override
  String get migrationPocketCastsWebStep2 => '設定 → インポート＆エクスポート に移動します。';

  @override
  String get migrationPocketCastsWebStep3 =>
      '「OPML をエクスポート」を選択してファイルをダウンロードします。';

  @override
  String get migrationPocketCastsWebStep4 => 'ファイルをスマホで開き、audiflow に共有します。';

  @override
  String get migrationPocketCastsAppLabel => 'モバイルアプリで';

  @override
  String get migrationPocketCastsAppBody =>
      'Pocket Casts アプリ (iOS / Android)：プロフィール → 設定 → インポート＆エクスポート → OPML をエクスポート。';

  @override
  String get migrationPocketCastsOpenWeb => 'Pocket Casts を Web で開く';

  @override
  String get migrationOvercastTitle => 'Overcast から';

  @override
  String get migrationOvercastBody =>
      'Overcast は iOS のみ。Web のアカウントページから書き出します。';

  @override
  String get migrationOvercastStep1 => 'overcast.fm を開いてログインします。';

  @override
  String get migrationOvercastStep2 => 'アカウントページを最下部までスクロールします。';

  @override
  String get migrationOvercastStep3 => '「Export OPML」をタップしてダウンロードします。';

  @override
  String get migrationOvercastStep4 => 'ファイル App から audiflow に共有します。';

  @override
  String get migrationOvercastOpen => 'Overcast を Web で開く';

  @override
  String get migrationCastboxTitle => 'Castbox から';

  @override
  String get migrationCastboxBody =>
      'Castbox アプリ：プロフィール → 設定 → バックアップ＆復元 → エクスポート。出力したファイルを audiflow に共有してください。';

  @override
  String get migrationSpotifyTitle => 'Spotify から';

  @override
  String get migrationSpotifyBody =>
      'Spotify は OPML エクスポートに対応していません。audiflow の検索タブで番組名を 1 つずつ検索して再登録してください。';

  @override
  String get migrationOtherTitle => 'その他のアプリから';

  @override
  String get migrationOtherBody =>
      'アプリの設定で「OPML エクスポート」または「バックアップ」を探し、出力したファイルを audiflow に共有してください。';

  @override
  String get settingsGettingStartedTitle => 'はじめに';

  @override
  String get settingsGettingStartedSubtitle => '他のアプリから移行、基本の使い方';

  @override
  String get forceUpdateDefaultTitle => 'アップデートが必要です';

  @override
  String get forceUpdateDefaultBody => 'Audiflow を続けて使うには新しいバージョンが必要です。';

  @override
  String get forceUpdateDefaultSoftBody => 'Audiflow の新しいバージョンが利用できます。';

  @override
  String get forceUpdateSecurityCriticalTitle => 'セキュリティアップデート';

  @override
  String get forceUpdateSecurityCriticalBody =>
      '重要なセキュリティ修正を含むアップデートを適用してください。';

  @override
  String get forceUpdateSecurityCriticalSoftBody => '重要なセキュリティアップデートが利用できます。';

  @override
  String get forceUpdateBreakingChangeTitle => 'アップデートが必要です';

  @override
  String get forceUpdateBreakingChangeBody => '互換性のため Audiflow をアップデートしてください。';

  @override
  String get forceUpdateBreakingChangeSoftBody => '互換性のためのアップデートが利用できます。';

  @override
  String get forceUpdateOsDriftTitle => 'アップデートが必要です';

  @override
  String get forceUpdateOsDriftBody => 'プラットフォーム要件に合わせてアップデートしてください。';

  @override
  String get forceUpdateOsDriftSoftBody => 'プラットフォーム改善を含む新しいバージョンが利用できます。';

  @override
  String get forceUpdateMaintenanceTitle => 'メンテナンス中';

  @override
  String get forceUpdateMaintenanceBody => 'Audiflow は一時的に利用できません。後ほどお試しください。';

  @override
  String get forceUpdateActionUpdateNow => '今すぐアップデート';

  @override
  String get forceUpdateActionLater => 'あとで';

  @override
  String get forceUpdateActionRetry => '再試行';

  @override
  String get forceUpdateActionQuit => '終了';

  @override
  String get consentTitle => 'audiflow へようこそ';

  @override
  String get consentIntro => 'ご利用前に、audiflow がどのようにデータを扱うかをご確認ください。';

  @override
  String get consentSummaryUsage => 'アプリ改善のため、匿名の利用状況および再生情報を収集します。';

  @override
  String get consentSummaryCrash => '不具合修正のため、クラッシュおよびエラー情報を送信します。';

  @override
  String get consentSummaryNoPii => '氏名、メールアドレス、電話番号は収集しません。';

  @override
  String get consentSummaryOptOut => '分析データの送信は設定からいつでも停止できます。';

  @override
  String get consentReadFullLink => 'プライバシーポリシー全文を読む';

  @override
  String get consentAgreeCheckbox => 'プライバシーポリシーを読み、同意します';

  @override
  String get consentContinueButton => '同意して続ける';

  @override
  String get settingsPrivacyPolicyLinkTitle => 'プライバシーポリシー';

  @override
  String get settingsPrivacyPolicyLinkSubtitle => '全文を読む';

  @override
  String get parentalControlTitle => 'ペアレンタル コントロール';

  @override
  String get parentalControlEnable => '制限モード';

  @override
  String get parentalControlEnableSubtitle => '検索を隠し、購読変更をロックします';

  @override
  String get parentalControlPinSetupTitle => 'PINを設定';

  @override
  String get parentalControlPinSetupSubtitle => '4〜8桁のPINを入力';

  @override
  String get parentalControlSetupCompleteNotice => 'PINを保存し、制限モードを有効にしました';

  @override
  String get parentalControlPinConfirm => 'PIN確認';

  @override
  String get parentalControlPinChange => 'PINを変更';

  @override
  String get parentalControlPinNew => '新しいPIN';

  @override
  String get parentalControlPinEntryReasonSubscribe => 'このポッドキャストを購読';

  @override
  String get parentalControlPinEntryReasonUnsubscribe => 'このポッドキャストの購読を解除';

  @override
  String get parentalControlPinEntryReasonOpmlImport => 'OPMLをインポート';

  @override
  String get parentalControlPinEntryReasonDeepLink => 'このリンクを開く';

  @override
  String get parentalControlPinEntryReasonParentalSettings =>
      'ペアレンタル コントロールを変更';

  @override
  String get parentalControlPinEntryReasonDeveloperSettings => 'デベロッパー設定を開く';

  @override
  String get parentalControlPinEntryReasonResetData => 'アプリのデータをリセット';

  @override
  String get parentalControlPinEntryHint => '4〜8桁';

  @override
  String get parentalControlPinEntryPrompt => 'ペアレンタル コントロールのPINを入力してください。';

  @override
  String parentalControlPinIncorrect(int remaining) {
    return 'PINが正しくありません。残り$remaining回。';
  }

  @override
  String parentalControlLockoutCountdown(int seconds) {
    return '試行回数が上限に達しました。$seconds秒後に再試行できます。';
  }

  @override
  String get parentalControlPinSheetError => 'PINを確認できませんでした。もう一度お試しください。';

  @override
  String get parentalControlForgotPinBanner =>
      'PINを忘れた場合、アプリ内での復旧手段はありません。PINを解除するにはアプリをアンインストールして再インストールしてください。購読、ダウンロード、再生履歴も併せて削除されます。先に「ストレージとデータ」から購読をOPMLファイルとして書き出しておけば、再インストール後にOPMLを取り込んで購読を復元できます。';

  @override
  String get parentalControlHideExplicitToggle => '不適切なエピソードを非表示';

  @override
  String get parentalControlUnlockTimeoutLabel => '自動再ロックまでの時間';

  @override
  String get parentalControlSavePin => '保存';

  @override
  String get parentalControlUnlock => 'ロック解除';

  @override
  String get parentalControlCancel => 'キャンセル';

  @override
  String get parentalControlSettingsUnavailable => '設定を利用できません。アプリを再起動してください。';

  @override
  String get parentalControlRestrictedRedirect => '制限モードが有効です。設定からゲートを開いてください。';

  @override
  String get parentalControlUnlockTimeout1Min => '1分';

  @override
  String get parentalControlUnlockTimeout5Min => '5分';

  @override
  String get parentalControlUnlockTimeout15Min => '15分';

  @override
  String get parentalControlSettingsSaveError => '設定を保存できませんでした。もう一度お試しください。';

  @override
  String get podcastSettingsSaveFailed => '設定を保存できませんでした。';

  @override
  String get parentalControlToggleFailed => '設定を変更できませんでした。もう一度お試しください。';

  @override
  String get parentalControlAccessDenied => '制限モードが有効です。設定からロックを解除してください。';

  @override
  String get episodeDetailPlay => '再生';

  @override
  String episodeDetailPlayWithDuration(String duration) {
    return '再生 · $duration';
  }

  @override
  String get episodeDetailResume => '続きから再生';

  @override
  String get episodeDetailPause => '一時停止';

  @override
  String get episodeDetailPlayAgain => 'もう一度再生';

  @override
  String get episodeDetailAbout => 'エピソードについて';

  @override
  String get episodeDetailShowMore => 'さらに表示';

  @override
  String get episodeDetailShowLess => '閉じる';

  @override
  String get episodeDetailPlaybackRecord => '再生の記録';

  @override
  String episodeDetailTimes(int count) {
    return '$count回';
  }

  @override
  String get episodeDetailOpenPodcast => '番組を開く';

  @override
  String get episodeDetailAddToEnd => 'キューの最後に追加';

  @override
  String get carUpNextTab => '次に再生';

  @override
  String get carInProgressTab => '再生途中';

  @override
  String get carStationsTab => 'ステーション';

  @override
  String get carLibraryTab => 'ライブラリ';

  @override
  String get carDownloadsTab => 'ダウンロード';

  @override
  String get carUpNextEmpty => '次に再生するエピソードはありません';

  @override
  String get carStationsEmpty => 'ステーションがありません';

  @override
  String get carLibraryEmpty => '購読がありません';

  @override
  String get carDownloadsEmpty => 'ダウンロード済みのエピソードはありません';

  @override
  String get carPodcastEmpty => 'エピソードがありません';

  @override
  String get carLoadFailed => 'リストを読み込めませんでした';

  @override
  String get feedLinkAddByUrl => 'RSSフィードのURLで追加';

  @override
  String get feedLinkDialogHint => 'フィードURLまたは番組のリンク';

  @override
  String get feedLinkDialogInvalid =>
      'https://example.com/feed.xml のようなリンクを入力してください';

  @override
  String get feedLinkOpen => '開く';

  @override
  String get feedLinkPanelTitle => 'このリンクから番組を開く';

  @override
  String feedLinkErrorUnsupported(String platform) {
    return '$platform のリンクにはRSSフィードが含まれていません。番組のRSSフィードのURLを貼り付けてください。';
  }

  @override
  String get feedLinkErrorNotFound => 'この番組のRSSフィードが見つかりませんでした。';

  @override
  String get feedLinkErrorNotFeed => 'このリンクはポッドキャストのRSSフィードではありません。';

  @override
  String get feedLinkErrorServer => 'サーバーからフィードを取得できませんでした。時間をおいてお試しください。';

  @override
  String get settingsDeviceSyncTitle => '端末間の同期';

  @override
  String get settingsDeviceSyncSubtitle => '番組と再生位置をほかの端末と揃える';

  @override
  String get syncIntro =>
      '登録中の番組、再生位置、ステーションをすべての端末で揃えます。キューとダウンロードは端末ごとに別々です。データは端末で暗号化されるため、同期サーバーからは読めません。';

  @override
  String get syncTurnOn => '同期をオンにする';

  @override
  String get syncTurnOnSubtitle => 'この端末のライブラリから始める';

  @override
  String get syncJoin => 'ほかの端末の同期に参加';

  @override
  String get syncJoinSubtitle => 'QR コードか復元コードで参加';

  @override
  String get syncStatusHeader => '状態';

  @override
  String get syncStatusOff => 'オフ';

  @override
  String get syncStatusIdle => 'オン';

  @override
  String get syncStatusConnecting => '接続中…';

  @override
  String get syncStatusConnected => '最新の状態';

  @override
  String get syncStatusRetrying => '同期サーバーに接続できません。再試行しています…';

  @override
  String get syncStatusFailed => '停止中';

  @override
  String get syncFailedRemoved =>
      'この端末はほかの端末から同期を外されました。もう一度同期するには、同期をオフにしてから、ほかの端末に表示される新しいコードで参加してください。';

  @override
  String get syncFailedTooOld => '同期を続けるには Audiflow をアップデートしてください。';

  @override
  String get syncFailedSetup => '設定が完了していません。同期をオフにしてから、もう一度オンにしてください。';

  @override
  String get syncFailedUnreadable =>
      'ほかの端末からの変更を読み込めませんでした。すべての端末で Audiflow をアップデートしてください。';

  @override
  String get syncFailedTooManyDevices =>
      'この同期に参加できる端末数の上限に達しています。ほかの端末から 1 台外してから、この端末の同期をオフにして、もう一度参加してください。';

  @override
  String get syncFailedDeviceTaken =>
      'この端末は以前の登録のまま同期の端末一覧に残っています。ほかの端末でこの端末を外してから、この端末の同期をオフにして、新しいコードでもう一度参加してください。';

  @override
  String get syncFailedOther => '同期が停止しました。次にアプリを開いたときに再試行します。';

  @override
  String get syncAddDevice => '端末を追加';

  @override
  String get syncAddDeviceSubtitle => 'QR コードと復元コードを表示';

  @override
  String get syncDevicesHeader => '端末';

  @override
  String get syncDevicesEmpty => 'この端末が接続すると一覧が表示されます。';

  @override
  String get syncThisDevice => 'この端末';

  @override
  String get syncTurnOff => 'この端末の同期をオフにする';

  @override
  String get syncTurnOffTitle => '同期をオフにしますか？';

  @override
  String get syncTurnOffContent => 'この端末は同期を停止し、ライブラリはそのまま残ります。ほかの端末の同期は続きます。';

  @override
  String get syncTurnOffAction => 'オフにする';

  @override
  String get syncActionFailed => '同期の設定を変更できませんでした。もう一度お試しください。';

  @override
  String get syncQrInstructions =>
      '追加する端末で「設定 > 端末間の同期 > ほかの端末の同期に参加」を開き、このコードを読み取ってください。';

  @override
  String get syncRecoveryCodeHeader => '復元コード';

  @override
  String get syncRecoveryCodeShow => '復元コードを表示';

  @override
  String get syncRecoveryCodeWarning =>
      'このコードや QR コードを知っている人は、同期中のデータを読めます。書き留めて人に見せないでください。すべての端末をなくしたときにライブラリを取り戻せます。';

  @override
  String get syncJoinTitle => '同期に参加';

  @override
  String get syncScanInstructions => 'ほかの端末の「端末を追加」に表示された QR コードを読み取ってください。';

  @override
  String get syncScanInvalid => 'Audiflow の同期用コードではありません。';

  @override
  String get syncCameraUnavailable =>
      'カメラを使えません。設定アプリでカメラへのアクセスを許可するか、復元コードを入力してください。';

  @override
  String get syncEnterCode => '復元コードを入力';

  @override
  String get syncEnterCodeHint => 'XXXX-XXXX-…';

  @override
  String get syncEnterCodeInvalid => 'コードが正しくありません。1 文字ずつ確認して、もう一度入力してください。';

  @override
  String get syncJoinConfirmTitle => '同期に参加しますか？';

  @override
  String get syncJoinConfirmContent =>
      'この端末のライブラリが、ほかの端末のライブラリと統合されます。内容が違うところは新しい変更が優先されるため、ほかの端末で登録を解除した番組は、この端末でも解除されます。';

  @override
  String get syncJoinAction => '参加する';

  @override
  String get syncTurnOnConfirmTitle => '同期をオンにしますか？';

  @override
  String get syncTurnOnConfirmContent =>
      'この端末のライブラリで新しく同期を始めます。ほかの端末ですでに同期している場合は、そちらに参加してください。';

  @override
  String get syncTurnOnSplitTitle => '新しい同期を始めますか？';

  @override
  String get syncTurnOnSplitContent =>
      'あなたの端末はすでに同期しています。ここで新しく始めると、この端末はそれらと別の同期になり、購読・再生位置・設定が共有されなくなります。\n\nいっしょに同期するには「参加する」を選び、ほかの端末の「端末を追加」に表示される QR コードを読み取ってください。';

  @override
  String get syncTurnOnSplitAction => '新しく始める';

  @override
  String get syncTurnOnJoinInstead => '参加する';

  @override
  String get syncDevicesFooter =>
      'この端末をタップすると名前を変えられます。ほかの端末をタップすると、その端末を同期から外せます。なくした端末や譲った端末に使います。';

  @override
  String get syncDevicesFooterAlone => 'この端末をタップすると名前を変えられます。';

  @override
  String get syncRenameTitle => 'この端末の名前';

  @override
  String get syncRenameLabel => '名前';

  @override
  String get syncRenameAction => '保存';

  @override
  String get syncRenameFailed => '名前を変更できませんでした。もう一度お試しください。';

  @override
  String syncRemoveTitle(String name) {
    return '「$name」を外しますか？';
  }

  @override
  String get syncRemoveContent =>
      'この端末は同期できなくなります。QR コードと復元コードが新しくなり、再び参加するには新しいコードが必要です。復元コードを控えている場合は「端末を追加」から新しいものを控え直してください。ほかの端末の同期は続きます。';

  @override
  String get syncRemoveAction => '外す';

  @override
  String get syncRemoveNeedsConnection =>
      '端末を外すには接続が必要です。同期が接続されてからもう一度お試しください。';

  @override
  String syncRemoved(String name) {
    return '「$name」を外しました。復元コードが新しくなりました。';
  }

  @override
  String get syncRemoveFailed => '端末を外せませんでした。もう一度お試しください。';
}
