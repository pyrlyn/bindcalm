---
title: Remaining work
tags:
  - bindcalm
  - reference
---

# Remaining work

As of 2026-12-31 the planned features are built and CI on `main` is green. The app has never been
tried with its permissions granted, and there is no release or download. Everything else is small.

## P1: blocks the next release or keeps main red

- [ ] **Try the app with its permissions granted (T1).** The app's window was opened, but
  Accessibility and Input Monitoring were never given to it. Done when in-app shortcuts appear in
  the window; record mode shows the right flags for a known global shortcut and for a free one; the
  permission bar updates without a restart. Depends on: a person at a Mac who grants both
  permissions. Source: [PLAN.md, T1](../PLAN.md).
- [ ] **Add the release workflow and publish a first prerelease.** People can download a signed app.
  The rules and the Xcode project name a `release.yml` that is not in the repository, and the shared
  workflow it should call does not exist either. Done when a release workflow builds, signs and
  notarizes the app; a prerelease with a download exists; [[Overview]], [[Build]] and [[Status]]
  describe what is there. Depends on: signing certificates and a macOS runner; better after T1.
  Source: [[Build]], [AGENTS.md](../AGENTS.md).

## P2: planned scope

- [ ] **Fix the parser and command-line remarks of the review.** Five small inaccuracies, none of
  them a crash that was seen. Done when the ISO keys `non_us_pound` and `non_us_backslash` match a
  real ISO keyboard; a number of 2^63 in a config file is refused; Hammerspoon messages with escaped
  quotes are read whole; shortcuts that use `+` or `-` as the key are read, or a test pins the
  refusal; `--methods` with an unknown name reports it and exits with an error. Depends on: an ISO
  keyboard for the first point. Source: [[2026-12-27-review-notes|review notes]].

## P3: polish

- [ ] **Test the live capture filter and the scan engine.** The rule that plain typing is never
  recorded, and the handling of failing scanners, have no tests. Done when the capture filter is a
  pure function with tests; a scanner that throws each kind of error is covered; de-duplication and
  order of results are covered. Source: [[2026-12-27-review-notes|review notes]].
- [ ] **Get the SonarCloud quality gate green.** The analysis runs, but its quality gate fails on
  `main`. Done when the reported problems are fixed or accepted; the gate passes on `main`. Source:
  [sonar-project.properties](../sonar-project.properties).

## In progress

No open pull requests.
