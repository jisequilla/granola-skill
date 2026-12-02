---
type: Runbook
title: Granola sign-in expired or preflight fails
description: What to do when granola-call.sh --preflight fails or a Granola call reports a sign-in or connection error, by renewing the mcp-remote OAuth session in a browser
tags: [runbook, granola, oauth, mcp-cli]
status: draft
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation that seeded this bundle
  - id: skill
    resource: plugin/granola/skills/granola/SKILL.md
    title: granola skill, Calling Granola
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh, preflight
---

# Trigger

`granola-call.sh --preflight` fails, or a call to the [Granola MCP server](/base/systems/granola-mcp-server.md) fails with a sign-in or connection error.[^skill] The preflight fails when mcp-cli or jq is missing, or when `mcp-cli info` on the Granola server does not list `search_meetings`.[^call]

# Diagnosis

1. Read the message the preflight prints: a missing `mcp-cli` or `jq` is an installation problem, not a sign-in one.[^call]
2. Otherwise check that mcp-cli has a server named `granola`, or that `GRANOLA_MCP_SERVER` names the right one.[^call]

# Resolution steps

1. The user runs, in their own session so the browser OAuth flow of mcp-remote can complete:[^design][^skill]
   ```
   ! MCP_STRICT_ENV=false mcp-cli info granola
   ```
2. Rerun `granola-call.sh --preflight`.[^design]
