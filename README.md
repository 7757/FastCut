# FastCut

**English** · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Release](https://img.shields.io/github/v/release/7757/FastCut?color=ff8a2b&label=release)](https://github.com/7757/FastCut/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/7757/FastCut/total?color=ff8a2b&label=downloads)](https://github.com/7757/FastCut/releases)
[![License](https://img.shields.io/github/license/7757/FastCut?color=ff8a2b)](LICENSE)

A lightning-fast native **macOS clipboard workspace** — featuring a Raycast-style split-pane live preview, on-device Apple Vision OCR search, and instant **AI & Screenshot Translation** powered by your local AI agent CLI (`Antigravity agy`, `Claude`, `Codex`, `Ollama`). Zero third-party dependencies.

**🌐 [Website](https://7757.github.io/FastCut/) · ⬇️ [Download](https://github.com/7757/FastCut/releases/latest)**

![FastCut clipboard popup](docs/popup.png)

## ⚡ Installation

**One-line install** — downloads the latest release, installs it to `/Applications`, and launches it:

```sh
curl -fsSL https://7757.github.io/FastCut/install.sh | bash
```

**Homebrew:**

```sh
brew install --cask 7757/fastcut/fastcut
```

**Manual** — grab the latest `.app` from [Releases](https://github.com/7757/FastCut/releases/latest), move it to `/Applications`, then **right-click → Open** on first launch (the app is self-signed, not notarized).

**From source** — see [Build](#build) below.

## ✨ What’s in FastCut 2.0

- **Split-Pane Live Preview (`780×500`)**: inspect full code/text, high-resolution images with dimensions & file size, interactive `HEX` / `RGB` / `HSL` color swatches, and real Finder files with source-app attribution.
- **Local AI Translation & Screenshot Translate**:
  - Press **⌘T** on any text or image clip to stream AI translations inline, then hit **↩** to paste the translation straight into your active app.
  - Press **⌘⇧T** anywhere on macOS to capture a screen region and translate it on the spot — powered by your local **Antigravity (`agy`)** quota (pre-warmed streaming engine, zero idle token usage) with automatic fallback to `claude`, `codex`, or local `ollama`.
- **On-Device Apple Vision OCR**: automatically indexes multilingual text (`en` / `zh` / `ja` / `ko`) inside copied images so screenshots are full-text searchable and extractable via **⌘⌥C** or **⇧↩**.
- **Pinning & Category Filters**: pin essentials with **⌘P** (never auto-evicted, stable **⌘1–⌘9** slots) and switch categories (`All · Pinned · Text · Images · Links · Files · Colors`) with **⇥ Tab** or **⌘]** / **⌘[**.
- **Real File Copy/Paste & Smart Paste Modes**: captures real Finder file objects (`↩` pastes files into Finder/Slack/WeChat, **⇧↩** pastes plain text / POSIX paths / OCR text, **⌥↩** copies only, **⌘O** opens links or reveals files in Finder).
- **Privacy First**: auto-ignores password-manager concealed/transient entries, lets you exclude specific apps, and supports timed **Pause Recording** (`5m / 15m / 1h / indefinitely`) from the menu bar.
- **Native 4-Language UI**: localized in **English**, **简体中文**, **日本語**, and **한국어** — menu-bar only (no Dock icon), pure Swift, zero external dependencies.

## Requirements

- macOS 14 or newer (Apple Silicon)
- Xcode Command Line Tools (`xcode-select --install`) — only needed if building from source
- *(Optional, for AI Translation)* Any local AI CLI installed & signed in: `agy` (Antigravity CLI, recommended), `claude`, `codex`, or `ollama`

## Build

```sh
./build.sh
```

Compiles the Swift sources with `swiftc`, assembles `FastCut.app`, and code-signs it.

> **Tip — keep Accessibility permission across rebuilds.** Run `Assets/setup-signing.sh` once to create a stable local self-signed identity; `build.sh` will automatically sign with it so macOS preserves your Accessibility grant across builds.

## Run

```sh
open FastCut.app
```

Or move `FastCut.app` into `/Applications` and launch it there. Press **⌘⇧V** anywhere to open clipboard history, or **⌘⇧T** for Screenshot Translate.

### Permissions

- **Clipboard history, Vision OCR, and global hotkeys** require no special permissions.
- **Auto-paste** simulates `⌘V` and requires **Accessibility** (`System Settings → Privacy & Security → Accessibility → FastCut`). Without it, selecting an item still copies it to the clipboard.
- **Screenshot Translate (`⌘⇧T`)** uses macOS interactive screen capture and prompts for **Screen Recording** only when invoked.

## How it works

| File | Responsibility |
|------|----------------|
| `main.swift` | Entry point; runs as an accessory (menu-bar only) app |
| `AppDelegate.swift` | Coordinator: status-bar menu, dual hotkeys, multi-mode paste & screenshot flow |
| `ClipboardMonitor.swift` | Watches `NSPasteboard` (`file → text → image`), source apps, exclusions, pause/resume |
| `HistoryStore.swift` | Partitioned history model, backward-compatible JSON migration, two-tier `NSCache`, search index |
| `OCRService.swift` | On-device multilingual text recognition via Apple `Vision` |
| `AITranslator.swift` | Pre-warmed `agy` `stream-json` worker + `claude` / `codex` / `ollama` & Deep Vision adapters |
| `ScreenshotCapture.swift` | Interactive region capture via `/usr/sbin/screencapture` |
| `Popup.swift` | Floating `780×500` panel, CJK IME-safe keyboard handling, category & translation state |
| `Views.swift` | SwiftUI split-pane history studio + 5-tab Preferences + shortcut recorder |
| `L10n.swift` | Reactive 4-language (`en` / `zh-Hans` / `ja` / `ko`) localization |
| `Input.swift` | Multi-ID Carbon global hotkeys, `CGEvent` paste, login item, shortcut formatter |
| `Settings.swift` | User preferences persisted in `UserDefaults` |
| `UpdateChecker.swift` | Rate-limit-free GitHub release redirect checker |

History and cached images are stored locally under `~/Library/Application Support/FastCut/`.

## Uninstall

Quit from the menu bar, delete `FastCut.app`, and remove `~/Library/Application Support/FastCut/`.

## License

[MIT](LICENSE) © 2026 musk
