# FastCut

[English](README.md) · **简体中文** · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Release](https://img.shields.io/github/v/release/7757/FastCut?color=ff8a2b&label=release)](https://github.com/7757/FastCut/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/7757/FastCut/total?color=ff8a2b&label=downloads)](https://github.com/7757/FastCut/releases)
[![License](https://img.shields.io/github/license/7757/FastCut?color=ff8a2b)](LICENSE)

一款原生、轻量的 **macOS 智能剪贴板工作台** —— 融合 Raycast 风格双栏实时预览、系统级 Apple Vision 图片 OCR 搜索，以及复用你本机智能体额度（`Antigravity agy` / `Claude` / `Codex` / `Ollama`）的 **AI 翻译与全局截图翻译**。纯 Swift 打造，零第三方依赖。

**🌐 [官网](https://7757.github.io/FastCut/) · ⬇️ [下载](https://github.com/7757/FastCut/releases/latest)**

![FastCut 剪贴板弹窗](docs/popup.png)

## ⚡ 安装

**一行命令安装** —— 自动下载最新版、装入 `/应用程序` 并启动:

```sh
curl -fsSL https://7757.github.io/FastCut/install.sh | bash
```

**Homebrew:**

```sh
brew install --cask 7757/fastcut/fastcut
```

**手动安装** —— 从 [Releases](https://github.com/7757/FastCut/releases/latest) 下载最新 `.app`，拖入 `/应用程序`，首次打开请 **右键 → 打开**（应用为自签名，未经过公证）。

**从源码构建** —— 见下方 [构建](#构建)。

## ✨ FastCut 2.0 核心功能

- **双栏毛玻璃实时预览 (`780×500`)**：左侧极速列表 + 右侧高清大图、完整长文本/代码全文、`HEX / RGB / HSL` 颜色卡片一键复制、真实文件状态与来源应用图标。
- **本地智能体 AI 翻译 & 全局截图翻译**：
  - 在任意文本或图片记录上按 **⌘T** 即可流式翻译，按 **↩** 直接将译文粘回刚才的应用。
  - 在任意界面按 **⌘⇧T** 框选屏幕即可**截图识字翻译** —— 直接复用本机 **Antigravity (`agy`)** 智能体额度（后台预热流式管道，空闲零 Token 消耗，~1.5 秒出译文），并自动兼容 `claude`、`codex` 与本地 `ollama`，复杂图片还支持多模态精准识图兜底。
- **原生 Apple Vision 图片 OCR**：复制图片或截图后自动离线识别中/英/日/韩文字，**可直接用关键词搜出截图内容**，或按 **⌘⌥C** / **⇧↩** 一键提取图中文字。
- **置顶收藏 & 七大分类筛选**：按 **⌘P** 置顶常用内容（永不自动淘汰，固定 **⌘1–⌘9** 行内快贴槽位）；按 **⇥ Tab** 或 **⌘]** / **⌘[** 极速切换 `全部 · 收藏 · 文本 · 图片 · 链接 · 文件 · 颜色`。
- **真实文件复制粘贴 & 多模式动作**：完整保留 Finder 真实文件引用（`↩` 粘贴真实文件到微信/飞书/Slack/访达，**⇧↩** 粘贴纯文本/文件路径/OCR 文字，**⌥↩** 仅复制，**⌘O** 打开链接或在访达中定位）。
- **隐私全副武装**：自动忽略密码管理器敏感内容、支持自定义**忽略应用列表**，菜单栏一键**暂停记录**（5 分钟 / 15 分钟 / 1 小时 / 手动恢复）。
- **原生四语界面 & CJK 输入法友好**：完整支持 **简体中文 / English / 日本語 / 한국어**，完美兼容中文拼音/日韩输入法候选词确认，常驻菜单栏（无 Dock 图标）。

## 系统要求

- macOS 14 或更高（Apple Silicon）
- Xcode 命令行工具（`xcode-select --install`，仅从源码编译时需要）
- *（可选，用于 AI 翻译）* 本机已安装任一智能体 CLI：`agy`（Antigravity CLI，推荐）、`claude`、`codex` 或 `ollama`

## 构建

```sh
./build.sh
```

用 `swiftc` 编译纯 Swift 源码，组装出 `FastCut.app` 并完成代码签名。

> **小贴士 —— 让辅助功能授权在重新编译后不失效。** 运行一次 `Assets/setup-signing.sh` 生成本机稳定的自签名证书，`build.sh` 会自动用它签名，重新编译后无需重复开启辅助功能权限。

## 运行

```sh
open FastCut.app
```

或将 `FastCut.app` 拖进 `/应用程序` 启动。在任意界面按 **⌘⇧V** 唤起剪贴板历史，按 **⌘⇧T** 启动截图翻译。

### 权限说明

- **读取剪贴板、Vision 图片 OCR 与全局快捷键**无需任何额外权限。
- **自动回贴**通过模拟 `⌘V` 实现，需要**辅助功能**权限（系统设置 → 隐私与安全性 → 辅助功能 → 打开 **FastCut**）；未授权时选中条目会自动复制到剪贴板。
- **截图识字翻译 (`⌘⇧T`)** 调用系统交互式截屏，首次触发时按系统提示授权**屏幕录制**即可。

## 卸载

从菜单栏退出，删除 `FastCut.app`，并移除 `~/Library/Application Support/FastCut/`。

## 许可证

[MIT](LICENSE) © 2026 musk
