---
title: Usage
tags:
  - bindcalm
  - guide
---

# Usage

There is no packaged download described in the repository; build the app from source as in
[[Build]]. The same executable is the app and the headless CLI.

## The app

Start `dist/Bindcalm.app`, or run the SwiftPM binary directly. A scan starts on launch.

- **Sidebar.** One row per key combination, conflicts first. It has a search field (combo, app
  name, bundle ID or action), a "Conflicts only" switch, and method and app filters. The footer
  shows the permission status, a link to the detection methods popover and a link to
  diagnostics.
- **Detail pane.** For the selected combination: its status, the likely winner of a conflict,
  the methods that found it, the character it produces in each layout, layout notes, one card
  per owner and live observations.
- **Detection methods.** Each method has its own toggle and the choice is saved. All methods are
  on by default except `sandboxPreferences`.
- **Live capture.** Record mode shows, for each shortcut-like press, whether it reached an app
  or was probably taken by a global shortcut. See
  [[detection-methods#10–11. Live capture]].
- **Diagnostics.** Permissions, layouts, the private symbol probe and the result of each
  strategy.

Menu commands:

| Command | Shortcut |
| --- | --- |
| Rescan | ⌘R |
| Export JSON… | ⇧⌘E |
| Detection Methods… | ⇧⌘M |
| Live Capture… | ⇧⌘L |
| Diagnostics… | ⇧⌘D |
| Appearance (System, Light, Dark) | in the View menu |

Export JSON… saves the same report the CLI prints, with the default name
`bindcalm-report.json`.

What the statuses mean and how conflicts are decided is in [[how-it-works]].

## Permissions

| Permission | Used by | Requested |
| --- | --- | --- |
| Accessibility | Menu scanning, the global `NSEvent` monitor | Only when the user asks for it in the app |
| Input Monitoring | The `CGEvent` tap in live capture | Only when the user asks for it in the app |

A method that lacks its permission is reported with the state `needsPermission` and the rest of
the scan continues.
The status is polled every 2 seconds, and the permission bar opens the matching System Settings
pane. While secure input is active (a password field, or Terminal's "Secure Keyboard Entry"),
live capture receives nothing and the app warns about it.

> [!note]
> When the binary is run from a terminal, macOS attributes it to the terminal app, so the CLI
> uses the terminal's grants. The bundled app has its own identity and starts with none.

## Headless CLI

```
Usage: Bindcalm [--dump [--summary] [--methods id,id] [--all-methods]] [--probe-symbols]
```

| Flag | Effect |
| --- | --- |
| `--dump` | Run the enabled strategies once and print a JSON report to stdout |
| `--summary` | With `--dump`: print a short readable summary instead of JSON |
| `--methods id,id` | Comma-separated strategy ids to run; the default is the app's default set. An unknown id is reported on stderr, nothing runs and the exit code is 1 |
| `--all-methods` | Run every strategy, including ones that are off by default |
| `--probe-symbols` | Print which private or undocumented symbols resolve through `dlsym` |
| `--help` | Print the usage text and the list of strategy ids |

Examples from the README:

```sh
.build/debug/Bindcalm --dump
.build/debug/Bindcalm --dump --summary
.build/debug/Bindcalm --dump --methods symbolicHotKeys,accessibilityMenus
.build/debug/Bindcalm --dump --all-methods
.build/debug/Bindcalm --probe-symbols
```

Strategy ids: `symbolicHotKeys`, `skyLightSymbolic`, `carbonProbe`, `userKeyEquivalents`,
`preferencesScan`, `sandboxPreferences`, `services`, `karabiner`, `skhd`, `hammerspoon`,
`betterTouchTool`, `keyboardMaestro`, `alfred`, `raycast`, `accessibilityMenus`, `systemKeys`,
`nsEventMonitor`, `cgEventTap`.

### JSON report

The top-level keys of the report (`DumpReport`):

| Key | Content |
| --- | --- |
| `generatedAt` | ISO 8601 timestamp |
| `osVersion` | Operating system version string |
| `permissions` | `accessibility`, `inputMonitoring`, `secureInput` |
| `strategies` | Per strategy: `method`, `displayName`, `state`, `count`, `message`, `durationMs` |
| `layouts` | Enabled keyboard layouts: `id`, `name`, `isCurrent`, `isASCIICapable` |
| `perDocumentInputSource` | Whether per-document input source switching is on, when known |
| `privateSymbols` | Symbol probe results |
| `groups` | Per combo: `combo`, `status`, `owners`, `methods`, `layoutNotes` |
| `findings` | Every claim, sorted by combo and method |

A strategy `state` is one of `ok`, `disabled`, `needsPermission`, `unavailable` or `failed`.

## Using the library

`BindcalmCore` is a library product. The conflict rules can be called directly, as the tests in
[ConflictAnalyzerTests.swift](../Tests/BindcalmCoreTests/ConflictAnalyzerTests.swift) do:

```swift
import BindcalmCore

let cmdSpace = KeyCombo(keyCode: 49, modifiers: [.command])
let raycast = HotKeyOwner(name: "Raycast", bundleID: "com.raycast.macos")

let claims = [
    DiscoveredHotKey(combo: cmdSpace, owner: .macOS, method: .symbolicHotKeys,
                     confidence: .reliable, scope: .global, source: "example"),
    DiscoveredHotKey(combo: cmdSpace, owner: raycast, method: .preferencesScan,
                     confidence: .reliable, scope: .global, source: "example"),
]
ConflictAnalyzer.status(of: claims)   // .conflict
```

A full scan follows the path the CLI uses (on the main actor, inside an async context):

```swift
let context = DiscoveryContext(layouts: LayoutService.snapshot())
let outcome = await ScanEngine.run(enabled: StrategyRegistry.defaultEnabled, context: context)
let groups = ConflictAnalyzer.groups(from: outcome.findings, layouts: outcome.layouts)
```

## Preview mode

For design review and screenshots the app can show fixtures instead of a real scan. Set
`BINDCALM_PREVIEW` to one of: `main`, `nothing-selected`, `no-conflicts`, `no-results`,
`scanning`, `permission`, `scan-failed`, `methods`, `capture-off`, `capture-waiting`,
`capture-log`, `diagnostics`. The screens these states correspond to are specified in
[[APP-SCREENS]].
