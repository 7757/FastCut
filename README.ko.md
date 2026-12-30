# FastCut

[English](README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · **한국어**

[![Release](https://img.shields.io/github/v/release/7757/FastCut?color=ff8a2b&label=release)](https://github.com/7757/FastCut/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/7757/FastCut/total?color=ff8a2b&label=downloads)](https://github.com/7757/FastCut/releases)
[![License](https://img.shields.io/github/license/7757/FastCut?color=ff8a2b)](LICENSE)

번개처럼 빠른 네이티브 **macOS 클립보드 워크스페이스** — Raycast 스타일의 2단 분할 실시간 미리보기, 온디바이스 Apple Vision OCR 이미지 텍스트 검색, 그리고 로컬 AI 에이전트 CLI(`Antigravity agy`, `Claude`, `Codex`, `Ollama`)를 활용한 **AI 번역 및 전역 스크린샷 번역**을 제공합니다. 서드파티 의존성 제로.

**🌐 [웹사이트](https://7757.github.io/FastCut/) · ⬇️ [다운로드](https://github.com/7757/FastCut/releases/latest)**

![FastCut 클립보드 팝업](docs/popup.png)

## ⚡ 설치

**한 줄 설치** — 최신 릴리스를 내려받아 `/Applications`에 설치하고 실행합니다:

```sh
curl -fsSL https://7757.github.io/FastCut/install.sh | bash
```

**Homebrew:**

```sh
brew install --cask 7757/fastcut/fastcut
```

**수동 설치** — [Releases](https://github.com/7757/FastCut/releases/latest)에서 최신 `.app`을 받아 `/Applications`로 옮기고, 처음 실행 시 **오른쪽 클릭 → 열기**(자체 서명, 공증 안 됨).

## ✨ FastCut 2.0 주요 기능

- **2단 분할 실시간 미리보기 (`780×500`)**: 긴 텍스트/코드 전문, 고해상도 이미지(해상도·용량 표시), 클릭하여 복사하는 `HEX / RGB / HSL` 색상 카드, 실제 Finder 파일 상태 및 출처 앱 아이콘 확인.
- **로컬 AI 번역 & 전역 스크린샷 번역**:
  - 텍스트나 이미지 항목에서 **⌘T**를 눌러 실시간 스트리밍 번역 후 **↩**로 방금 쓰던 앱에 번역문을 바로 붙여넣기.
  - 어디서든 **⌘⇧T**로 화면 영역을 선택해 즉시 **스크린샷 번역** — 로컬 **Antigravity (`agy`)** 할당량을 그대로 활용(대기 시 토큰 소모 0, 약 1.5초 응답)하며 `claude`, `codex`, `ollama` 자동 폴백 지원.
- **온디바이스 Apple Vision OCR**: 이미지와 스크린샷 속 한/영/중/일 텍스트를 자동 색인하여 검색어로 이미지를 찾고 **⌘⌥C** / **⇧↩**로 텍스트만 추출 가능.
- **상단 고정 & 7가지 카테고리 필터**: **⌘P**로 자주 쓰는 항목 고정(영구 보관, 고정된 **⌘1–⌘9** 배지 표시), **⇥ Tab** 또는 **⌘]** / **⌘[**로 카테고리 즉시 전환.
- **실제 파일 복사/붙여넣기 & 다중 붙여넣기 모드**: Finder 실제 파일 객체 보존(`↩` 실제 파일 붙여넣기, **⇧↩** 서식 없는 텍스트/파일 경로/OCR 텍스트, **⌥↩** 복사만, **⌘O** 링크 열기 또는 Finder에서 보기).
- **강력한 개인정보 보호 & 한국어 네이티브 UI**: 비밀번호 관리자 민감 항목 자동 무시, **제외 앱 목록**, 메뉴 막대 **기록 일시정지**, 한글 입력기(IME) 조합 완벽 호환.

## 요구 사항

- macOS 14 이상 (Apple Silicon)
- Xcode Command Line Tools (소스에서 빌드할 때만 필요)
- *(선택, AI 번역용)* 로컬 AI CLI 설치 (`agy` 권장, `claude`, `codex` 또는 `ollama`)

## 빌드 및 실행

```sh
./build.sh
open FastCut.app
```

### 권한 안내

- **클립보드 기록, Vision OCR, 전역 단축키**는 별도 권한이 필요 없습니다.
- **자동 붙여넣기**는 **손쉬운 사용** 권한(시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용 → **FastCut**)이 필요합니다.
- **스크린샷 번역 (`⌘⇧T`)**은 처음 실행할 때만 **화면 기록** 권한을 요청합니다.

## 라이선스

[MIT](LICENSE) © 2026 musk
