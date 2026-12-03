---
type: Architecture Decision
title: "ADR-0005: Follow a live meeting by re-fetching the complete transcript"
description: The granola-live skill follows a meeting in progress with live-follow.sh under Claude Code's Monitor tool, re-fetching the complete transcript every 45 s into a private temporary directory and emitting only counts and times, never transcript text
tags: [adr, live, transcript, monitor, read-only]
status: draft
adr_id: ADR-0005
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T16:06:57Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation that seeded this bundle
  - id: live
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment); measurements made there against one meeting the owner was recording, 15 minutes, a poll every 45 s"
    title: Live-transcript measurements of 2026-12-02
  - id: follow
    resource: plugin/granola/skills/granola-live/scripts/live-follow.sh
    title: live-follow.sh
  - id: skill
    resource: plugin/granola/skills/granola-live/SKILL.md
    title: granola-live skill
  - id: fetch
    resource: plugin/granola/skills/granola/scripts/fetch-transcript.sh
    title: fetch-transcript.sh
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh, READ_TOOLS
  - id: probe
    resource: spikes/live-transcript-probe.sh
    title: live-transcript-probe.sh
---

# Context

The owner wants live context from a meeting while it is being recorded: what is being said now, a recap of the last minutes.[^design] The [Granola MCP server](/base/systems/granola-mcp-server.md) serves the transcript of a meeting in progress, about 41 s behind speech and in blocks, and it revises text it has already served.[^live] The desktop app's local cache is encrypted, so the MCP server is the only route.[^live]

# Decision

A third skill, `granola-live`, follows the meeting with `live-follow.sh` running in the background under Claude Code's Monitor tool.[^skill]

| Aspect | Decision |
|---|---|
| Runner | `live-follow.sh` under the Monitor tool, not `/loop`; the script prints one event line per poll that brings new speech, with counts and times only, never transcript text[^follow][^skill] |
| Reading | The session reads the transcript file only when the user asks, not on every event[^skill] |
| Fetch | The complete transcript every 45 s by default, through `fetch-transcript.sh`, never appended from an offset, because Granola revises served text[^follow][^fetch][^live] |
| End | After 10 min without new speech, after 180 min, or when a `STOP` file appears in the state directory[^follow] |
| Restart | State persists in the state directory, so the same command resumes and reports only what is new; the Monitor expires after 30 min and is re-armed[^follow][^skill] |
| Storage | The transcript is kept only under `$TMPDIR`, in a directory with mode 0700, and deleted when the meeting is over[^follow][^skill] |

The idle limit is 10 min because a 1-minute limit ended a test falsely during a pause in the conversation.[^live]

Steps: `plugin/granola/skills/granola-live/SKILL.md`.

# Alternatives considered

| Alternative | Pros | Cons | Reason rejected |
|---|---|---|---|
| `/loop`, one model turn per poll | No background script | Spends a model turn on every poll, even when nothing changed[^design] | Cost per poll with no new speech |
| Append only the text after the previous `total_chars` offset[^probe] | Fetches less per poll | Over 170 utterances: 2 duplicated utterances, 1 out-of-order stamp, one utterance spliced mid-word[^live] | Granola revises served text; re-fetching gave 246 utterances with 0 duplicates and 0 out-of-order stamps[^live] |
| Read the Granola desktop app's local cache | No network call | `cache-v6.json.enc` is encrypted[^live] | Would require decrypting the app's cache; not attempted |

# Consequences

- Positive: the transcript never enters the conversation unless the user asks; events carry only counts and times.[^follow][^skill]
- Positive: the followed copy has no duplicated or reordered utterances, at the cost of a full fetch per poll.[^live]
- Positive: the plugin stays read-only. `live-follow.sh` reaches Granola only through `fetch-transcript.sh`, which calls only `get_meeting_transcript` through `granola-call.sh`, within the allowlist of [ADR-0003](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md); the plugin now has three skills, all read-only.[^follow][^fetch][^call]
- Negative / accepted debt: answers lag speech by about a minute, and a poll can bring nothing mid-meeting.[^live]
- Negative / accepted debt: someone else's speech sits in `$TMPDIR` until the meeting ends and the skill deletes it.[^skill]

# Related

* [Granola MCP server through mcp-cli](/base/systems/granola-mcp-server.md), Live behaviour
* [ADR-0003: Read-only scope plus an OKF bridge](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)
* [ADR-0004: Transcript assembled by script](/base/decisions/ADR-0004-transcript-assembled-by-script.md), whose script this follower re-runs on each poll
* [ADR-0006: Selectable reading modes for granola-live](/base/decisions/ADR-0006-selectable-reading-modes-for-granola-live.md), which amends the Reading row of this decision
