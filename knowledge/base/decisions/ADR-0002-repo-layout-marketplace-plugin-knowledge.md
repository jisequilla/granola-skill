---
type: Architecture Decision
title: "ADR-0002: Repository layout follows the okf-builder pattern"
description: The repository holds the marketplace at its root, the plugin in plugin/granola/ and the project's knowledge in knowledge/ beside it, as the okf-builder repository does
tags: [adr, repository, layout, marketplace]
status: draft
adr_id: ADR-0002
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation that seeded this bundle
  - id: claude
    resource: CLAUDE.md
    title: CLAUDE.md, Layout
  - id: marketplace
    resource: .claude-plugin/marketplace.json
    title: Marketplace manifest
---

# Context

The repository ships Claude Code skills as a plugin that can be installed from a marketplace, and keeps the reasons behind them in an OKF bundle.

# Decision

We follow the okf-builder pattern:[^design]

| Path | Holds |
|---|---|
| `.claude-plugin/marketplace.json` | The marketplace `j3r3-granola`, listing one plugin, `granola`, with source `./plugin/granola`[^marketplace] |
| `plugin/granola/` | The plugin, the only source of the skills[^claude] |
| `knowledge/` | The project's OKF bundle, beside the plugin[^claude] |

# Consequences

- Positive: the plugin can be loaded locally with `claude --plugin-dir ./plugin/granola` without publishing, and installed from the marketplace once published.[^claude]
- Positive: the knowledge travels with the code but is not part of the installed plugin, whose source is `./plugin/granola`.[^marketplace]
- Follow-up: the why of the plugin lives in `knowledge/`, not in the SKILL.md files.[^claude]

# Related

* [ADR-0003: Read-only scope plus an OKF bridge](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)
