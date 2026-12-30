# Changelog

All notable changes to FastCut are documented here.
Format based on [Keep a Changelog](https://keepachangelog.com/); versions follow [SemVer](https://semver.org/).

## [2.0.0] — 2026-12-30

### Added
- **Split-pane live preview** (`780×500` glassmorphic popup): inspect full text/code snippets, high-resolution images with pixel dimensions and byte size, interactive `HEX` / `RGB` / `HSL` color swatches, and multi-file Finder status.
- **Local AI Translation & Global Screenshot Translate**: press **⌘T** on any item to stream translations inline, or press **⌘⇧T** anywhere on macOS to capture a screen region and translate it immediately using your local AI agent CLI (**Antigravity `agy`** pre-warmed `stream-json` engine with zero idle quota cost, plus automatic fallback to **Claude Code**, **Codex**, and **Ollama**) with multimodal Deep Vision fallback.
- **On-device Apple Vision OCR**: automatically recognizes multilingual text (`zh` / `en` / `ja` / `ko`) inside copied images and screenshots so image text is full-text searchable and copyable via **⌘⌥C** or **⇧↩**.
- **Pinning & Category Filters**: pin frequently used items (**⌘P**) with stable **⌘1–⌘9** quick-paste slots (visible right on each row), and filter across `All`, `Pinned`, `Text`, `Images`, `Links`, `Files`, and `Colors` via **⇥ Tab** or **⌘]** / **⌘[**.
- **Real File Copy/Paste & Multi-Mode Actions**: preserves real Finder file references (`NSURL`), records source app icon and name (including Universal Clipboard), and adds **⇧↩** (paste plain text / POSIX path / OCR text), **⌥↩** (copy only), **⌘O** (open link / reveal in Finder), and right-click context menus.
- **Privacy Suite & 5-Tab Preferences**: pause recording (`5m` / `15m` / `1h` / `until resumed`) from the menu bar, manage excluded apps, and configure shortcuts, AI agents, and languages in a tabbed Preferences window.
- **4-Language In-App UI**: native localization in **English**, **简体中文**, **日本語**, and **한국어** (follows system locale or manual override).

### Changed
- Replaced unbounded image memory caching and synchronous main-thread JSON saves with a two-tier `NSCache` ImageIO thumbnail pipeline and debounced background persistence with quit-time flush.

### Fixed
- Typing with Chinese, Japanese, or Korean input methods (IME `markedText`) in the search bar no longer prematurely triggers `Return`, `Escape`, `Tab`, or arrow navigation.
- Copying files in Finder now captures real file URLs instead of swallowing only bare filenames.
- `⌘1–⌘9` quick paste now strictly requires `⌘` alone so system screenshot chords (`⌘⇧3` / `⌘⇧4`) never collide.

## [1.0.2] — 2026-07-06

### Added
- Press **⌘1–⌘9** in the popup to instantly paste the 1st–9th item without moving the selection.

## [1.0.1] — 2026-07-06

### Changed
- Update check now reads the latest version from GitHub's `releases/latest` **redirect** instead of the REST API, so it is no longer subject to the unauthenticated API rate limit (which could cause a false "cannot connect to GitHub" error).

### Fixed
- The "Check for Updates" failure dialog no longer dead-ends — it now offers a **"前往下载页"** button that opens the official download page.

## [1.0.0] — 2026-07-06

### Added
- Initial release — a native menu-bar clipboard-history manager for macOS.
- Global hotkey (default **⌘⇧V**, configurable) to open a searchable history popup.
- Capture of text, images, and copied file paths; type-aware row icons (link, email, file, color, number).
- Keyboard-driven: `↑`/`↓` select, `↩` paste, `⌘⇧⌫` delete, `⎋` close.
- Auto-paste into the previously active app (Accessibility).
- Privacy: ignores entries marked concealed/transient by password managers.
- Persistent history, configurable size, launch at login.
- In-app update checking with a menu-bar notification.
- One-line installer, Homebrew cask, and a landing page.

[2.0.0]: https://github.com/7757/FastCut/releases/tag/v2.0.0
[1.0.2]: https://github.com/7757/FastCut/releases/tag/v1.0.2
[1.0.1]: https://github.com/7757/FastCut/releases/tag/v1.0.1
[1.0.0]: https://github.com/7757/FastCut/releases/tag/v1.0.0
