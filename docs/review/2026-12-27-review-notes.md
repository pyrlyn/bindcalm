---
title: Review notes (Dec 27)
tags:
  - bindcalm
  - reference
---

# Review notes (Dec 27)

Third review pass over `main` at `36f9cf6`. Covered: all of `BindcalmCore` (parsers, model, analysis,
scan engine, live capture) and the CLI. Bugs found in the same pass are fixed in a separate pull request
(Hammerspoon comment stripping, Karabiner `*_gui` modifiers). These notes are not bugs.

## Parsing

- `Sources/BindcalmCore/Parsing/HammerspoonParser.swift` (message regex): the message group is
  `(['"])(.*?)\4`, so a message with an escaped quote (`"Say \"hi\""`) is cut at the backslash. Only the
  action label is affected. Suggest matching `(?:\\.|[^\\])*?` inside the quotes.
- `Sources/BindcalmCore/Parsing/KeyEquivalentParser.swift` `parseHotKeyString`: `-` and `+` are always
  separators, so `cmd+-`, `ctrl+=`-style strings that use `+`/`-` as the key itself (`cmd++`, `⌘-`)
  return nil. Quiet by design, but worth a test that pins the behaviour, or a rule "a trailing separator
  is the key".
- `Sources/BindcalmCore/Parsing/KarabinerParser.swift` `keyCodes`: `non_us_pound` maps to 10 (ISO §).
  On ISO keyboards Karabiner's `non_us_backslash` is the § key and `non_us_pound` sits by Return
  (kVK_ANSI_Backslash, 42, on Apple ISO boards). Worth checking against a real ISO keyboard before relying
  on it; `non_us_backslash` is not mapped at all.
- `Sources/BindcalmCore/Parsing/ConfigFiles.swift` `int(_:)`: `Double(Int.max)` rounds up to 2^63, so the
  value 2^63 passes the range guard and `intValue` is then undefined for it. Compare with `< 0x1p63`.

## CLI

- `Sources/Bindcalm/CLI.swift` `dump`: `--methods` silently drops unknown ids, so a typo runs zero
  strategies and prints an empty report with exit code 0. Suggest printing the unknown ids to stderr and
  exiting non-zero.

## Tests

- `LiveCaptureController.record` is the only place that enforces "never record plain typing", and it has
  no test. The filter (`isShortcutLike || isFunctionKey`, modifier keys skipped) could be pulled into a
  pure `static func shouldRecord(keyCode:flags:)` and covered in `BindcalmCoreTests`.
- `ScanEngine.run` (fail-soft per strategy, de-duplication by finding id, result ordering) has no test;
  a fake strategy that throws each `DiscoveryError` case would pin it.
