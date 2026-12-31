---
title: Bindcalm documentation
tags:
  - bindcalm
  - moc
---

# Bindcalm documentation

Bindcalm is a macOS app that collects keyboard shortcuts from many sources, groups them by
physical key combination and highlights conflicts. This note is the entry point of the vault.

## Start here

- [[Overview]]: what the project is, its current state and what is planned.
- [[Usage]]: the app window, menu commands, headless CLI flags and permissions.
- [[Build]]: toolchain, build, test, bundle and what CI runs.
- [[remaining-work|Remaining work]]: what is still open, by priority.

## How it is built

- [[Architecture]]: components, scan flow and the design decisions behind them.
- [[Modules]]: the Swift targets and source folders, with entry points.
- [[how-it-works|How Bindcalm works]]: the strategy protocol, scopes and conflict rules.

## Reference

- [[detection-methods|Detection methods and their limitations]]: every scanner, what it reads
  and what it cannot see.
- [[research|Research: other macOS methods]]: APIs that were evaluated, worked examples and
  sources.
- [[2026-12-27-review-notes|Review notes (Dec 27)]]: remarks from the third code review.

## Design

- [[DESIGN-FOR-AGENTS|Design spec for implementers]]: exact layout, values and the acceptance
  checklist.
- [[STYLE-GUIDE|Style guide]]: color, type, spacing, motion, states and contrast.
- [[APP-SCREENS|App screens]]: the methods popover, live capture and diagnostics sheets, footer.
- [Design package README](../design/README.md): file list, screen exports and Figma node ids.

## Project files

These stay plain GitHub Markdown at the repository root.

- [README](../README.md)
- [AGENTS.md](../AGENTS.md): rules for working in the repository.
- [PLAN.md](../PLAN.md): active tasks, implementation plan and milestones.
- [roadmap.md](../roadmap.md), [todo.md](../todo.md), [done.md](../done.md),
  [ideas.md](../ideas.md)
- [toolchain.md](../toolchain.md)
- [PRICING.md](../PRICING.md) and [LICENSE](../LICENSE)
