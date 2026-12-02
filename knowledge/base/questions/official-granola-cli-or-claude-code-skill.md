---
type: Open Question
title: Does Granola publish an official CLI or Claude Code skill
description: Whether Granola itself publishes a CLI or a Claude Code skill, which would bear on ADR-0001's choice of mcp-cli over community tools
tags: [question, granola, cli, skill]
status: draft
owner: human:jisequilla
question_status: open
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation where the question was raised
---

# Question

Does Granola publish an official command-line tool or an official Claude Code skill?

# Why it matters

[ADR-0001](/base/decisions/ADR-0001-access-granola-through-mcp-cli.md) rejected community Granola CLIs as unaudited dependencies. An official CLI or skill would be a different alternative that the decision has not weighed.

# What is known

Web searches on 2026-12-02 found only community projects, several of them wrapping the official MCP server or the Granola Public API at `https://public-api.granola.ai/v1`. This was not checked against Granola's own documentation.[^design]
