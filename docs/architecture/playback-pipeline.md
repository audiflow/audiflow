---
type: architecture
title: Playback pipeline
kusara:
  id: arch:playback-pipeline
  modules:
  - packages/audiflow_app/lib/features/player/
  - packages/audiflow_domain/lib/src/features/player/
  - packages/audiflow_app/lib/features/car/
  - packages/audiflow_app/lib/features/carplay/
---
# Playback Pipeline

## Definitions

- **AudioPlayer**: `just_audio` player instance, singleton for app lifetime
- **AudioService**: `audio_service` framework for background playback and system media controls
- **AudioSession**: `audio_session` for audio focus and interruption handling
- **NowPlayingInfo**: Freezed model holding current episode metadata for UI display

## Pipeline components

### Layer 1: Audio engine (just_audio)

`audioPlayerProvider` (keepAlive) provides a singleton `AudioPlayer` instance with `handleInterruptions: false` (delegated to audio_service).

Responsibilities:
- Load audio source from URL or local file path
- Play, pause, seek, stop
- Emit streams: position, duration, buffered position, speed, processing state

### Layer 2: Background service (audio_service)

Wraps the AudioPlayer to provide:
- Background playback continuation when app is backgrounded
- Lock screen / notification media controls (play, pause, skip, seek)
- Remote command center integration (iOS Control Center, Android notification)
- Audio focus management and phone call interruption handling

#### Now-playing metadata and artwork

`NowPlayingMediaItemSync` (audiflow_app) turns `NowPlayingInfo` into the
`MediaItem` that audio_service publishes to the platform. The metadata goes
out immediately with no artwork; `NowPlayingArtworkPreparer` then fetches the
artwork (UI image cache first, network on a miss), downscales it to a
512 px PNG under `<app cache>/now_playing_artwork/`, and the item is re-published
with that file as its `artUri`: a `file:` URI on iOS, and on Android a
`content:` URI served by `CarArtworkProvider` (`ContentUriArtworkPreparer`),
because Android Auto, Android Automotive's media center and System UI read the
session artwork by URI from outside the app and cannot open a file in its
private cache. Later updates (duration, etc.) copy that URI along.
That directory keeps the 32 most recently written files; older ones are
deleted after each write and prepared again on demand.

Why a local file: audio_service passes a `file:` or `content:` URI to the
platform on every update, but downloads a remote URL asynchronously and drops the follow-up
update whenever another media item lands first. The iOS plugin also decodes
the file at native size, and very large `MPMediaItemArtwork` images fail to
render on the lock screen (#453). The Android plugin still applies its own
`artDownscale*` setting on top (#451); it is set to the same 512 px so the
prepared file decodes whole, because the plugin's power-of-two sample size
would otherwise halve it to 256 px (#455). When preparation fails the remote
URL is published as a fallback, which is the pre-#453 behavior.

### Layer 3: State management (Riverpod)

| Provider | Type | Purpose |
|----------|------|---------|
| `audioEffectsSupportedProvider` | keepAlive sync | True on Android only; gates the effects UI and every effect engine call |
| `voiceBoostEffectProvider` | keepAlive sync | The `AndroidLoudnessEnhancer` (target gain `voiceBoostTargetGainDb`) attached to the player, null where effects are unsupported |
| `audioPlayerProvider` | keepAlive sync | Singleton AudioPlayer, constructed with an `AudioPipeline` holding the voice boost effect on Android |
| `audioPlayerControllerProvider` | keepAlive Notifier | Play/pause/seek/stop commands, `setSpeed(speed, scope:)` and `setEffect(effect, enabled:, scope:)` (persist to a scope), `applySpeed` and `applyAudioSettings` (player only), fade-out-and-pause |
| `playbackProgressStreamProvider` | keepAlive Stream | Combined position + duration + buffered |
| `playbackSpeedProvider` | keepAlive Stream | Current speed from player |
| `playbackSpeedSettingsControllerProvider` | keepAlive Notifier | Persisted global speed and the shared recent speeds |
| `playbackEffectsSettingsControllerProvider` | keepAlive Notifier | Persisted global silence skipping and voice boost |
| `podcastAudioOverrideControllerProvider(podcastId)` | keepAlive AsyncNotifier | A podcast's audio settings override, null when it has none |
| `effectiveAudioSettingsProvider(podcastId)` | keepAlive | Override -> global resolution with the scope it came from; null while the override loads |
| `nowPlayingAudioSettingsProvider` | keepAlive | `effectiveAudioSettingsProvider` for the now-playing podcast |
| `effectiveAudioSettingsApplierProvider` | keepAlive | Applies `nowPlayingAudioSettingsProvider` to the player on change; listened from `main.dart` |
| `nowPlayingControllerProvider` | keepAlive Notifier | Episode metadata for mini player and player screen |
| `playbackHistoryServiceProvider` | keepAlive | Records completed episodes |
| `sleepTimerControllerProvider` | keepAlive Notifier | Sleep timer state, countdown, and episode/chapter tracking |
| `carArtworkResolverProvider` | keepAlive Future | Android Auto artwork resolver shared by browse rows and the session queue |
| `carBrowsedProvider` | keepAlive Notifier | Whether a head unit has browsed since the process started; gates session queue artwork |
| `sessionQueueChannelProvider` | keepAlive | Sets the media session's queue title over `audiflow/session_queue` |

### Layer 4: Presentation (audiflow_app + audiflow_ui)

- `MiniPlayer` (audiflow_app): Compact player in bottom navigation area
- `AnimatedMiniPlayer` (audiflow_app): Slide animation wrapper for mini player
- `PlayerScreen` (audiflow_app): Full-screen player with artwork, controls, progress
- `MiniPlayerArtwork` (audiflow_ui): Episode artwork with placeholder fallback
- `MiniPlayerProgressBar` (audiflow_ui): Thin progress indicator bar
- Sleep timer widgets (audiflow_app): `SleepTimerSheet`, `SleepTimerChip`, `SleepTimerIconButton`, `SleepTimerStatusLabel`, `SleepTimerNumericPanel`

## Playback flow

1. User taps play on an episode
2. `AudioPlayerController.play(url, metadata:)` is called
3. Controller resolves the episode that history is recorded under: the
   `NowPlayingInfo.episode` the caller passed when its audio URL matches,
   otherwise the stored episode with that URL. Two episode rows can share one
   audio URL (the same show subscribed twice), so callers holding the row pass
   it, and views holding the row read progress and toggle played state by
   episode id (`episodeProgressByIdProvider`, `togglePlayedStatus`).
   Controller sets `NowPlayingInfo` with episode metadata and that episode,
   replacing the feed's `totalDuration` with the length an earlier play
   measured (`PlaybackHistory.measuredDuration`, saved with each progress
   save) so the player screen does not jump when the audio loads
4. Controller sets audio source (remote URL or local downloaded file path)
5. `AudioPlayer` begins loading -> `PlaybackState.loading`
6. Audio starts -> `PlaybackState.playing`
7. `playbackProgressStreamProvider` emits `PlaybackProgress(position, duration, buffered)`
8. UI rebuilds: mini player shows progress, player screen shows seek bar
9. Position is periodically saved to Isar for resume capability
10. On completion: history recorded, queue advanced (if queue has next item)

## Audio settings scope

Speed and the effects (silence skipping, voice boost) are stored globally
(`AppSettingsRepository`) and optionally per podcast (`PodcastAudioPreference`
in Isar). Each write names an `AudioSettingsScope`:

- `GlobalAudioSettingsScope`: the Playback settings screen, and the Audio sheet
  while its per-podcast switch is off.
- `PodcastAudioSettingsScope(podcastId)`: the Audio sheet while the switch is on.
  A write to a podcast with no override is dropped, so an override is only ever
  created by switching it on (which copies the global values).

`AudioPlayerController.setSpeed` and `setEffect` persist to the named scope
and apply the value only when that scope is the one
`nowPlayingAudioSettingsProvider` resolves to, so a global edit never
overrides a podcast override on the player. `effectiveAudioSettingsApplierProvider`
covers changes that do not go through them: the now-playing podcast changing,
or an override being switched off (the player returns to the global values).
`play()` resolves the episode's podcast through the same in-memory override
state (awaiting its load) before playback starts, so it never disagrees with
what the UI shows. All these paths go through `applySpeed` or
`applyAudioSettings`, which share one engine drain: it is idempotent (a value
equal to the applied or pending one is a no-op) and serialized (one engine
call at a time, whether speed, `setSkipSilenceEnabled`, or the loudness
effect; requests made meanwhile collapse into the latest). The applier only
reads providers and writes the engine, so applying a value cannot feed back
into the resolution it listens to.

Effects reach the engine only where `audioEffectsSupportedProvider` is true
(Android): just_audio 0.10.x implements silence skipping and audio effects
only there. The loudness effect can only be attached when the `AudioPlayer`
is constructed, so `audioPlayerProvider` always attaches it on Android and
voice boost toggles its `enabled` flag; while disabled the effect is
bypassed. Silence skipping and the effect state are player-level, so they
carry across episodes and are re-resolved on each `play()`.
The Audio sheet pins its podcast when it opens, so a queue advance mid-drag
cannot send the rest of the drag to another podcast's settings.

## Downloaded episode handling

When an episode has been downloaded:
- `DownloadService` provides the local file path
- `AudioPlayerController` checks download status before setting source
- If downloaded: uses local file path (faster start, works offline)
- If not downloaded: uses remote URL with streaming

## Streamed audio cache

just_audio comes from a fork (`dependency_overrides` in the root `pubspec.yaml`) because neither platform's player exposes a place to add a cache from outside the plugin. The fork adds `StreamAudioCache`; `StreamCacheService` (audiflow_domain) configures it during app bootstrap, before anything can load an episode, because a source only goes through the cache if it was on when the source loaded. No caller of `setUrl` changes: `file:` URIs bypass the cache, so downloads play as before.

`LockCachingAudioSource` was rejected because it fetches the whole file as soon as playback starts, which spends more data than it saves on episodes that are not finished. Measured over one scripted session of seeks and an episode switch (MB newly fetched / MB fetched again, iOS on a simulator, Android on an emulator):

| | Android | iOS |
|---|---|---|
| No cache | 14.1 / 20.1 | 72.2 / 59.5 |
| `LockCachingAudioSource` | 76.8 / 0 | 76.8 / 0 |
| Cache only | 14.3 / 6.2 | 71.7 / 0.1 |
| Cache, read-ahead window and final URL reuse (current) | 40.0 / 7.9 | 71.7 / 0.1 |

The Android remainder is not requests for stored ranges: every request starts past what is stored. See the note on closed connections below.

### Read-ahead window

Most seeks land a few minutes ahead, and a cached range only helps if it was fetched before the seek. `audioPlayerProvider` therefore asks the player to keep `AppConstants.readAheadDuration` (10 minutes) buffered ahead of the position. That bounds what an abandoned episode costs and reduces the need for a second download connection. A far seek uses the player's normal seek on its one connection, so a skipped gap fills only if the listener later plays or seeks into it. Skipping an episode's head or tail is a position decision for the Dart layer and needs nothing here.

- **Android:** ExoPlayer honors the window. It buffers in memory, so `AppConstants.readAheadMaxBytes` (16 MB) stops a high-bitrate episode short of 10 minutes.
- **iOS:** AVPlayer ignores `preferredForwardBufferDuration` as an upper limit and fetched 32 MB within 45 seconds of a measured load. Its total is no higher than without the cache, but an abandoned episode costs more than on Android. Bounding it would take throttling in the resource loader.

### Final URL reuse

Podcast enclosures often pass through several tracking redirects, which took 2.1 to 2.5 s of a 2.6 to 3.6 s request when measured from a desktop. Each load follows the chain once, in the identity check, and later range requests in that load go straight to the final URL. The cache key stays the original URL, because final URLs are often signed or vary by request. If the final URL cannot be reached, answers with an error status or a `text/*` body, or appears to serve a different file, it is forgotten and the request repeats through the original URL, which covers signed URLs that expire during a long session. The next successful response through the original URL sets the final URL again.

| | Android | iOS |
|---|---|---|
| Mechanism | Media3 `CacheDataSource` over `SimpleCache` | `AVAssetResourceLoader` delegate with a custom URL scheme |
| Storage | `<cache>/stream_audio_cache/` (SimpleCache layout) | `Library/Caches/stream_audio_cache/<sha256 of URL>/`: sparse `data` and `meta.plist` with the filled ranges |
| Eviction | Custom evictor, whole episodes | Same rule over `meta.plist`, every 4 MB written |
| One stream over the limit | Drops that stream's oldest spans | Stops storing it; playback continues from the network |
| Failed requests | ExoPlayer's load retry, except an unstable identity, which switches to direct streaming in place at the current offset because a retry after a failed first request of a seek resumes from the old position and can hang | Resumes from the last delivered byte, up to 4 retries with backoff |
| `http:` enclosures | Cached under the same cleartext rule as the player | Bypass the cache unless `NSAllowsArbitraryLoads` is set, because `NSURLSession` lacks the media exemption `AVPlayer` has |

Rules shared by both platforms:

- Only bytes the player requests are stored; the cache starts no downloads of its own. A range is recorded after its bytes are written, so a crash loses ranges but never claims missing bytes.
- Each entry remembers an identity from the server: a strong ETag, else Last-Modified, else the total length. A Last-Modified within 5 seconds of the response's `Date` is ignored, because some CDNs (Triton, seen behind podtrac and omny) send the response time there, so it changes on every request while the bytes do not. A check of the first two bytes runs when a source loads, before the player sees any cached byte, so a replaced file normally discards its entry cleanly. A replacement that keeps the URL, identity, length, and first two bytes goes undetected, and the old bytes stay in use. Offline, or when the check fails, a stored entry is used as is. A check that cannot reach the server is limited to 3 seconds when a stored entry exists.
- The cache never makes a stream play worse than it does without the cache. A server whose identity changes within one load (dynamic ad insertion per request), or that offers no identity at all, is streamed directly for the rest of the process, and nothing of it is stored. A cache that fails to initialize behaves the same way.
- A response with a `text/*` content type is never stored and does not affect the entry: it is treated as a temporary failure, because it is usually a captive portal's page.
- The OS can purge the cache directory at any time. Purged bytes count as not fetched.

`StreamCacheService.sweep` runs on launch and resume from `AppLifecycleObserver`, next to `sweepPlayed`. It removes entries by app-level rules that the native layer cannot judge (finished past the grace period, or with a completed download). It runs there, not when a download completes, because downloads also complete in the background isolate. Completed downloads are checked on every sweep. Finished episodes are checked at most once an hour, and a sweep that fails does not use up that hour.

Bytes that were sent by the server but not yet read when the player closes a connection are lost, so a seek can still re-fetch a little on Android, where the player keeps connections open and stops reading once its buffer is full.

## Queue integration

- `QueueService` manages the playback queue (Isar-backed)
- On episode completion, `AudioPlayerController` checks queue for next item
- If queue has next: auto-plays next episode
- If queue empty and "stop at end" setting: returns to idle
- Queue reordering triggers re-evaluation of next-up
- Play order for ad-hoc queues is resolved via `PlayOrderPreferenceRepository` cascade (group -> playlist -> podcast -> global)

## Audio focus and interruptions

Handled by `AudioInterruptionHandler` (pure-logic, callback-based for testability):

- **Transient/duckable interruptions** (e.g. notification chimes): Behavior is user-configurable via `DuckInterruptionBehavior` setting:
  - `duck`: Lower volume for the duration of the interruption
  - `pause`: Pause playback with a short rewind so the listener does not miss content, resume when interruption ends
- **Phone call**: Pause playback, resume when call ends
- **Bluetooth disconnect / headphone unplug**: Pause playback
- Resume-on-end only triggers when the handler itself paused playback, never when the user had already paused manually

## Pause / resume triggers

All the places that initiate a pause, resume, or new play, grouped by the
state the iOS audio session is in when the call arrives. Only the
interruption paths (rows 8–9) operate while iOS has deactivated the
session, which is why fixes for the interruption bug must be scoped to
`AudiflowAudioHandler`'s interruption wiring and must not be pushed into
`AudioPlayerController` (that would regress the common paths).

| # | Trigger | Entry point | Calls | Session state | Interruption-special |
|---|---|---|---|---|---|
| 1 | Mini-player button | `audiflow_app` `mini_player.dart` | `controller.pause` / `togglePlayPause` | active | No |
| 2 | Full-player button | `audiflow_app` `player_screen.dart` | `controller.pause` / `resume` / `play` | active | No |
| 3 | Episode tile toggle | `episode_list_tile.dart`, `smart_playlist_episode_list_tile.dart`, `episode_detail_screen.dart` | `controller.pause` / `resume` / `play` | active | No |
| 4 | Queue tap | `queue_controller.dart` | `controller.play` | active | No |
| 5 | Lock screen / Control Center | `audiflow_audio_handler.dart` `audio_service` overrides | `_controller.resume` / `pause` | active | No |
| 6 | Headphone unplug (`becomingNoisy`) | `audiflow_audio_handler.dart` | `pause()` | active | No |
| 7 | Sleep-timer fade | `sleep_timer_controller.dart` | `player.fadeOutAndPause` → `_player.pause` (bypasses controller history-save) | active | No |
| 7b | Sleep-timer end of chapter | `sleep_timer_controller.dart` | `player.pauseAt` → `pause` (history-save) → `seekAutomatically` → resume position saved at the boundary | active | No |
| 8 | Interruption begin (call / notification / Siri) | `audio_interruption_handler.dart` via wired `pause:` callback | `_controller.pause` | **deactivated by iOS** | **Yes — state-desync** |
| 9 | Interruption end | `audio_interruption_handler.dart` via wired `resume:` callback → `_reactivateAndResume` | `session.setActive(true)` + `play()` → `_controller.resume` | **reactivation + re-prime needed** | **Yes — silent-resume** |

(A former "Voice command" trigger row was removed: voice commands are not implemented — the feature was dropped from the codebase and `voice_command_executor.dart` / `voice_command_orchestrator.dart` no longer exist.)

### Known interruption-path pitfalls (iOS)

- With `handleInterruptions: false`, `just_audio`'s internal `playing`
  flag can stay `true` across an OS-initiated pause, so
  `playerStateStream` does not emit a transition when the handler calls
  `_player.pause()`. The UI's `PlaybackState` then stays `playing`
  (progress bar keeps advancing, play/pause button stays "pause").
- After `session.setActive(true)` + `play()`, AVPlayer's output
  pipeline may remain torn down from the interruption — `_player.play()`
  returns without producing audible sound. A position-neutral seek
  (`_player.seek(_player.position)`) before `play()` rebuilds the
  pipeline.

## Sleep timer

Managed by `SleepTimerController` (keepAlive Notifier, separate from `AudioPlayerController`):

- **Modes**: Off, duration (minutes countdown), end of episode, end of chapter, episode count
- Duration mode: 1-second tick timer counts down to a deadline; fires when expired
- Episode mode: Decrements remaining count on episode completion
- End-of-episode: Fires on the episode-completed lifecycle event; a manual episode switch cancels it
- End-of-chapter: `ChapterCrossingTracker` follows `currentChapterProvider` and fires when playback moves forward into the next chapter, pausing at once (`AudioPlayerController.pauseAt`, no fade) so the next chapter's opening is not heard. The crossing is seen one position update late, so `pauseAt` pauses first, then seeks back to the end of the target chapter (`ChapterChangedEvent.targetEnd`, the start of the chapter right after the baseline, so an update that passes several short chapters still stops at the first boundary) through `seekAutomatically` (tagged `automatic`, so it never reads as leaving a chapter), then saves that boundary as the resume position, replacing the slightly later position `pause` saved. `pause` stops the engine before writing history, so a slow write never prolongs audio, and `pauseAt` drops the seek and the save if a `play()` starts another episode meanwhile. The player emits `SeekStartedLifecycle` before every requested position change (seek, resume at a saved or explicit position, seek on a restored episode), so a seek that leaves the chapter yields `SeekedOutOfChapterEvent`, which cancels the timer (`SleepTimerCancelled`, shown as a snackbar) instead of firing. Seeks the player makes on its own are tagged `automatic` and never cancel: a resume at the saved position moves the baseline to the target (the freshly loaded source may report zero first), and the interruption rewind (`AudioPlayerController.seekAutomatically`) keeps the baseline until playback returns to it. A seek the player rejects emits `SeekFailedLifecycle` and the baseline returns to the chapter still playing; the cancellation stands. Natural episode completion fires an armed end-of-chapter timer through the end-of-episode path (`suppressNextAutoAdvance`), which covers a target in the last chapter. A manual episode switch cancels both end-of-episode and end-of-chapter timers; `play()` also reports a switch away from a restored episode whose audio was never loaded. Each report carries the id of the seek it closes, so a late report cannot end a newer seek's settle window. Chapter lists that load or change under the listener only move the baseline. Listened from `main.dart` so the tracking does not pause while no sleep-timer widget is on screen
- **Fire action**: chosen by `FireDecision.stop` (`SleepTimerStop`): `fadeOut` fades the volume then pauses (`AudioPlayerController.fadeOutAndPause`, duration timer); `pauseNow` pauses without a fade and returns to the boundary (`AudioPlayerController.pauseAt`, end-of-chapter crossing); `holdAtEndOfStream` keeps the finished episode from auto-advancing (`suppressNextAutoAdvance`, end-of-episode, last episode of an episode-count timer, end-of-chapter on the last chapter)
- Timer pauses when playback pauses, resumes when playback resumes
- Remembers last-used minutes and episode count across sessions (persisted via `SleepTimerPreferencesDatasource`)
- Decision logic is encapsulated in `SleepTimerService` (pure, stateless, testable)
- Emits `SleepTimerEvent` stream for UI notifications: `SleepTimerFired`, and `SleepTimerCancelled` when leaving the target cancels a timer (not when the listener turns it off)

## CarPlay (iOS)

FR 19. The Runner has two scenes: the phone window (`PhoneSceneDelegate`, a
`FlutterSceneDelegate`) and the CarPlay audio scene (`CarPlaySceneDelegate`).
Both use one `FlutterEngine` owned by `AppDelegate` and started by whichever
scene connects first (`startFlutterEngine`, which also registers plugins and
the app's channels). The storyboard's implicit engine was dropped because the
car can launch the app with no phone window, and Dart must still run. The
phone window builds a `FlutterViewController(engine:)` before calling `super`,
so `FlutterSceneDelegate` still forwards connection options to plugins, and
releases it on disconnect so a later window can attach to the same engine.
A failed engine start is not attached anywhere: `startFlutterEngine` returns
nil, and each scene tries again when it becomes active (the phone builds its
window then; CarPlay keeps the `CPInterfaceController` to set up its
templates).

Now Playing needs no bridge: `CPNowPlayingTemplate` reads
`MPNowPlayingInfoCenter` and sends `MPRemoteCommandCenter` commands, both of
which audio_service (Layer 2) already owns, so car and phone controls hit the
same `AudiflowAudioHandler`. Only the speed button (`cycleSpeed`, saved through
`setSpeed` to the now-playing scope) and the Up Next button are CarPlay
specific. The speed button is a `CPNowPlayingImageButton` drawn with the
current speed, because `CPNowPlayingPlaybackRateButton` shows "0x" whatever
rate is published. Dart sends that speed and the skip intervals as
`nowPlayingControls` on start, on change and whenever playback starts; native
also writes the intervals to `MPRemoteCommandCenter`'s `preferredIntervals`,
which audio_service otherwise leaves at its fixed 10 s, so the CarPlay, lock
screen and Control Center skip buttons show the user's settings.

The lists go over `audiflow/carplay`. Native owns the templates and asks for
rows (`listItems`); Dart (`CarPlayBridge`, `CarCatalog`) owns the data and
plays rows (`playItem`) through `AudioPlayerController`. Dart sends `ready`
with the ARB-localized labels at startup and on language change; native shows
a placeholder root until then. Native sends `connected` / `disconnected`, and
only while connected does Dart listen to the queue, in-progress, library,
station list, downloads and now-playing providers, coalescing changes into `invalidate`
messages (500 ms).

## Android Auto

FR 19. `AndroidManifest.xml` declares the car application
(`res/xml/automotive_app_desc.xml`); the browse tree is the audio_service
`MediaBrowserService` the app already runs. `AudiflowAudioHandler` forwards
`getChildren`, `subscribeToChildren` and `playFromMediaId` to
`CarMediaBrowser`, which builds `MediaItem`s from the same `CarCatalog` as
CarPlay. The tabs are In Progress, Library, Stations and Downloads. The
`upNext` id is no longer one of them but still answers, for a host holding it
from before. Media ids: the sections by `CarSection` name, `podcast/<id>`
(browsable), `queue/<queueItemId>`, `episode/<episodeId>` and
`podcastEpisode/<episodeId>` (playable; a podcast list row, which queues the
episodes after it), `station/<id>` (browsable) and
`stationEpisode/<stationId>/<episodeId>` (playable; a station list row, which
queues the station's episodes after it);
`AudioService.recentRootId` returns the latest in-progress episode for
playback resumption. Now Playing and its controls are the media session
audio_service already publishes (Layer 2).

The control set comes from `nowPlayingMediaControls`
(`car_media_controls.dart`). Android Auto draws a custom action from a
drawable and no text, so the speed and skip numbers are one vector drawable
per value (`res/drawable/ic_car_*`, generated by
`tool/generate_car_icons.py`, kept through resource shrinking by
`res/raw/keep.xml` because audio_service looks them up by name). A value
without a drawable falls back to the generic speedometer or the plain arrow.
`audioHandlerProvider` passes the speed and skip intervals to the handler
through `watchNowPlayingControlValues`, the same source as CarPlay's
`nowPlayingControls`, and the handler republishes the playback state, as
those changes produce no player event that would show them. The handler also
republishes on the player's `speedStream`, because just_audio emits the event
for a speed change before the speed it reports has changed. `main.dart` listens
to `audioHandlerProvider` rather than only reading it, so these subscriptions
stay active when the app runs without a screen. The speed button is the
`cycleSpeed` custom action, which `AudiflowAudioHandler.customAction` sends to
`CarPlayback.cycleSpeed`. It is Android only (the watcher runs only there, and
no values means no button), and sits after fast-forward. Below 13
audio_service leaves custom actions out of the notification. Below 13
audio_service also keeps rewind and fast-forward as native actions, so the
numbered icons reach only the notification, not Android Auto.

With values, `nowPlayingMediaControls` leaves out previous and next, because
the handler maps them to the same skips as rewind and fast-forward. Publishing
them would also keep their action flags set, which makes Android Auto draw both
buttons. Hardware next and previous keys still arrive through audio_service's
media button handling. Stop is left out as well: `AudioPlayerController.stop`
clears the loaded episode, so play and the skips left on the row would do
nothing. The compact indices are left to audio_service in this
case, as the number of native buttons differs by Android version. Without
values (iOS, and Android before the first settings read) the set is unchanged.

Row artwork is served as a `content:` URI, which gives the head unit a
downscaled image and does not depend on how it treats remote URLs.
`ContentProviderArtworkResolver`
prepares it with a second `FileNowPlayingArtworkPreparer` (320 px, 300
entries) under `<cache>/car_artwork/`, and `CarArtworkProvider` (Kotlin,
exported, read-only) serves files from that folder and from
`now_playing_artwork/` as `/<folder>/<MD5 name>`. A list
waits at most 2 s for its artwork; when some arrives later the list's
`subscribeToChildren` stream fires once so Android Auto reloads it (only if
new artwork actually arrived, so failing artwork cannot loop). At most four
images are prepared at once. Rows carry progress in the androidx completion
description extras. List data is watched (`watchCarListChanges`, coalesced by
`CarChangeBatcher`) from the first browse request on, since Android gives no
disconnect signal; requests for the recent root do not count, because
SystemUI's media resumption makes them on every phone. The audio handler holds
one listener on the browser provider for its whole life (`CarBrowserLink`):
a bare `read` per request would leave the provider unlistened afterwards, and
Riverpod would then pause the database watches behind those list changes, so
an open list would only update on the next browse request.

### Session queue

`SessionQueuePublisher` publishes the queue on the media session
(`AudiflowAudioHandler.startSessionQueue`, Android only: the iOS plugin ignores
`queue`, and CarPlay has its own list). Android Auto draws its queue button
from it. `buildSessionQueue` gives the playing episode first, then the up-next
items, up to `CarCatalog.itemLimit` rows. With nothing up next the list is
empty, so the button does not open a list of only the playing episode. Changes
are coalesced by `CarChangeBatcher` and compared with the last snapshot, so the
Binder call happens only when the list differs. `stop` calls `forgetPublished`,
because a stopped service loses the session's list and an unchanged list would
otherwise never be sent again.

audio_service uses a row's position in the list as its queue id, and
`onSkipToQueueItem` arrives as `skipToQueueItem(index)`. The handler therefore
resolves the index against the list it published, and republishing keeps
`queueIndex` in `_transformEvent` so the active row stays marked. Tapping an
up-next row goes through `CarPlayback.playQueueItem`; tapping the playing row
goes through `CarPlayback.continueEpisode`, which keeps the queue. A failure is
reported to Sentry, as a head unit has nowhere to show it.

Row artwork uses the shared `carArtworkResolverProvider`, so the rows reuse the
browse rows' cache and download limit; their requests wait behind browse
requests, which have a list on screen waiting. Android has no signal for a head unit
connecting, so `carBrowsedProvider` is set on the first browse request and
gates the downloads; the phone-only path never prepares artwork. Rows are
published without artwork at first and republished when it arrives; a generation
guard drops results for a list that has been replaced.

audio_service has no API for the queue title, which Android Auto shows as the
queue list's heading. The title is the Queue screen's, not CarPlay's "Up Next",
because this list starts with the playing episode. The button itself kept the host's own label ("キュー") on
Android Auto 17.9 with the title set, whether it was sent before or after the
queue. `SessionQueueChannel.kt` (channel `audiflow/session_queue`)
reaches `AudioService.instance`'s private `mediaSession` by reflection and calls
`setQueueTitle`; `proguard-rules.pro` keeps those member names for minified
builds. A failure costs the list its heading, and the title is sent
again with the next flush. `MainActivity` registers the channel, so it does not
exist while a car has started the app with no Activity. Remove the channel if
the plugin gains the API.

## When to update

Update when: audio playback flow changes, new player features added (e.g., chapters, skip silence), queue behavior modified, background service configuration changes, sleep timer modes or fire behavior changes, audio interruption handling logic changes, new pause/resume entry points added (keep the trigger matrix current).
