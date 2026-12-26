---
title: Build and test
tags:
  - bindcalm
  - guide
---

# Build and test

## Toolchain

| Tool | Version | Source |
| --- | --- | --- |
| Xcode (Swift, SwiftPM, XCTest) | Xcode 27.0, Swift 6.4 | [toolchain.md](../toolchain.md) |
| Swift tools version | 6.0, Swift 5 language mode | [Package.swift](../Package.swift) |
| Deployment target | macOS 14 | [Package.swift](../Package.swift) |
| codesign | ships with the Xcode command line tools | [toolchain.md](../toolchain.md) |
| xcodegen, node | pinned | [mise.toml](../mise.toml) |
| agent-browser, agent-device (npm) | pinned | [mise.toml](../mise.toml) |

`mise.toml` pins tools only; it defines no tasks. The package has no dependencies beyond Apple
frameworks.

## Build and test

```sh
swift build                  # debug build
swift build -c release       # release build
swift test                   # unit tests
```

## App bundle

```sh
scripts/bundle.sh            # release build -> dist/Bindcalm.app
scripts/bundle.sh debug      # the same from a debug build
open dist/Bindcalm.app
```

[scripts/bundle.sh](../scripts/bundle.sh) builds for `arm64`, copies the binary and
`Resources/Info.plist` into the bundle, compiles the app icon with `actool`, fills in the
version and signs the result. Environment variables:

| Variable | Effect | Default |
| --- | --- | --- |
| `BINDCALM_CODESIGN_IDENTITY` | Codesign identity; signs with a secure timestamp | ad-hoc signature when unset, empty or `-` |
| `BINDCALM_VERSION` | `CFBundleShortVersionString` | `0.1.0` |
| `BINDCALM_BUILD` | `CFBundleVersion` | `1` |

> [!note]
> With an ad-hoc signature, macOS ties Accessibility and Input Monitoring grants to the code
> hash, so a rebuilt app may need the grants again. A stable identity avoids this.

## Verify

[AGENTS.md](../AGENTS.md) lists the checks to run after a change:

```sh
swift build && swift build -c release && swift test
scripts/bundle.sh && open dist/Bindcalm.app
.build/debug/Bindcalm --dump --summary
```

## Continuous integration

[.github/workflows/ci.yml](../.github/workflows/ci.yml) runs on pushes to `main` and once per
pull request, when it is opened, reopened or marked ready for review. Drafts and later pushes
start nothing. To run it again for the last commit, someone with write access comments `/ci` or
`run ci` on the pull request ([ci-command.yml](../.github/workflows/ci-command.yml)); the
`manual result` job then copies the outcome of that run to the commit.

Two jobs run side by side, and a failed one stops the other:

- `test`, on macOS: `swift test`, then `swift build && swift build -c release`.
- `sonar`: the SonarCloud scan in
  [sonarcloud.yml](../.github/workflows/sonarcloud.yml), configured by
  [sonar-project.properties](../sonar-project.properties).

The `test` job is skipped when the organization variable `MACOS_CI_DISABLED` is `true`, and its
test step is skipped when `SKIP_CI_TESTS` is `true`.

## Release build

[xcode/project.yml](../xcode/project.yml) is an XcodeGen spec for an app target named
`BindcalmApp` (product name `Bindcalm`, bundle ID `com.pyrlyn.bindcalm`) that compiles
`Sources/Bindcalm` and links the `BindcalmCore` library product. The generated
`Bindcalm.xcodeproj` is not committed. [AGENTS.md](../AGENTS.md) describes the release process
that uses it.

> [!warning]
> The spec and `AGENTS.md` refer to `.github/workflows/release.yml`, which is not in the
> repository.
