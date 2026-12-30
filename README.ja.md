# FastCut

[English](README.md) · [简体中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md)

[![Release](https://img.shields.io/github/v/release/7757/FastCut?color=ff8a2b&label=release)](https://github.com/7757/FastCut/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/7757/FastCut/total?color=ff8a2b&label=downloads)](https://github.com/7757/FastCut/releases)
[![License](https://img.shields.io/github/license/7757/FastCut?color=ff8a2b)](LICENSE)

稲妻のように速いネイティブ **macOS クリップボード・ワークスペース** — Raycast 風の 2 ペイン・ライブプレビュー、オンデバイス Apple Vision OCR 検索、そしてローカル AI エージェント CLI（`Antigravity agy` / `Claude` / `Codex` / `Ollama`）を活用した **AI 翻訳 & スクリーンショット翻訳** を搭載。サードパーティ依存ゼロ。

**🌐 [ウェブサイト](https://7757.github.io/FastCut/) · ⬇️ [ダウンロード](https://github.com/7757/FastCut/releases/latest)**

![FastCut クリップボードのポップアップ](docs/popup.png)

## ⚡ インストール

**ワンライナーでインストール** — 最新版をダウンロードして `/Applications` に配置し、起動します:

```sh
curl -fsSL https://7757.github.io/FastCut/install.sh | bash
```

**Homebrew:**

```sh
brew install --cask 7757/fastcut/fastcut
```

**手動** — [Releases](https://github.com/7757/FastCut/releases/latest) から最新の `.app` を入手し、`/Applications` へ移動、初回起動は **右クリック → 開く**（自己署名・未公証のため）。

## ✨ FastCut 2.0 の主な機能

- **2 ペイン・ライブプレビュー (`780×500`)**: 長文テキストやコード全文、高解像度画像（解像度・容量表示）、クリックでコピーできる `HEX / RGB / HSL` カラーカード、Finder ファイルの状態とコピー元アプリを即座に確認。
- **ローカル AI 翻訳 & スクリーンショット翻訳**:
  - 任意のテキストや画像で **⌘T** を押すとその場でストリーミング翻訳、**↩** で直前のアプリへ翻訳文を直接貼り付け。
  - どこでも **⌘⇧T** で画面を範囲選択して即座に**スクリーンショット翻訳** — ローカルの **Antigravity (`agy`)** クォータを直接利用（待機時トークン消費ゼロ、約 1.5 秒で翻訳完了）し、`claude`・`codex`・`ollama` への自動フォールバックにも対応。
- **Apple Vision 画像 OCR**: 画像やスクショ内の日・英・中・韓テキストを自動インデックス化。画像内の文字で検索したり、**⌘⌥C** / **⇧↩** でテキストだけ抽出可能。
- **ピン留め & カテゴリフィルター**: **⌘P** でよく使う項目を固定（自動削除なし、固定された **⌘1–⌘9** バッジ表示）。**⇥ Tab** または **⌘]** / **⌘[** で 7 つのカテゴリを瞬時に切り替え。
- **実ファイルのコピー＆ペースト**: Finder のファイル参照をそのまま保持（`↩` で実ファイル貼付、**⇧↩** でプレーンテキスト/パス/OCR 貼付、**⌥↩** でコピーのみ、**⌘O** でリンクを開く / Finder で表示）。
- **プライバシー & 日本語 UI 完全対応**: パスワード管理アプリの機密項目を自動無視、**除外アプリ設定**やメニューバーからの**記録一時停止**に対応。日本語 IME 変換も邪魔しません。

## 動作環境

- macOS 14 以降（Apple Silicon）
- Xcode Command Line Tools（ソースからビルドする場合のみ）
- *（任意・AI 翻訳用）* ローカル AI CLI（`agy` 推奨、`claude`、`codex`、または `ollama`）

## ビルド & 実行

```sh
./build.sh
open FastCut.app
```

### 権限

- **クリップボード履歴・Vision OCR・ホットキー**は権限不要です。
- **自動貼り付け**には**アクセシビリティ**権限（システム設定 → プライバシーとセキュリティ → アクセシビリティ → **FastCut**）が必要です。
- **スクリーンショット翻訳 (`⌘⇧T`)** は初回実行時のみ**画面収録**の許可を求めます。

## ライセンス

[MIT](LICENSE) © 2026 musk
