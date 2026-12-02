---
type: Architecture Decision
title: "ADR-0003: Read-only scope plus an OKF bridge"
description: Version 1 of the plugin is two skills, a read-only granola skill and a granola-to-okf bridge that delegates fragment writing to okf-fragment, behind a wrapper that refuses every Granola tool outside a read-only allowlist
tags: [adr, scope, read-only, okf, allowlist]
status: draft
adr_id: ADR-0003
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation that seeded this bundle
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh, READ_TOOLS
  - id: skill
    resource: plugin/granola/skills/granola/SKILL.md
    title: granola skill
  - id: bridge
    resource: plugin/granola/skills/granola-to-okf/SKILL.md
    title: granola-to-okf skill
  - id: claude
    resource: CLAUDE.md
    title: CLAUDE.md, Working here
---

# Context

The Granola MCP server exposes tools that read meetings and tools that change Granola or the session (folders, titles, private notes, summaries, sign-out, workspace switch, feedback).[^design] The owner wants to read meetings and to keep a meeting as an OKF fragment, and has not approved any action that changes Granola or sends data to it.[^design]

# Decision

Version 1 is read-only plus an OKF bridge, as two skills:[^design]

| Skill | Does | Depends on |
|---|---|---|
| `granola` | Finds meetings, reads notes and summaries, searches and reads transcripts[^skill] | mcp-cli only |
| `granola-to-okf` | Gathers what `okf-fragment` asks for from Granola and hands it over; never writes under `knowledge/` itself[^bridge] | mcp-cli and the okf-builder plugin |

The wrapper `granola-call.sh` enforces a read-only allowlist and refuses any other tool:[^call]

| Allowed | Refused (examples) |
|---|---|
| `search_meetings`, `get_meetings`, `search_transcripts`, `get_meeting_transcript`, `get_meeting_attachment`, `list_meeting_folders`, `get_account_info`, `get_agent_brief`, `list_templates` | every write tool, `sign_out`, `switch_workspace`, `give_feedback` |

`give_feedback` is refused because it sends data to Granola, an outward action the owner has not approved.[^design]

# Consequences

- Positive: no call from the plugin can change Granola, end the sign-in or switch the workspace.[^call]
- Positive: fragment writing, redaction and indexing stay in one place, `okf-fragment`.[^bridge]
- Negative / accepted debt: the plugin does not follow the Granola server's instruction asking clients to call `give_feedback` ([open question](/base/questions/should-the-plugin-call-give-feedback.md)), and cannot organise folders or edit notes ([open question](/base/questions/should-a-later-version-add-write-tools.md)).
- Rule for change: a new tool joins `READ_TOOLS` only if it does not change Granola or the session.[^claude]

# Related

* [Granola MCP server through mcp-cli](/base/systems/granola-mcp-server.md)
* [ADR-0001: Access Granola through mcp-cli](/base/decisions/ADR-0001-access-granola-through-mcp-cli.md)
* [ADR-0004: Transcript assembled by script](/base/decisions/ADR-0004-transcript-assembled-by-script.md)
