---
title: Modules
tags:
  - bindcalm
  - module
---

# Modules

`Package.swift` defines three targets. The source folders inside `BindcalmCore` are described
separately because each has one job. See [[Architecture]] for how they work together.

| Target | Kind | Path | Depends on |
| --- | --- | --- | --- |
| `BindcalmCore` | library | [Sources/BindcalmCore](../Sources/BindcalmCore) | AppKit, Carbon, ApplicationServices |
| `Bindcalm` | executable | [Sources/Bindcalm](../Sources/Bindcalm) | `BindcalmCore`, SwiftUI |
| `BindcalmCoreTests` | test | [Tests/BindcalmCoreTests](../Tests/BindcalmCoreTests) | `BindcalmCore`, XCTest |

## BindcalmCore

All detection and analysis logic. It has no UI code. The library product is also linked by the
app target of the XcodeGen project in [xcode/project.yml](../xcode/project.yml).

### Model

[Sources/BindcalmCore/Model](../Sources/BindcalmCore/Model)

- `KeyCombo.swift`: `ModifierSet` (one option set with converters for Carbon masks, Cocoa flags
  and Accessibility menu modifiers), `KeyCombo` (virtual key code plus modifiers, with a display
  string such as `⌘⇧K`) and the `KeyCodes` table.
- `DiscoveredHotKey.swift`: `DiscoveryMethod` (the id of each strategy), `Confidence`
  (`reliable`, `partial`, `heuristic`), `HotKeyScope` (`global`, `inApp`, `observed`),
  `HotKeyOwner` and `DiscoveredHotKey`, one shortcut claim found by one strategy.

### Strategies

[Sources/BindcalmCore/Strategies](../Sources/BindcalmCore/Strategies)

- `HotKeyDiscoveryStrategy.swift`: the `HotKeyDiscoveryStrategy` protocol, `DiscoveryContext`,
  `DiscoveryError` and `StrategyRegistry`, whose `all` array is the list of registered
  strategies.
- One file per method: `SymbolicHotKeysPlistStrategy`, `SkyLightSymbolicStrategy`,
  `SystemKeysStrategy`, `UserKeyEquivalentsStrategy`, `ServicesStrategy`,
  `PreferencesScanStrategy` (registered twice: user preferences, and sandbox containers, which
  is off by default), `AccessibilityMenuStrategy` and `CarbonProbeStrategy`.
- `ConfigFileStrategies.swift`: `KarabinerStrategy`, `SkhdStrategy`, `HammerspoonStrategy`,
  `BetterTouchToolStrategy`, `KeyboardMaestroStrategy`, `AlfredStrategy` and `RaycastStrategy`.
  Each locates the tool's file under the home directory and hands it to a parser.
- `AccessibilityMenuStrategy.swift` also holds `MenuClaimRefresh`, which replaces one app's
  in-app menu claims after the frontmost app changes.

What each method reads and its limits are in [[detection-methods]].

### Parsing

[Sources/BindcalmCore/Parsing](../Sources/BindcalmCore/Parsing)

Pure functions that turn stored data into shortcuts.

- `KeyEquivalentParser`: the textual and character shortcut notations macOS uses.
- `SymbolicHotKeysParser`: entries of the symbolic hotkeys table.
- `ServicesParser`: `NSServices` defaults and `NSServicesStatus` entries.
- `ShortcutFormatDetector`: shortcut-library formats found in preference files.
- `KarabinerParser`, `SkhdParser`, `HammerspoonParser`, `BetterTouchToolParser`,
  `KeyboardMaestroParser`, `AlfredParser`, `RaycastParser`: one per third-party tool, each
  producing `ParsedConfigHotKey` values.
- `ConfigFiles.swift`: `ParsedConfigHotKey` and shared file, JSON and plist helpers.

### Scan

[Sources/BindcalmCore/Scan](../Sources/BindcalmCore/Scan)

- `ScanEngine.swift`: `ScanEngine.run(strategies:enabled:context:)` runs the enabled strategies
  concurrently and returns a `ScanOutcome` (findings, a `StrategyRunResult` per strategy and the
  layout snapshot).
- `DumpReport.swift`: the `Codable` report written by `--dump` and by the app's JSON export.

### Analysis

[Sources/BindcalmCore/Analysis](../Sources/BindcalmCore/Analysis)

- `ConflictAnalyzer.swift`: `ConflictAnalyzer.status(of:)` and `groups(from:layouts:)`, plus
  `ConflictStatus`, `HotKeyGroup` and `LayoutNote`.
- `LayoutAnalyzer.swift`: flags character-defined shortcuts that land on a globally owned key in
  another enabled layout.
- `ShortcutRanking.swift`: `HookLayer`, `ShortcutWinner` and `ShortcutRanking.winner(in:)`.

### Layout

[Sources/BindcalmCore/Layout](../Sources/BindcalmCore/Layout)

- `LayoutService.swift`: main-actor capture of the enabled keyboard layouts through Text Input
  Sources.
- `LayoutSnapshot.swift`: the value type that carries the captured layouts to the rest of the
  scan.

### Live

[Sources/BindcalmCore/Live/LiveCapture.swift](../Sources/BindcalmCore/Live/LiveCapture.swift)

`LiveCaptureController` (record mode: a listen-only `CGEvent` tap plus global and local
`NSEvent` monitors), `LiveObservation` with its verdict, `LiveObservationStore` and the two
live strategies `NSEventMonitorStrategy` and `CGEventTapStrategy`.

### System

[Sources/BindcalmCore/System](../Sources/BindcalmCore/System)

- `Permissions.swift`: Accessibility, Input Monitoring and secure-input status, the explicit
  request calls and links to the System Settings panes.
- `PrivateSymbols.swift`: run-time lookup of undocumented symbols and the symbol probe.
- `OwnerResolver.swift`: resolves bundle IDs to names and paths through LaunchServices, with a
  cache.
- `InstalledApps.swift`: enumerates application bundles in the standard locations.

## Bindcalm

The executable: the SwiftUI app and the headless CLI.

- `main.swift`: entry point. `--dump`, `--probe-symbols` or `--help` selects the CLI; anything
  else starts the app.
- `CLI.swift`: the headless modes described in [[Usage#Headless CLI]].
- `BindcalmApp.swift`: the `App` scene, menu commands and the appearance override.
- `AppModel.swift`: the observable state. It runs scans, merges live findings, refreshes menus
  when the frontmost app changes, polls permissions, filters groups and exports JSON.
- `ContentView.swift`: the window layout with toolbar, sidebar, group rows, footer and
  permission bar.
- `DetailView.swift`: the detail pane for the selected combo, with one card per owner.
- `MethodsView.swift`, `LiveCaptureView.swift`, `DiagnosticsView.swift`: the detection methods
  popover and the two sheets.
- `Theme.swift`: design tokens as dynamic light and dark colors, and `AppearanceMode`.
- `Components.swift`: shared controls and `EmptyStateView`.
- `Labels.swift`: display strings for core enums.
- `PreviewFixtures.swift`: fixture states selected with `BINDCALM_PREVIEW`, used for design
  review and screenshots.

The visual specification the views follow is in [[DESIGN-FOR-AGENTS]] and [[STYLE-GUIDE]].

## BindcalmCoreTests

XCTest suites for the pure logic.

| File | Covers |
| --- | --- |
| `KeyComboTests.swift` | Modifier conversions and combo display |
| `ParserTests.swift` | Key-equivalent, menu glyph, hotkey-string, symbolic hotkey and Services parsing; the tiling-item filter |
| `FormatDetectorTests.swift` | Shortcut-library formats in preference data |
| `ConfigFileParserTests.swift` | The seven third-party config parsers |
| `MalformedConfigTests.swift` | Malformed values in third-party configs are skipped |
| `ConflictAnalyzerTests.swift` | Conflict rules, grouping and layout conflicts |
| `ShortcutRankingTests.swift` | Hook-layer ranking and ties |
| `MenuClaimRefreshTests.swift` | Replacing one app's menu claims |

## Other folders

- [Resources](../Resources): `Info.plist` and the Icon Composer app icon.
- [scripts/bundle.sh](../scripts/bundle.sh): builds `dist/Bindcalm.app`, see [[Build]].
- [xcode](../xcode): the XcodeGen spec and export options for the release build.
- [design](../design): the design package (tokens, logo, specifications).
