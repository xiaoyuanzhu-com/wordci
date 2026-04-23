# 词句篇 (wordci)

> 从词到句，从句到篇 — From word to sentence, from sentence to passage.

macOS menubar app that silently captures every word you look up (force-click,
or ⌥⇧L hotkey), along with the surrounding sentence, a screenshot of the
active window, and the source app/URL. Stored locally; optional mylifedb
mirror is planned for a later version.

See [prd.md](../my-life-db/data/projects/wordci/prd.md) for the full spec.

## Status — v0.1

Local-only. Capture → store → review pipeline end-to-end.
**Not yet implemented:** mylifedb mirror, export (Anki/CSV/Markdown),
blocklist/pause UI, OCR, ScreenCaptureKit migration.

## Requirements

- macOS 14 Sonoma or newer (runs fine on macOS 26 Tahoe — dev env)
- Xcode 26.x with Swift 6 toolchain
- [xcodegen](https://github.com/yonaskolb/XcodeGen) — `brew install xcodegen`

## Build

```bash
cd ~/projects/wordci
xcodegen generate
xcodebuild -project wordci.xcodeproj -scheme wordci \
           -configuration Debug build CODE_SIGNING_ALLOWED=NO
open ~/Library/Developer/Xcode/DerivedData/wordci-*/Build/Products/Debug/wordci.app
```

Or open `wordci.xcodeproj` in Xcode and hit ⌘R.

## Permissions

On first launch the app will prompt for two things. Both are mandatory:

1. **Accessibility** — System Settings → Privacy & Security → Accessibility →
   toggle on `wordci`. Needed to read the selected word and surrounding
   sentence, and to observe force-click events.
2. **Screen Recording** — System Settings → Privacy & Security → Screen
   Recording → toggle on `wordci`. Needed to snapshot the active window.

macOS may require you to quit and relaunch the app after granting each.

## Usage

Two ways to capture:

- **Force-click / deep press** on a word (the usual macOS dictionary lookup
  gesture). wordci detects the deep-press and captures in the background.
- **⌥⇧L** (Option+Shift+L) global hotkey — captures whatever text is currently
  selected in the frontmost app. Useful as a dev/backup trigger.

Click the menubar icon (book icon) to see recent captures. Right-click a row
to delete.

## Known limitations (v0.1)

- **Force-click fires on anything**, not just words — if you force-click a
  URL, a Finder file, or whitespace, wordci won't store anything (no
  selected text to capture) but the pressure event is still detected. Harmless.
- **Three-finger-tap lookup** (the Trackpad System Settings option) is *not*
  yet detected — only force-click / deep-press.
- **Sentence extraction is best-effort.** Works well in Safari and native text
  views; may return `nil` in Electron apps, Preview, some PDF viewers — the
  screenshot is the fallback context.
- `CGWindowListCreateImage` is deprecated as of macOS 15; we plan to migrate
  to ScreenCaptureKit in a later version.
- Local-only. No mylifedb upload yet.

## Project layout

```
wordci/
├── App/                    @main entry + AppDelegate
├── Capture/                hotkey, force-click, selection, sentence, screenshot
├── Permissions/            AX + Screen Recording checks
├── Storage/                SwiftData model + ModelContainer
└── UI/                     MenuBarExtra popover + row views
```

Local data lives at `~/Library/Application Support/wordci/`:

- `Store.sqlite` — SwiftData store
- `screenshots/<uuid>.png` — one per capture
