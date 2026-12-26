# Agent instructions

If an `AGENTS.md` or `CLAUDE.md` exists higher in the directory tree, follow it too; on conflict, ask
the creator.

## Project

Bindcalm — macOS app that detects keyboard shortcut conflicts. Swift package:
`BindcalmCore` (logic), `Bindcalm` (SwiftUI app + CLI), `BindcalmCoreTests`.

## Rules

- Language: code, comments, docs and commit messages in English. **The UI is in English too** (design v3). Visuals come from `Theme.swift` and the components in `Components.swift`: no colour literals in views.
- Apple frameworks only; no third-party dependencies.
- Every detection method is its own `HotKeyDiscoveryStrategy` in
  `Sources/BindcalmCore/Strategies/`, registered in `StrategyRegistry.all`, independent of other
  strategies. Cross-method reasoning belongs in `ConflictAnalyzer` / `LayoutAnalyzer`.
- Strategies must fail soft: throw `DiscoveryError.permissionRequired` / `.unavailable`, never crash
  the scan. Private symbols are resolved with `dlsym` only; never call private setters.
- Never trigger TCC prompts implicitly — only from an explicit user action.
- Text Input Sources (TIS) calls run on the main actor only.
- Live capture must never record plain typing (only ⌘/⌃/⌥ combos and F-keys).
- Keep pure logic testable and covered by `swift test`.

## Verify

```sh
swift build && swift build -c release && swift test
scripts/bundle.sh && open dist/Bindcalm.app
.build/debug/Bindcalm --dump --summary
```

## Files

`PLAN.md` (active tasks + implementation plan), `todo.md`, `done.md`, `roadmap.md`, `ideas.md`,
`toolchain.md`, `README.md`.

UI design: see `design/DESIGN-FOR-AGENTS.md` (glass style, tokens, states, themes).

## Documentation

Docs and specs are kept in Obsidian format. The repository root is the vault (`.obsidian/`);
notes live in `docs/` and start from `docs/Home.md`.

- Every note starts with YAML frontmatter: `title` and `tags` (the repository name plus the note
  type: `moc`, `overview`, `architecture`, `module`, `guide`, `reference`, `spec`, `research` or
  `adr`).
- Link notes with wiki-links (`[[Note]]`, `[[Note#Heading]]`, `[[Note|text]]`) and embed with
  `![[file]]`. Use Markdown links only for URLs and for source files and folders.
- Every new note is linked from `docs/Home.md` or from a note it links to. No orphan notes and no
  broken wiki-links.
- `README.md`, `AGENTS.md`, `CONTRIBUTING.md`, the changelog and the plan files stay plain GitHub
  Markdown.
- A change that alters behavior a note describes updates that note in the same pull request.

## Releasing

Releases go through pyrlyn/ci `release-apple-desktop.yml`, called by `.github/workflows/release.yml`
(dispatch-only, `version` input, `dry-run` first). The app is built from `xcode/project.yml`
(XcodeGen; `Bindcalm.xcodeproj` is generated, not committed) and every release is a prerelease
(Release configuration, Developer ID signed and notarised). Org secrets, by name: `MACOS_CERTIFICATE`,
`MACOS_CERTIFICATE_PWD`, `APPSTORE_CONNECT_KEY` (.p8), `APPSTORE_CONNECT_KEY_ID`,
`APPSTORE_CONNECT_ISSUER_ID`. Day-to-day builds stay on SwiftPM (`scripts/bundle.sh`).

## CI workflows

`.github/workflows/*.yml` are generated from the CUE package in `ci/cue`, which takes the shared
rules from [pyrlyn/ci](https://github.com/pyrlyn/ci). Edit the CUE, never the YAML:

```bash
bash ci/cue/gen.sh         # write the workflows
bash ci/cue/gen.sh check   # fail when they differ
bash ci/cue/gen.sh update  # take the newest pyrlyn/ci, then write them
```
