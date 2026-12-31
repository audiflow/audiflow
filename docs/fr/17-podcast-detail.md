---
type: fr
title: Podcast detail
kusara:
  id: fr:17-podcast-detail
  related:
  - fr:03-subscription-feeds
  - fr:04-audio-playback
  - fr:08-transcript-chapters
  - fr:11-play-order
  modules:
  - packages/audiflow_app/lib/features/podcast_detail/
  - >-
    packages/audiflow_domain/lib/src/features/feed/models/podcast_view_preference.dart
  - >-
    packages/audiflow_domain/lib/src/features/feed/repositories/podcast_view_preference_repository.dart
  - >-
    packages/audiflow_domain/lib/src/features/feed/datasources/local/podcast_view_preference_local_datasource.dart
  - >-
    packages/audiflow_domain/lib/src/features/feed/providers/podcast_view_preference_providers.dart
---
# FR 17: Podcast detail

> The single-podcast browsing surface — its episode list, episodes-vs-playlists view modes, an episode filter menu, and a sort order — together with the per-podcast view preferences that remember how each listener last looked at each podcast.

## Purpose

Every podcast a listener cares about needs one screen they can open to see what that show has published and decide what to play. The podcast detail screen is that surface. It is reached from search results, from the Library, from deep links, and from anywhere else the app names a podcast — and once open, its job is to make a potentially large episode catalogue fast to scan and quick to act on.

A podcast catalogue is not a uniform thing. Some shows publish a flat stream of episodes; others are best read grouped — by season, by series, by year. Some listeners want to see everything; others only want what they have not finished. A listener browsing a 600-episode back catalogue wants oldest-first; the same listener on a daily-news show wants newest-first. Because these preferences differ from podcast to podcast and the listener should not have to re-set them on every visit, the detail screen pairs each subscribed podcast with its own persisted view preferences. The screen remembers, per podcast, which view mode was last used, which filter was active, and which sort order applied — so reopening a podcast lands the listener exactly where they left it.

## User-visible Behavior

- **Normal case**: Opening a podcast shows a centered hero (artwork, title, author and category, plus a subscribe pill while not yet subscribed) followed by its episode list. On a tablet the hero is side by side instead: the artwork, at the same size, on the left and the title, meta line and subscribe pill left-aligned on the right. The hero fades and shrinks as the list scrolls up, and the podcast title then fades into the floating navigation. The navigation's search button replaces the navigation row with a search field that narrows the list by text; cancelling it restores the hero. Tapping an episode opens it; tapping play starts playback. The list is ordered by the podcast's remembered sort order.
- **Episode detail on tablets**: The episode detail hero follows the same rule: the artwork on the left, and on the right the podcast name, episode title, metadata line, and the action row (play pill, queue, download, progress line), so the actions sit beside the artwork instead of below it. On every device the play pill stops at 280 pt instead of stretching across the row, centers itself in the row when there is room, and otherwise moves toward the start just enough to stay clear of the queue and download buttons, which stay at the row's trailing edge.
- **View modes**: When a podcast has detectable smart-playlist groupings, a bar pinned under the navigation shows an "Episodes / Series" segmented control. On Series, the row below it holds a dropdown of the series types (one entry per playlist: season, series, year, and so on); switching shows that grouping's entries inline. The chosen mode and series type are remembered for that podcast. When no usable grouping exists, the segmented control is hidden and only the flat episode list is shown.
- **Sort**: The sort toggle (newest or oldest first) sits at the right end of the pinned bar's second row in both modes. On Episodes a count line sits above the list; on Series no count is shown, leaving the series-type dropdown its room. Changing the sort, the episode filter, or the playlist selection plays a light selection haptic. Changing the sort, the episode filter, or the playlist selection plays a light selection haptic.
- **Series rows**: Each series shows its artwork, name (two lines), "N episodes · total time" (the sum of the lengths its episode rows show, so a played episode counts by the length its play measured, FR 04), and a played status ("Unplayed", "2/4 played", or "Played", the last two in the accent color). A started series gets a thin progress line along its bottom edge in the accent color; once every episode is played the line is full and turns neutral. Rows run full width with hairlines starting at the text; date ranges are not shown. While an unfinished episode of the series is in the player, its row's line follows the live position, and holds its place through a buffer; replaying a finished episode does not move the line. A series with nothing saved yet reads as started ("0/4 played") from when its episode loads.
- **Series episodes**: Opening a series shows a side-by-side hero (artwork, at the podcast hero's size on tablets; series name, the podcast name linking back, "N episodes · total time") with a button (full width on phones; centered at the episode detail play pill's width on tablets) that resumes the started episode ("Resume #n") or starts the first unplayed one in series order ("Play #n"); it is hidden once every episode is played. The same floating navigation as the podcast screen holds back, search, and a `…` menu (batch downloads, play order). A right-aligned sort toggle sits above the list, and rows show the episode number above the title with the date beside the play pill.
- **Episode filter**: In the flat-episode view, the pinned bar's second row starts with a filter button: the same outlined pill as the series-type dropdown, naming the current filter. Tapping it opens a menu anchored under the pill with four choices — All, Unplayed, Played, Downloaded — the current one in the accent color. Unplayed lists episodes not finished yet: never started (including ones not yet stored locally) or partly played; Played lists episodes marked played, and an episode being replayed stays under Played only (FR 04); Downloaded lists episodes with a completed download. There is no separate In Progress choice: partly played episodes are under Unplayed, and the Library's Continue listening lists them on their own. A podcast whose saved filter was In Progress, from an earlier version, a synced device, or a backup, opens with Unplayed selected. Choosing a filter re-filters the list immediately, and the choice persists per podcast across app restarts. While Played or Downloaded is active the list updates live: finishing an episode, or a download completing or being removed, adds or drops the episode without reopening the screen.
- **Sort order**: The episode list can be sorted oldest-first or newest-first. The current order is remembered per podcast; toggling it reorders the list in place.
- **Persistence**: For a subscribed podcast, every view-mode, filter, and sort change is written immediately — there is no save step — and the screen reactively reflects the stored value. Reopening the podcast restores the last-used view mode, filter, and sort.
- **Non-subscribed podcasts**: A podcast the listener has not subscribed to (opened from search or a deep link) still supports all the same controls, but the choices are held only for the duration of that visit and start from defaults — there is nothing yet to persist them against.
- **View-mode self-correction**: If a podcast's stored preference says "show a playlist" but the grouping that playlist belonged to is no longer available, the screen falls back to the flat episode list and rewrites the stored preference to match, so the view does not silently flip back later.
- **More menu**: The navigation's `…` button opens a popover with tiles for subscribe or unsubscribe (so it stays reachable after the hero scrolls away), share, and podcast info, followed by play order. Like every popover menu, it opens on a tap, or on a press that slides to an item and releases to choose it (redesign 3.8); the episode filter pill and playlist selector work the same way.
- **Podcast settings sheet**: For a subscribed podcast, the navigation's settings button opens a full-height sheet (top radius 28) with a close button and the podcast name, grouped as Playback (play order, its current value shown under the title), Downloads (auto-download switch, an inline accent-tinted notice with "Resume" while auto-download is paused, and the keep-count picker), and Display (hide explicit episodes, hidden while parental control is locked). Play order and audio are no longer in the `…` menu; the podcast's own audio settings (speed and effects override) are edited from the player's Audio sheet while one of its episodes plays.
- **Open website**: When the feed names a website (the channel `<link>`, http or https only), the `…` menu has "Open website", which opens it in the external browser; a failure shows a snackbar. The address is stored on the podcast's local record so it is still offered when the feed has not changed since the last fetch.
- **Mark all played / unplayed**: For a podcast with a local record, the `…` menu has "Mark all played" and "Mark all unplayed" below its tiles. Each asks for confirmation stating how many episodes it affects, then marks every stored episode of the podcast ("Mark all played" skips episodes already played, also any being replayed, and leaves them as they are), refreshes progress on open screens (rows, series status, Continue Listening), and confirms in a snackbar that all were marked. Marking unplayed clears the played mark only; listening positions are kept. The series episodes screen's `…` menu offers the same two actions for that series' episodes, between its download actions and play order.
- **Episode description**: On the episode detail screen, the show notes sit in an "About this episode" card clamped to about six lines with a "Show more" button. While clamped, a tap anywhere on the card (text, fade, or button) expands it, and links in the clamped text do not open: the tap expands instead. Once expanded, the text behaves normally (links open, text can be selected) and only "Show less" collapses it. Notes short enough to fit show no button and are never a tap target. Screen readers hear the heading and then a single "Show more" button in place of the clamped text, and keyboard focus stops once on the card. Collapsing clears any text selection. Expanding plays no haptic, like the button.
- **Offline and refresh failures**: Opening a podcast always tries to refresh its feed. When that fails (no network, a server error, or a feed that cannot be read) and the podcast already has episodes stored on the device, the screen lists those stored episodes, including downloaded ones, with every control working, and a snackbar says the episodes could not be refreshed, with a retry action. The failure never replaces the list; pull-to-refresh behaves the same way.
- **Empty and error cases**: A podcast with no feed URL, or whose feed fails to load while nothing is stored for it, shows a dedicated empty or error state with a retry affordance rather than a blank list. When the feed host answers that the feed is not there (HTTP 4xx other than 408 timeout and 429 rate limit, meaning the publisher moved, removed, or locked the feed), the error state says the feed is unavailable instead of suggesting a connection problem. The retry button stays, so a feed the publisher restores loads again. A filter that matches nothing shows an empty list under the still-visible filter button.

## Capabilities

- Presents one podcast's episode list as the primary browsing surface, with a collapsing hero, a text search field in the navigation, and per-episode rows that open the episode or start playback.
- Offers two view modes — a flat episode list and a smart-playlist grouped view — surfacing the playlist toggle only when the podcast actually has a usable grouping, and hiding it otherwise.
- Provides an episode filter menu (All / Unplayed / Played / Downloaded) over the flat episode list so the listener can focus on unfinished, finished, or offline-ready episodes.
- Supports an oldest-first / newest-first sort order over the episode list.
- Persists view mode, episode filter, episode sort order, smart-playlist sort, and the selected playlist as per-podcast view preferences, keyed by subscription, written immediately on each change and restored on the next visit.
- Reactively reflects stored preferences: the screen watches the per-podcast preference and re-renders when it changes, with sensible defaults (flat episodes, All filter, newest-first) when no preference has been stored yet.
- Handles non-subscribed podcasts gracefully by keeping the same controls live but holding their state only for the session, since there is no subscription to anchor persistence to.
- Self-heals a stale view preference: when a stored "show this playlist" choice can no longer be honored, it falls back to the flat list and rewrites the stored value to stay consistent.
- Renders distinct empty and error states for missing-feed and feed-load-failure cases, and supports pull-to-refresh to re-sync the podcast's feed from the detail screen.
- Works offline-first: a failed feed refresh falls back to the episodes already stored for the podcast and reports the failure as a non-blocking notice; the error state is reserved for a podcast with nothing stored.

## Boundaries

- Does not subscribe to or unsubscribe from podcasts, parse RSS feeds, or define how a feed syncs — that is FR 03 (Podcast subscription and feeds). The detail screen hosts a subscribe affordance and can trigger an existing refresh, but the subscription and feed mechanics belong to FR 03.
- Does not play episodes or define playback-completion semantics. Starting, pausing, resuming, and the played / in-progress / unplayed status that the filter keys on all belong to FR 04 (Audio playback); this screen only reads that status to filter and only hands episodes off to be played.
- Does not display transcripts or chapters — that is FR 08 (Transcript and chapters). The detail screen routes into an episode; transcript and chapter rendering is owned there.
- Does not own the play-order cascade or the play-order bottom sheet. The group → playlist → podcast → global resolution and the sheet that edits a podcast's order are FR 11 (Play order); the detail screen only opens that sheet and consumes the resolved order.
- Does not own audio settings or their per-podcast override. The Audio sheet, the override switch, and override -> global resolution are FR 04 (Audio playback); the detail screen does not edit them.
- Does not download episodes or manage the download queue — that is FR 05 (Download and queue). The Downloaded filter only reads which episodes have a completed download.
- Does not author, host, or resolve smart-playlist configuration, and does not decide whether a low-value auto-detected grouping should be suppressed; it consumes the resolved groupings and the visibility decision made upstream.

## Traceability

- **Source docs**:
  - `docs/specs/episode-management.md` (migrated; deleted — per-podcast view preferences and episode-list sections)
- **Source files**:
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/screens/podcast_detail_screen.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/controllers/podcast_view_mode_controller.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/widgets/episode_filter_button.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/widgets/menu_selector_button.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/widgets/podcast_detail_sticky_bar.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/widgets/episode_sort_sheet.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/widgets/episode_description_card.dart`
  - `packages/audiflow_app/lib/features/podcast_detail/presentation/widgets/detail_hero_layout.dart`
  - `packages/audiflow_domain/lib/src/features/feed/models/podcast_view_preference.dart`
  - `packages/audiflow_domain/lib/src/features/feed/repositories/podcast_view_preference_repository.dart`
  - `packages/audiflow_domain/lib/src/features/feed/providers/podcast_view_preference_providers.dart`
- **Related FR**: `03-subscription-feeds.md`, `04-audio-playback.md`, `08-transcript-chapters.md`, `11-play-order.md`
