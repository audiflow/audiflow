---
type: fr
title: Settings and developer preferences
kusara:
  id: fr:14-settings
  related:
  - fr:10-voice-commands
  - fr:20-backup-restore
  modules:
  - packages/audiflow_app/lib/features/settings/
  - packages/audiflow_domain/lib/src/features/settings/
---

# FR 14: Settings and developer preferences

> A category-organized settings surface that hosts every user preference in the app, plus a dedicated developer section for inspecting the smart playlist ecosystem.

## Purpose

Audiflow has many tunable behaviors — playback speed, skip durations, download policy, feed sync cadence, analytics consent, play order — and each of these needs a stable, discoverable home. The settings feature exists to give users a single predictable place to find and change every preference, and to give the rest of the app a single persistence-backed source of truth for those preferences so that services no longer rely on hard-coded values.

It also serves a secondary audience: audiflow contributors and podcast creators. A developer section surfaces the smart playlist (preset) ecosystem — which presets exist, where they live in the GitHub repo, and how a given podcast's RSS feed maps to a preset — so that anyone wanting to understand or contribute to that ecosystem can do so from inside the app.

## User-visible Behavior

- Normal case: The user opens the Settings tab and sees a large title over three grouped sections of rows, each with an icon tile, title, one-line subtitle, and chevron: [Appearance, Playback, Downloads, Feed Sync], [Storage & Data, Privacy, Parental Control], and [Getting Started, Developer, About]. Tapping a card drills into a detail screen with the relevant controls. Each control applies its change immediately — there is no save button — and the new value persists across app restarts.
- Appearance, Playback, Downloads, and Feed Sync detail screens present toggles, dropdowns, sliders, and segmented buttons. Changing theme mode, language, or text size updates the app immediately, without a restart; a language change also switches date and number formatting. The System language option follows the device locale.
- Appearance also holds the haptic feedback level: On (default), Reduced, or Off. Reduced keeps only outcome, gesture-threshold, and drag pick-up haptics; Off silences the app's haptics. The OS-level haptics or touch-feedback setting still applies on top. On a device without haptic hardware (iPads, Android tablets without a vibration motor) the selector is locked to Off and a note says the device does not support haptic feedback; the saved level is left untouched. Every settings switch plays a light on or off haptic as it flips, and every segmented choice (theme, text size, haptics level, skip durations, concurrent downloads) plays a light selection haptic when the choice changes (`docs/design/haptics.md`).
- The Playback screen's speed control is the same stepped slider as the full player's Audio sheet (FR 04). It always edits the global default speed, even while the now-playing podcast has its own override; the Audio sheet shows the global speed whenever its per-podcast switch is off.
- The Storage & Data screen reports cache and database size, offers cache and search-history clearing with confirmation dialogs, exposes OPML import/export and backup export and restore (FR 20), and gates a destructive "reset all data" action behind a double confirmation. When Restricted Mode (FR 18) is on, the reset action is additionally PIN-gated, since the reset would otherwise wipe the parental PIN hash and provide a bypass.
- The Developer screen lists every smart playlist preset (pull-to-refresh fetches a fresh copy), links each to its directory on the preset GitHub repo's main branch, offers a contribute link to a guide page on the company site (`company.reedom.com/audiflow/contribute`, which the site can redirect anywhere without an app release), and carries a toggle that, when enabled, reveals an RSS-feed-URL and preset-link block at the bottom of episode detail screens.
- Edge / failure case: A preferences write that fails to persist (disk error) does not update the in-memory value, so the displayed state never diverges from what was actually stored. External links that fail to launch are reported rather than crashing.
- Recovery / fallback: Every preference falls back to a defined default value when nothing has been stored yet. "Reset all data" stops playback, deletes downloaded audio files, clears every Isar collection in one transaction, and clears all SharedPreferences keys, so the app behaves like a fresh install afterwards: the privacy consent screen, analytics opt-in default, and review-prompt state all start over. File deletion runs first so a failure there leaves the database and preferences untouched.

## Capabilities

- Presents all preferences as grouped category rows drilling into per-category detail screens, centered at a readable width on wide screens.
- Persists every preference through a single `AppSettingsRepository`, with synchronous getters that return the stored value or a defined default and asynchronous setters that persist changes. Listening-related settings that sync between devices are stored in Isar (`SyncedSetting`); device-scoped ones stay in SharedPreferences. A synced setting stored in SharedPreferences by a version before 2.4 is moved into Isar at launch.
- Acts as the source of truth that feature services read instead of hard-coded constants (sync interval, completion threshold, skip durations, download concurrency, Wi-Fi policy, and similar).
- Persists the recently used playback speeds (a JSON list, newest first) next to the playback speed, and exposes both through `PlaybackSpeedSettingsController` so every speed control reads one source. The recent list is shared by the global speed and per-podcast overrides.
- Stores per-podcast audio settings overrides (`speed`, `skipSilence`, `voiceBoost`) behind `PodcastAudioPreferenceRepository` (get / set / clear / `resolveForPodcast`, podcast -> global). A podcast with a stable key keeps its override in the audio section of its `PodcastUserState`, which syncs between devices. A podcast without one yet (not parsed since updating from a version before 2.4) keeps it in the pre-sync Isar collection `PodcastAudioPreference` until a feed parse keys it and copies it over; that path goes in #838. Switching the override on copies all three global values, and clearing it removes the override. Overrides saved before the effect settings were used have them null, and those take the global effect values when loaded. "Reset all data" clears these rows with the rest of Isar.
- Persists the global silence skipping (`skipSilence`) and voice boost (`voiceBoost`) switches, both off by default, through `PlaybackEffectsSettingsController`. They are edited only from the Audio sheet (FR 04) and applied only on Android; iOS keeps but ignores them.
- Hosts general preferences directly: appearance (theme mode, locale, text scale), playback tuning, download policy, feed sync cadence, new-episode notifications, search country, last-selected tab, and privacy/analytics opt-in.
- Stores some preferences that are changed in place rather than from a settings screen: `showRemainingTime` (default on) records whether the full player's right-hand time label shows remaining time or total duration, and is toggled by tapping that label (FR 04).
- Provides a Storage & Data screen for cache and database inspection, search-history clearing, OPML import/export, and a guarded full-reset action.
- The Storage & Data screen's Playback Cache row shows how much of the 250 MB limit the streamed-audio cache (FR 04) uses, refreshes that size while the screen is open, and clears the cache after confirmation. An episode loaded in the player keeps its cached audio until the player stops. Downloads are not included or affected. Reset all data clears this cache too.
- Provides an About screen showing version and build, open-source licenses, feedback, and app-store rating links.
- Provides a Developer screen that browses all smart playlist presets, links them to their directories in the GitHub repo, and exposes a persisted toggle controlling developer info in episode detail.

## Boundaries

- This FR covers the settings surface itself plus the general and developer preferences. Feature-specific preference sections are owned by their own FRs and are only cross-referenced here: play-order preferences belong to FR 11 (play order), audio-interruption preferences belong to FR 04 (audio playback), download and queue policy semantics belong to FR 05, and background feed refresh behavior belongs to FR 12.
- Settings does not implement the behaviors it configures — it only stores and exposes the values; the consuming services apply them.
- Settings does not define the smart playlist schema or host preset config data; the Developer screen only reads and links to that externally-owned ecosystem.
- OPML import/export, cache clearing, and data reset delegate the actual work to the relevant domain repositories; the Storage screen is the entry point, not the implementation.

## Traceability

- **Source docs**: `docs/plans/2026-02-14-settings-page.md`, `docs/plans/2026-02-14-settings-page-design.md`, `docs/superpowers/plans/2026-04-07-developer-preferences.md`, `docs/superpowers/specs/2026-04-07-developer-preferences-design.md`
- **Source code**: `packages/audiflow_app/lib/features/settings/`, `packages/audiflow_domain/lib/src/features/settings/`
- **Related FR**: `20-backup-restore.md` (backup export and restore tiles on Storage & Data); `10-voice-commands.md` (historical spec only — voice commands were removed and are not implemented; no voice settings exist in this surface)
