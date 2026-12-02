---
type: Architecture Decision
title: "ADR-0004: Transcript assembled by script"
description: The transcript handed to okf-fragment is assembled by fetch-transcript.sh, which pages get_meeting_transcript by next_offset into a temporary file, and is never retyped by the model, so the record stays verbatim
tags: [adr, transcript, verbatim, okf]
status: draft
adr_id: ADR-0004
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T16:06:57Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation that seeded this bundle
  - id: fetch
    resource: plugin/granola/skills/granola/scripts/fetch-transcript.sh
    title: fetch-transcript.sh
  - id: bridge
    resource: plugin/granola/skills/granola-to-okf/SKILL.md
    title: granola-to-okf skill, step 3
---

# Context

A fragment is a verbatim record of an event. `get_meeting_transcript` returns a long transcript in pages, so someone has to put the pages together. If the model reads the pages and writes the transcript out, it can drop, reorder or reword lines, and the record is no longer verbatim.[^design]

# Decision

The transcript is assembled by script, never retyped by the model.[^design] `fetch-transcript.sh` calls `get_meeting_transcript` with timestamps, follows `next_offset` until the response is no longer truncated, appends each page's `transcript` to a file and writes the meeting's metadata beside it in `<file>.meta.json`.[^fetch] The `granola-to-okf` skill points that file at `$TMPDIR`, outside the repository, and hands the file to `okf-fragment` as the record.[^bridge]

# Consequences

- Positive: the record stays verbatim. In a test on 2026-12-02, a 3.8 KB transcript paged with `max_chars` 1000 (5 pages) gave a file byte-identical to a single-page fetch.[^design]
- Positive: the script never overwrites an existing file and exits 3 when the meeting has no transcript.[^fetch]
- Negative / accepted debt: the transcript sits in a temporary file until the fragment is written; the skill deletes it afterwards.[^bridge]

# Related

* [Granola MCP server through mcp-cli](/base/systems/granola-mcp-server.md)
* [ADR-0003: Read-only scope plus an OKF bridge](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)
* Steps: `plugin/granola/skills/granola-to-okf/SKILL.md`
