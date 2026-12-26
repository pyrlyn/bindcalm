---
title: Overview
tags:
  - bindcalm
  - overview
---

# Overview

Bindcalm is a macOS app that finds keyboard shortcut conflicts between apps. It reads shortcuts
from every source it can reach, groups the claims by physical key combination (virtual key code
plus modifiers) and marks the combinations where one owner prevents another from receiving the
key press.

It is for people who run several hotkey tools and launchers side by side and want to know why a
shortcut does nothing, or which app takes it.

## What it reads

Each source is an independent detection method. The full list, with limitations, is in
[[detection-methods]].

- System symbolic hotkeys, from the preferences plist and from the WindowServer.
- The fn/Globe key action and Caps Lock input switching.
- Custom App Shortcuts (`NSUserKeyEquivalents`) and Services.
- Menu bars of running apps, through the Accessibility API.
- Preference files of other apps, matched against known shortcut-library formats.
- Config files of Karabiner-Elements, skhd, Hammerspoon, BetterTouchTool, Keyboard Maestro,
  Alfred and Raycast.
- A Carbon hotkey probe and live key capture (record mode).

## Current state

The repository holds a working Swift package: the `BindcalmCore` library, the `Bindcalm`
executable (SwiftUI app plus a headless CLI) and unit tests. Implemented today:

- Eighteen detection strategies, each with its own toggle.
- Conflict analysis, keyboard-layout analysis and a "which shortcut wins" ranking by hook layer.
- The v3 "minimal glass" SwiftUI interface in light and dark, with search, filters, a detail
  panel, live capture, diagnostics and JSON export.
- Automatic refresh of the frontmost app's menu shortcuts when the active app changes.
- Headless `--dump` and `--probe-symbols` modes.
- `scripts/bundle.sh`, which wraps the SwiftPM binary into a signed `dist/Bindcalm.app`.

Open and planned, according to the plan files:

- [PLAN.md](../PLAN.md) task T1 is still open: verifying the GUI flows with Accessibility and
  Input Monitoring granted to the bundled app.
- [ideas.md](../ideas.md) lists unapproved ideas, such as IOHIDManager capture, a menu-bar
  mode, reading the Shortcuts database, scanning status-bar extras and a Markdown export.
- [roadmap.md](../roadmap.md) has no approved items beyond the plan.

> [!note]
> [AGENTS.md](../AGENTS.md) and [xcode/project.yml](../xcode/project.yml) describe a release
> build through an XcodeGen project and a `release.yml` workflow. The XcodeGen spec is in the
> repository; the workflow file is not. The workflows that exist are described in
> [[Build#Continuous integration]].

## Platform and dependencies

- macOS 14 or later, Apple Silicon (`scripts/bundle.sh` and the XcodeGen spec build `arm64`).
- Swift 6 toolchain, with the package in Swift 5 language mode.
- Apple frameworks only: AppKit, SwiftUI, Carbon, ApplicationServices, CoreGraphics. There are
  no package dependencies, and no dependency on other pyrlyn projects in the source tree.
- The app is not sandboxed, because it reads other apps' preferences and walks their menus.

## License

GPLv3, or a commercial license described in [PRICING.md](../PRICING.md).
