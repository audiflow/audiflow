---
type: design
title: Visual redesign specification
kusara:
  id: design:redesign
  related:
  - fr:02-podcast-discovery
  - fr:04-audio-playback
  - fr:05-download-and-queue
  - fr:07-stations
  - fr:13-library
  - fr:14-settings
  - fr:17-podcast-detail
  modules:
  - packages/audiflow_ui/lib/src/themes/
  - packages/audiflow_ui/lib/src/styles/
  - packages/audiflow_ui/lib/src/widgets/
---
# Visual redesign specification

> The target look and behavior for the app's visual refresh: design tokens, shared components, and per-screen layouts. Implementation proceeds in small PRs against this document.

Design canvas (interactive mockups): https://claude.ai/artifact/GVEvGZorPjsxCBjapZji2Q

Status: **approved direction; tokens and theme (section 7 step 1) implemented, components and screens pending.** Functional Requirements under `docs/fr/` describe current behavior and are updated in the same PR that ships each change, not before.

## 1. Principles

- **Quiet surfaces, one accent.** Warm neutral ground, white content surfaces, a single burnt-orange accent. Color is reserved for state (selected, playing, progress) and primary actions.
- **Grouped lists over cards.** Related rows share one rounded white surface separated by hairlines, instead of one floating card per row. This inset style is for settings and short groups of controls. Long content lists (episodes, series, podcasts) run full width on the content list backdrop, with hairlines starting at the text, so narrow phones do not lose width to side margins.
- **Large, left-aligned titles** on top-level tabs. Detail screens use a centered or side-by-side hero that collapses on scroll.
- **Progress lives on the bottom edge.** Anything with playback progress (rows, cards, mini player) shows it as a thin line along its bottom edge. Play controls never change shape to show progress.
- **Operations vs. settings are separated.** A `…` menu holds actions; a settings sheet holds persistent per-podcast preferences.
- **No decorative effects.** No background noise texture, no colored glow shadows, no gradient washes. The one exception is the content list backdrop: below the sticky bar, long lists sit on a surface lifted from `bg` toward `surface` with very faint, soft patches of light and shade (frosted glass or still water), so the list reads as its own layer. It stays fixed while rows scroll over it, and pinned headers over it are frosted (translucent with a blur).

## 2. Design tokens

### 2.1 Color

The palette is defined for both brightness modes. Only the light screens are designed in detail; dark mode applies the same tokens by role, with no separate layouts.

| Token | Role | Light | Dark |
|---|---|---|---|
| `bg` | Screen background | `#F7F5F2` | `#141210` |
| `surface` | Grouped lists, cards, sheets, floating buttons | `#FFFFFF` | `#1F1C19` |
| `surfaceSunken` | Segmented-control track, search field, filter field | `#ECE8E2` | `#2A2622` |
| `surfaceMuted` | Neutral pill background (play pill, menu tiles) | `#F3F0EB` | `#2A2622` |
| `ink` | Primary text and icons | `#1A1714` | `#F3EFEA` |
| `inkSecondary` | Secondary text (author, metadata) | `#5E5952` | `#B8B1A8` |
| `inkTertiary` | Captions, inactive tab labels, counts | `#6E6962` | `#9A938A` |
| `inkQuaternary` | Chevrons, drag handles, and other non-text glyphs | `#A39D95` | `#6F6961` |
| `hairline` | Row separators inside a surface | `#F0ECE6` | `#2A2622` |
| `outline` | Borders on chips and dropdown buttons | `#DED9D2` | `#3A342E` |
| `progressTrack` | Slider and standalone progress-bar track | `#E9E5DF` | `#3A342E` |
| `accent` | Primary buttons, selected tab, links, progress fill | `#B5531C` | `#F0965A` |
| `onAccent` | Text/icons on an accent fill | `#FFFFFF` | `#1A1714` |
| `accentTint` | Tonal backgrounds (subscribed pill, icon tiles, playing pill) | `accent` at 10% over `surface` (`#F8EEE8`) | `accent` at 16% over `surface` (`#403023`) |
| `brand` | Non-text brand marks only (mini player progress line) | `#E8823A` | `#E8823A` |

Contrast rules:

- `accent` must reach 4.5:1 against `surface` for text. The light value `#B5531C` gives about 5:1 on white with white text on top. The brighter `brand` orange (`#E8823A`) is about 2.7:1 with white and is **never** used behind or as text.
- Inactive text uses `inkTertiary` at minimum; `inkQuaternary` is for non-text glyphs only.

Material `ColorScheme` mapping (both modes):

| ColorScheme role | Token |
|---|---|
| `primary` / `onPrimary` | `accent` / `onAccent` |
| `primaryContainer` / `onPrimaryContainer` | `accentTint` / `accent` |
| `surface` | `bg` |
| `surfaceContainerLowest` | `surface` |
| `surfaceContainer` | `surfaceMuted` |
| `surfaceContainerHigh` | `surfaceSunken` |
| `onSurface` | `ink` |
| `onSurfaceVariant` | `inkSecondary` |
| `outline` / `outlineVariant` | `outline` / `hairline` |
| `secondary` / `tertiary` (and their `on*` / `*Container` roles) | Same as `primary` family (one accent; selected chips and segments read as the accent state) |
| `surfaceContainerLow` / `surfaceBright` | `surface` |
| `surfaceDim` | `bg` |
| `surfaceContainerHighest` | `#E4DFD8` (light) / `#332E29` (dark), one step past `surfaceSunken` |
| `inverseSurface` / `onInverseSurface` / `inversePrimary` | `ink` / `bg` / the other mode's `accent` |
| `error` family | Material 3 baseline error tones |
| `surfaceTint` | transparent (no elevation tinting) |

Component colors that the mapping alone does not settle: switch and slider tracks use `outline` and `progressTrack`; snackbars use an `ink` fill with the dark-mode accent for the action in light mode, and a `surfaceSunken` fill with `accent` in dark mode.

Replace the seed-based scheme with explicit values so the palette does not drift with the seed algorithm. In code, the full token set is the `AppColors` theme extension (`AppColors.of(context)`); `accentTint` is stored opaque so it renders the same over any ground.

### 2.2 Now Playing color

The full-screen player does not use the app palette for its ground. Its background is a dark tone derived from the current episode artwork (e.g. a desaturated, darkened dominant color), falling back to `#22304F`. All controls on it are white:

- Play/pause: white circle, glyph in the background color.
- Scrubber: white fill and thumb, white at 22% for the unplayed track.
- Secondary controls: white icons, labels white at 70%.

### 2.3 Typography

Latin text uses a geometric grotesque; Japanese uses a matching Gothic family. Weights 400/500/600/700.

| Style | Size / line-height | Weight | Use |
|---|---|---|---|
| `displayTitle` | 28 / 1.25, tracking -0.01em | 700 | Tab titles (Library, Search, Queue, Settings) |
| `heroTitle` | 21–22 / 1.35 | 700 | Podcast and series hero titles (19 when the title is long) |
| `sectionTitle` | 17 / 1.35 | 600 | Section headings inside a tab |
| `rowTitle` | 15 / 1.4 | 600 | Episode and series row titles |
| `body` | 15 / 1.4 | 400–500 | Settings rows, menu items |
| `meta` | 13 / 1.5 | 400 | Durations, counts, descriptions |
| `caption` | 12 / 1.4 | 400–600 | Dates, status labels, overlines |
| `overline` | 12–13, tracking 0.06em | 600 | Year headers, settings group headers |

Numbers that change (durations, counts, times) use tabular figures.

### 2.4 Shape, spacing, elevation

- Radii: grouped surface 18; card 16–20; artwork 10–14 (list), 16–24 (hero); pills and circular buttons fully rounded; sheet top corners 28.
- Screen side padding 20. Row padding 12–16. Gap between sections 22–30.
- Touch targets at least 44×44.
- Elevation: grouped surfaces use a 1px soft shadow only (`0 1px 2px` at 5%). Floating elements (nav buttons, mini player, menus) use a two-layer neutral shadow. No colored shadows.

## 3. Shared components

### 3.1 Bottom-edge progress line

A 3px line on the bottom edge of a row, card, or the mini player. Track `hairline`. Hidden while unplayed; shown once playback has started, and drawn full (100%) when finished, alongside the "played" label or check. Fill follows the state: `accent` while in progress (something the listener can resume), the neutral `inkTertiary` once finished (played items recede, so a run of played rows does not read as a stack of orange stripes), and `brand` on the mini player (the single "now playing" mark). `ProgressLine` / `BottomEdgeProgress` pick the fill from a `completed` flag, so call sites do not repeat the rule.

### 3.2 Play pill

Height 32, fully rounded, `surfaceMuted` background, glyph (play / pause / check) plus a time label ("48分", "残り17分", "再生済み"). The currently playing item uses `accentTint` background with `accent` text and a pause glyph. Played items use `inkTertiary`.

### 3.3 Floating navigation

Detail screens overlay the content with:

- Left: a 44px white circular back button with the floating shadow.
- Right: a white pill grouping icon buttons. Podcast detail: [search | settings | …]. Series: [search | …].
- Center: the screen title, hidden at the top and faded in once the hero has scrolled away.
- The bar gains a `bg` background (and a hairline) only after the hero has scrolled out.

### 3.4 In-navigation search

Tapping search replaces the whole navigation row with a search field (keyboard up) and a "cancel" text button in `accent`. The hero is hidden so results start right under the navigation. The change is one motion of about 260ms: the row cross-fades with a slight horizontal drift while the hero collapses (as if scrolled away) and the bar fills; cancel plays it in reverse. The list filters as the user types; the count line reads `「query」 N 件`, and an empty state reads `「query」に一致する…はありません`. Cancel clears the query and restores the hero.

Scope follows the context: series names on the Series tab, episode titles and descriptions on the Episodes tab and on a series screen. The active episode filter still applies.

### 3.5 Mini player

A floating `surface` card (radius 16) above the tab bar: artwork 44, episode title (one line), podcast name (one line), skip-forward and play/pause buttons, and the bottom-edge progress line in `brand`. No remaining-time text.

On tablets (shortest side of 600 pt or more) the trailing buttons expand to, left to right: speed (text-only label such as `1.3x`, opens the Audio sheet), skip back, play/pause, skip forward, and the sleep timer button (same as the full player's action row). The Audio and sleep timer sheets they open are capped at 400 pt and sit at the trailing edge, 8 pt in, above the buttons; from the full player the same sheets are centered. The station episode-limit picker is capped at 400 pt too, centered. Podcast settings and sort sheets stay full width.

### 3.6 Tab bar

Four tabs (Search, Library, Queue, Settings). Active tab: `accent` icon (filled variant) and label weight 600. Inactive: `inkTertiary`.

### 3.7 Grouped settings row

Row height ≥ 54 (≥ 60 with a subtitle). Optional leading 32px icon tile (`accentTint` background, `accent` glyph — one tint for all rows, not per-row colors). Trailing: chevron, current value plus up/down chevron for pickers, a switch, or a −/+ stepper.

### 3.8 Popover menu

Every popover menu (the `…` menus, selector pills, sort, bulk-delete and add-to-queue menus) is the same `surface` card (radius 24, floating shadow): an optional row of `surfaceMuted` tiles, then groups of item rows separated by hairlines. The `…` menus sit at the top-right under the navigation and are 300 wide. A menu opened from a pill or button sits under its trigger, on the side that keeps it on screen (above it when there is no room below), and is sized to its items. The current choice of a selector is drawn in `accent` with a trailing check. An unavailable item is drawn in `inkTertiary`.

A menu opens in two ways, as in Apple Podcasts:

- Tap the trigger: the menu opens, and the user taps an item or taps outside to close it.
- Press and hold the trigger (about 0.3s): the menu opens with the finger still down. Sliding highlights the item under the finger (`surfaceSunken` for rows, `outline` for tiles). Lifting on an item chooses it; lifting anywhere else leaves the menu open for a tap.

The back gesture closes an open menu, not the screen beneath it.

## 4. Screens

### 4.1 Library

Top to bottom:

1. **Title** "ライブラリ" (`displayTitle`), no trailing button. Adding podcasts is the Search tab's job.
2. **Continue listening** — horizontal cards for in-progress episodes (up to 10, from playback history). Card: artwork 56, title (2 lines), remaining time, bottom-edge progress line. Section hidden when empty.
3. **Stations** — a grid of tiles at least 160pt wide (always at least two columns, so a narrow phone may get narrower tiles; as many as fit on a tablet), most recently played first. The section shows two rows on a phone (4 tiles) and one row on a tablet, never more regardless of station count. Header: the station count beside the title, then "+" (create) and "すべて表示 ›" (opens the station list, shown only when some stations do not fit). Each tile's artwork shows the station's podcasts as stacked cards, never cropped: one podcast fills the square; two or three are smaller cards with a `floating` shadow, overlapping from top-left to bottom-right over a blur of the first podcast's artwork; beyond three, only the first three show. A station with no podcasts shows four dashed slots on `surfaceSunken` with an `accent` "+" button that opens the station editor with podcast selection already open.
4. **Podcasts** — sticky header row with the count beside the title and the sort (latest episode / subscribed date / name) on the right. A filter field sits under it, always shown. List only: artwork 52, title, last-updated, and an `accent` dot when an episode arrived since the podcast was last opened (a presence mark rather than an unplayed count, which a long back catalog would inflate). A grid layout was tried and dropped: at typical library sizes it only trades the last-updated date and full titles for density.

### 4.2 Podcast detail

- **Hero** (centered): artwork 180, title, author and category. An `accent` filled pill "＋ 購読する" appears only while the podcast is not subscribed; a subscribed podcast shows no button, because unsubscribing lives in the `…` menu.
- **Hero on tablets** (shortest side of 600 pt or more): side by side. The artwork keeps its size and sits at the top-left of a square column whose side is its phone footprint: 8 top inset + 180 + 16 gap = 204, inset by the 20 pt screen gutter so it lines up with the rows below. Everything else (title, meta line, subscribe pill) is left-aligned in the right-hand column, top-aligned with the artwork. The hero ends 16 below whichever column is taller. The column is wide enough that long titles keep the full `heroTitle` style (the smaller long-title style is phone only). Tap to enlarge, the scroll fade and shrink, and hiding the hero during search are unchanged.
- **Scroll behavior**: while scrolling, the hero (artwork and text together) fades and shrinks toward its bottom edge (to about 85%), so it recedes as it goes up under the floating navigation; the navigation title fades in afterwards. Once it is half faded the hero stops taking taps, so a faint control in it (artwork, the tablet episode actions) cannot be hit unseen.
- **Sticky bar** (stays under the navigation): segmented control "エピソード / シリーズ" plus a second row that depends on the tab.
- **Series tab**: second row has the series-type dropdown (max ~58% width, ellipsized) and "↓新しい順". No series count: it crowded the dropdown into truncation. List grouped by the **start year** of each series. Row: artwork 60, name (2 lines, ellipsized), "N エピソード · 合計時間", and status text ("未再生" / "2/4 再生済み" / "再生済み" in `accent`). Started series get the bottom-edge line in `accent` (full and `inkTertiary` when every episode is played). Date ranges are not shown.
- **Episodes tab**: second row has the episode filter button and "↓新しい順"; a count line above the list. The filter button is the same outlined pill as the series-type dropdown (leading filter icon, current filter name, chevron, max ~58% width) and opens an anchored menu of four filters, the current one in `accent`: "すべて / 未再生 / 再生済み / ダウンロード済み". 未再生 covers partly played episodes too; the earlier 再生途中 choice was folded into it (#854). A menu replaced the earlier chip row because the chips did not fit the row. ダウンロード済み lists episodes with a completed download and updates as downloads finish or are removed. Row: date (with an `accent` dot when new), title (3 lines), description (2 lines), artwork 56 on the right, and an action row (play pill, add to queue, download, more; the three buttons sit at the row's trailing edge, so they keep one column whatever the pill says, and the row is capped at 480 pt so on wide screens they stay near the pill), with the bottom-edge line once started (`accent` while in progress, full and `inkTertiary` once played). Played episodes fade title and artwork. Downloaded episodes show the download icon in `accent`.
- **`…` menu** (popover): top tiles "購読解除/購読する", "共有", "番組情報"; then "すべて再生済みにする", "すべて未再生にする", "再生済みを非表示"; then "ウェブサイトを開く". Subscribe/unsubscribe is reachable here so it stays available after the hero scrolls away.
- **Settings button** opens the podcast settings sheet (4.4).

### 4.3 Series episodes

- **Hero** (side by side): artwork 88, series name (up to 3 lines; one size smaller when long), podcast name (links back), "N エピソード · 合計時間", and a "#n を続きから再生" button, full width on phones (centered at a capped width on tablets, below). Fades and shrinks on scroll, like the podcast hero.
- **Hero on tablets**: same row layout, with the artwork at the podcast hero's 180 (24 gap to the text, as the podcast hero's square column leaves) so the hero does not look sparse; the button is centered at the episode detail play pill's width. Matching the podcast hero's size also lets a series that falls back to the podcast artwork reuse the image already decoded for Podcast detail.
- **Navigation**: floating back button and [search | …] pill; series name fades into the center after the hero is gone.
- **Sort**: a right-aligned text button "↑古い順" above the list, same style as on Podcast detail. Not sticky.
- **Rows**: episode number (`inkTertiary`), title, description (2 lines), action row with play pill and date, bottom-edge progress line once started (full when played). The playing episode's title uses `accent`.

### 4.4 Podcast settings sheet

A full-height sheet (top radius 28) with a close button and the podcast name. Groups:

1. **再生** — play order (current value under the title, opens the picker).
2. **ダウンロード** — auto-download switch; when paused, an inline `accentTint` notice with a "再開" button; keep count (picker).
3. **表示** — hide explicit episodes.

This consolidates the settings gear sheet with the play-order entry that lived in the overflow menu. Per-podcast audio settings are not here; they stay in the player's Audio sheet.

### 4.5 Now Playing

Artwork-derived background (2.2). From top: grabber, close chevron and overflow (no playback context line; the podcast name under the title is enough); artwork 342; title (2 lines) and podcast name; scrubber with elapsed/remaining; back 10 / play-pause 80 / forward 30; a translucent bar with speed, sleep timer, and output route. No "up next" or "add to queue" controls on this screen; the queue is reached from its tab.

### 4.6 Queue

Title "キュー" with a "clear" action. A now-playing card on the artwork-derived color with a white bottom-edge progress line. "Up next" grouped list: artwork 48, title (2 lines), duration and date with a downloaded indicator, and a drag handle as the only trailing control. Remove and download move to swipe actions. The long-press sheet adds "ダウンロードを保持" for an auto download that retention may remove.

### 4.7 Search

Title, search field with clear button and a store-region button beside it, a "番組 / エピソード" scope toggle, and a grouped results list.

- **番組 scope** (current behavior): artwork 60, title, author, category, a tonal "+" subscribe button. Tap opens Podcast detail.
- **エピソード scope** (new, see section 6): artwork 60, episode title (2 lines), podcast name, date and duration; the trailing control is a play pill instead of a subscribe button. Tap opens the episode detail.

Until episode search ships, the scope toggle is hidden and the screen shows podcast results only.

### 4.8 Settings

Grouped list instead of a card grid. Groups: [Appearance, Playback, Downloads, Feed sync], [Storage & data, Privacy, Parental control], [Getting started, Developer, About]. Each row: icon tile, title, one-line subtitle, chevron.

### 4.9 Episode detail

Reached from any episode row (Podcast detail, Series episodes, Queue, Library). Same floating navigation as other detail screens: back button, and a [share | …] pill. The episode title (one line) fades into the center once the hero has scrolled away.

- **Hero** (centered): episode artwork 200 (radius 22, tap to view full size), then left-aligned below it: podcast name in `accent` (one line, links to Podcast detail), the full episode title (`heroTitle`, not clamped, selectable), and one metadata line: date · duration · `S67 E3` · file size, each part omitted when unknown. Fades and shrinks on scroll like the podcast hero.
- **Hero on tablets**: side by side like the podcast hero. Square artwork column 8 + 200 + 24 = 232 at the screen gutter; on the right, the podcast name, title and metadata line, then the action row and progress line 24 below the metadata. The actions move into the hero there so they sit beside the artwork rather than under a mostly empty band; they fade with the hero on scroll. Phones keep the actions below the hero.
- **Action row**: a primary pill (height 50, fills the row up to 280 so it does not stretch on wide layouts; beside the two circles a phone gives it less than that) and two 50px circular buttons, queue and download, held at the row's trailing edge. The pill aims for the center of the row, under the title and description; when centering would bring it within 10 of the circles it slides toward the start just enough to clear them, so narrow rows (phones, iPad mini portrait, split view) drift gradually to start-aligned instead of jumping. Without the circles (an episode not saved yet) the pill is simply centered. Play now, play next and add to end are one choice for the listener, so they are not three equal buttons: tapping queue opens a small popover under it with "次に再生" and "キューの最後に追加". The primary pill reads by state:
  - unplayed: `accent` fill, "▶ 再生 · 28分"
  - in progress: `accent` fill, "▶ 続きから再生"
  - playing: `accentTint` fill with `accent` text, "‖ 一時停止"
  - played: `surface` fill, "↺ もう一度再生"

  The download button is `accentTint` with an `accent` glyph once downloaded.
- **Progress line**: under the action row, a full-width 3px line with the status on its right ("残り17分" with an `accent` line, or "✓ 再生済み" in `accent` with the line full in `inkTertiary`). Hidden while unplayed. This is the standalone form of the bottom-edge line (3.1); the play pill itself never shows progress.
- **Description**: one `surface` card titled "エピソードについて". Show notes render as rich text with `accent` underlined links, clamped to about 6 lines with a "さらに表示 / 閉じる" toggle. While clamped, a tap anywhere on the card expands it (links in the clamped text do not open); only "閉じる" collapses it. Separator runs follow section 5 (rule lines become a hairline, decorations are stripped), and links whose text is only invisible characters are removed (they would show a stray underline).
- **Playback record** ("再生の記録"): a grouped list of label / value rows: times completed, times started, total listened, real time, first played, last played (values "—" or "未再生" before the first play). Title, podcast, duration and publish date are not repeated here because the hero already shows them. Long-press a row to copy its value. The values follow playback history live while the screen is open (progress saves, completion), and the section rebuilds only when a shown value changes: durations at whole minutes, dates at the day.
- **Playback record on tablets**: full-width rows put each value far from its label, so the record keeps to the start edge at a capped width. The totals (times completed, times started, total listened, real time) and the dates (first played, last played) become two grouped surfaces side by side under one header, each at most 360 pt wide with a 16 pt gap. When the screen is too narrow for two 280 pt columns, the record stays one surface capped at 560 pt.
- **`…` menu**: "再生済みにする / 未再生にする", "ダウンロードを保持" (only for an auto download that retention may still remove; neutral, no accent), "ダウンロードを削除" (only when downloaded, in the `error` color), then "番組を開く". Queue, download and share are on screen, so they are not repeated in the menu.
- **Developer info** (feed URL and similar) appears as an extra grouped section at the bottom only when developer mode is on.

## 5. Content rules

- **Long names**: list rows clamp to 2 lines (series) or 3 lines (episode titles) with an ellipsis; hero titles clamp to 3 lines; navigation titles are one line. Full text is always reachable on the next level down.
- **Descriptions**: decorative separator runs (five or more of `:`, `=`, `-` and similar) are not shown as characters. In list previews they are stripped, since two lines have no room for them. In full show notes a run standing alone on its line or paragraph is the publisher's section break and becomes a hairline rule (`outline`); a run decorating text (`::::: 今回のお話 :::::`) is stripped and the text kept. Rules at the very start or end are dropped.
- **Dates** in series lists are omitted; progress is more useful than date ranges.

## 6. New behavior introduced by the redesign

These are not implemented today and need their own FR updates and PRs:

- Podcast `…` menu: mark all played / unplayed, open website. (Hiding played episodes was dropped: the "未再生" filter covers it.)
- Series-level progress status in the series list.
- Library: station tiles limited to 4 with a "show all" route; podcast filter field; a new-since-last-visit dot on podcasts (instead of unplayed counts). (A grid/list toggle was dropped.)
- In-navigation search on Podcast detail (both tabs) and Series episodes.
- Artwork-derived Now Playing background.
- Episode search scope on the Search tab: deferred (not part of this redesign). Discovery returns podcast metadata only; the candidates are a local search over subscribed episodes and the iTunes episode search (`entity=podcastEpisode`). Until then the "番組 / エピソード" toggle stays hidden.

## 7. Implementation order

1. Tokens and theme: `packages/audiflow_ui/lib/src/themes/` (`color_scheme.dart`, `text_styles.dart`, `app_theme.dart`) and `packages/audiflow_ui/lib/src/styles/` (`spacing.dart`, `borders.dart`).
2. Shared components in `packages/audiflow_ui/lib/src/widgets/`: progress line, play pill, floating navigation, mini player, grouped list section and settings row.
3. Screens: Library → Podcast detail (sliver-based collapsing header, sticky bar, in-nav search) → Series episodes → Now Playing → Queue → Search (podcast scope only) → Settings and the podcast settings sheet.
4. New behavior from section 6, each as a separate PR with its FR update.
