---
title: Architecture
tags:
  - bindcalm
  - architecture
---

# Architecture

Bindcalm is one Swift package with a logic library and a thin app on top. The library finds
shortcut claims and reasons about them; the app shows the result and owns everything that needs
a window or a user decision. [[how-it-works]] has the strategy protocol and the conflict rules
in detail; [[Modules]] lists the files.

## Components

```mermaid
flowchart TD
    subgraph App["Bindcalm (executable)"]
        main["main.swift"]
        CLI["CLI: --dump, --probe-symbols"]
        Model["AppModel"]
        Views["SwiftUI views"]
    end
    subgraph Core["BindcalmCore (library)"]
        Layout["LayoutService -> LayoutSnapshot"]
        Engine["ScanEngine"]
        Registry["StrategyRegistry.all"]
        Strategies["HotKeyDiscoveryStrategy x 18"]
        Parsers["Parsing (pure)"]
        Analyzer["ConflictAnalyzer + LayoutAnalyzer"]
        Ranking["ShortcutRanking"]
        Live["LiveCaptureController"]
        Report["DumpReport"]
    end
    main --> CLI
    main --> Model
    Model --> Views
    CLI --> Layout
    Model --> Layout
    Layout --> Engine
    Registry --> Engine
    Engine --> Strategies
    Strategies --> Parsers
    Engine -->|"findings + per-strategy results"| Analyzer
    Analyzer -->|"HotKeyGroup list"| Model
    Analyzer --> Report
    Ranking --> Views
    Live -->|"observations"| Strategies
    CLI --> Report
    Model --> Report
```

## Scan flow

1. `LayoutService.snapshot()` captures the enabled keyboard layouts on the main actor. The
   snapshot is a value type that is then passed to code running off the main actor.
2. A `DiscoveryContext` is built from the snapshot, an `OwnerResolver`, the home directory and
   the app's own bundle ID.
3. `ScanEngine.run` starts every enabled strategy from `StrategyRegistry.all` in a task group.
   Each strategy returns `DiscoveredHotKey` claims. A `DiscoveryError.permissionRequired`
   becomes the state `needsPermission`, `DiscoveryError.unavailable` becomes `unavailable`, and
   any other error becomes `failed`. A strategy that is not enabled is recorded as `disabled`.
   The engine records a count and a duration per strategy, restores registry order and removes
   duplicate claims by id.
4. `ConflictAnalyzer.groups` groups claims by `KeyCombo`, assigns a `ConflictStatus`
   (`conflict`, `layoutConflict`, `inAppDuplicate` or `none`) and, when a layout snapshot is
   given, lets `LayoutAnalyzer` add per-layout notes. Groups are sorted by status, then by combo.
5. The result goes to the UI (`AppModel.groups`) or into a `DumpReport` for JSON output.

The CLI and the app use the same path. `CLI.dump` runs it once and prints; `AppModel.rescan`
runs it in a cancellable task and publishes the result.

## Keeping the list current

Three things update the result after a full scan, all in `AppModel`:

- **Live capture.** `LiveCaptureController` records shortcut-like key presses. The two live
  strategies (`nsEventMonitor`, `cgEventTap`) expose those observations as claims with scope
  `observed`. `AppModel` re-reads them, debounced by 400 ms, and merges them with the scan
  findings. Observed claims are evidence and never a party in a conflict.
- **Frontmost app change.** On `NSWorkspace.didActivateApplicationNotification` the model
  re-reads only the activated app's menus and `MenuClaimRefresh` replaces that app's in-app
  claims. A scan generation counter stops an in-flight refresh from overwriting a newer scan.
- **Permission polling.** `Permissions.snapshot()` is polled every 2 seconds because TCC does
  not notify apps. Gaining Accessibility refreshes the frontmost app's menus once.

## Design decisions

- **One strategy per detection method.** Every method implements `HotKeyDiscoveryStrategy`, is
  registered in `StrategyRegistry.all` and does not depend on another strategy's result.
  Reasoning across methods belongs to `ConflictAnalyzer` and `LayoutAnalyzer`.
- **Fail soft.** A strategy throws `DiscoveryError` instead of crashing; one failing or
  unpermitted strategy never stops the scan.
- **Private symbols through `dlsym` only.** `PrivateSymbols` resolves undocumented symbols at
  run time and nothing links against a private framework, so a symbol that disappears in a
  later macOS release disables one feature instead of breaking launch. Private setters are
  resolved by the symbol probe but never called.
- **No implicit TCC prompts.** Status checks use preflight calls; the system prompt appears only
  from an explicit user action (`Permissions.requestAccessibility`,
  `Permissions.requestInputMonitoring`).
- **Text Input Sources on the main actor.** `LayoutService` is `@MainActor`; strategies work
  from the captured `LayoutSnapshot`.
- **Live capture never records typing.** Only presses with ⌘, ⌃ or ⌥, and F-keys, are kept.
- **Pure parsers.** The code under `Parsing/` works on strings and property-list objects, so it
  is covered by unit tests without touching disk. Strategies only locate the input.
- **Swift 5 language mode on a Swift 6 toolchain.** `Package.swift` states the reason: the
  Accessibility, Carbon and CGEvent C APIs are not annotated for strict concurrency.
- **Stable method ids.** `DiscoveryMethod` raw values are persisted in user defaults and written
  to exported reports.
- **Custom split layout.** The window is built from a toolbar, a sidebar and a detail pane
  rather than `NavigationSplitView`; [PLAN.md](../PLAN.md) gives pixel fidelity to the design
  as the reason. Colors come from `Theme.swift` and controls from `Components.swift`; views use
  no color literals.

## Who wins a conflict

`ShortcutRanking` maps each method to the layer where it hooks the keyboard (`HookLayer`): HID
remapper, event tap, symbolic hotkey, Carbon hotkey, frontmost menu, or unknown. The enabled
claim on the earliest layer is the likely winner, and several owners on that layer are a tie.
The detail panel shows the winner with the layer's explanation. The mapping of tools to layers
is described in [[how-it-works#Scope and what counts as a conflict]].
