---
type: Architecture Decision
title: "ADR-0001: Access Granola through mcp-cli"
description: The plugin reaches Granola only through the official Granola MCP server registered in mcp-cli, not through the claude.ai Granola connector or a community Granola CLI
tags: [adr, granola, mcp-cli, integration]
status: draft
adr_id: ADR-0001
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation that seeded this bundle
  - id: readme
    resource: README.md
    title: README, Requirements
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh, the single entry point to Granola
  - id: skill
    resource: plugin/granola/skills/granola/SKILL.md
    title: granola skill
---

# Context

The plugin needs a way to read the owner's Granola meetings, notes and transcripts from Claude Code. Three routes were available: the official Granola MCP server, the Granola connector of claude.ai, and community Granola CLIs.[^design]

- The owner already manages MCP servers through mcp-cli (`~/.config/mcp/mcp_servers.json`): a server there costs no tokens up front and works in any client that can run Bash.[^design]
- The claude.ai Granola connector exists only in sessions connected to claude.ai.[^design]
- Community CLIs add a dependency nobody has audited.[^design]

# Decision

We access Granola through mcp-cli, with a server named `granola` that runs `npx -y mcp-remote@0.1.31 https://mcp.granola.ai/mcp` and signs in with OAuth in a browser.[^readme] mcp-remote stays pinned to 0.1.31, as configured.[^design] Every call to the [Granola MCP server](/base/systems/granola-mcp-server.md) goes through `granola-call.sh`, which calls `mcp-cli call` on that server, never a connector that may also be loaded in the session.[^call][^skill]

# Alternatives considered

| Alternative | Cons | Reason rejected |
|---|---|---|
| claude.ai Granola connector | Exists only in claude.ai-connected sessions | Would not work in every client the owner uses[^design] |
| A community Granola CLI | An unaudited third-party dependency | Adds a dependency nobody has audited[^design] |

# Consequences

- Positive: the same skill works in any client with mcp-cli and Bash, at no upfront token cost.[^design]
- Negative / accepted debt: the plugin requires `mcp-cli`, `jq` and a configured Granola server on the machine.[^readme] Sign-in depends on mcp-remote's browser OAuth flow, which can expire ([runbook](/base/runbooks/granola-sign-in-expired.md)).
- The server name defaults to `granola`; `GRANOLA_MCP_SERVER` overrides it.[^call]

# Related

* [Granola MCP server through mcp-cli](/base/systems/granola-mcp-server.md)
* [ADR-0003: Read-only scope plus an OKF bridge](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)
* How to call it: `plugin/granola/skills/granola/SKILL.md`, section "Calling Granola"
