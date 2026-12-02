---
type: System
title: Granola MCP server through mcp-cli
description: The official Granola MCP server as the plugin sees it through mcp-cli and mcp-remote, with its tools, response shapes, limits and connection behaviour observed on 2026-12-02
resource: https://mcp.granola.ai/mcp
tags: [system, granola, mcp, mcp-cli, external]
status: draft
runtime: remote MCP server reached over npx mcp-remote@0.1.31, spawned by mcp-cli
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T16:06:57Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment); observations made there with mcp-cli 0.3.0"
    title: Design conversation that seeded this bundle
  - id: readme
    resource: README.md
    title: README, Requirements
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh
  - id: skill
    resource: plugin/granola/skills/granola/SKILL.md
    title: granola skill, Tools
  - id: live
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment); measurements made there against one meeting the owner was recording, 15 minutes, a poll every 45 s"
    title: Live-transcript measurements of 2026-12-02
  - id: probe
    resource: spikes/live-transcript-probe.sh
    title: live-transcript-probe.sh, the spike that appends from the previous offset
  - id: follow
    resource: plugin/granola/skills/granola-live/scripts/live-follow.sh
    title: live-follow.sh, which re-fetches the complete transcript
---

# Responsibility

Granola's official MCP server gives access to the owner's meetings: notes, summaries, attendees, transcripts, attachments, folders, the account and an agent brief.[^skill] It also has tools that change Granola or the session. The plugin calls only the read tools ([ADR-0003](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)), and only through mcp-cli ([ADR-0001](/base/decisions/ADR-0001-access-granola-through-mcp-cli.md)).

The schema the server reports (`mcp-cli info granola <tool>`) is the source of truth for parameters; this concept records the behaviour around it. Facts below were observed with mcp-cli 0.3.0 on 2026-12-02.[^design]

# Interfaces

| Direction | Counterpart | Protocol | Contract |
|---|---|---|---|
| Exposes | mcp-cli, through `npx -y mcp-remote@0.1.31` | MCP over HTTPS, OAuth in a browser[^readme] | `mcp-cli info granola` |
| Consumed by | `granola-call.sh`, the plugin's single entry point[^call] | `mcp-cli call granola <tool> '<json>'` | The read-only allowlist of ADR-0003 |

**Tools.** The server lists 22 tools.[^design] `list_meetings` is deprecated in favour of `search_meetings` with no `query`.[^design][^skill]

**Response shapes**, per tool:[^design]

| Tool | Text it returns |
|---|---|
| `search_meetings`, `get_meetings` | XML |
| `get_meeting_transcript` | JSON with `truncated`, `next_offset`, `total_chars`, `transcript` and `recording_context` |
| `search_transcripts` | One advisory text line, then JSON |
| Every tool | A last, separate text item `{"conversation_id": ...}`, to pass as `conversation_id` on the later calls of the same conversation, never in another one[^skill] |

**Limits.** At most 5 concurrent calls per account, and 2 for `search_meetings`.[^design] The `granola` skill therefore makes one call at a time and batches IDs.[^skill]

# Dependencies

* mcp-cli and its configuration in `~/.config/mcp/mcp_servers.json`, with the server named `granola` (or the name in `GRANOLA_MCP_SERVER`).[^readme][^call]
* `npx` and `mcp-remote` 0.1.31,[^readme] which holds the Granola OAuth session.[^skill]
* `jq`, which the wrapper uses to check arguments and extract the text items.[^call]

# Operation

* mcp-remote writes its connection logs to stderr; the wrapper keeps stderr in its output directory and prints only a masked tail on failure.[^design][^call]
* mcp-cli keeps a connection daemon between calls, closed after `MCP_DAEMON_TIMEOUT` (60 s by default).[^design]
* Runbooks: [Granola sign-in expired or preflight fails](/base/runbooks/granola-sign-in-expired.md).

# Live behaviour

Measured on 2026-12-02 with the spike `spikes/live-transcript-probe.sh` against one meeting the owner was recording, for 15 minutes with a poll every 45 s;[^probe][^live] the re-fetch figures come from `live-follow.sh`.[^follow][^live] The plugin acts on it in [ADR-0005](/base/decisions/ADR-0005-follow-live-meeting-by-refetching-transcript.md).

| Observation | Measurement |
|---|---|
| `get_meeting_transcript` serves the transcript of a meeting still in progress | 19 of 19 polls returned it; 0 failures, 0 "unavailable"[^live] |
| Delay between speech and its availability | About 41 s on average; minimum 12 s, maximum 63 s[^live] |
| Speech arrives in blocks | 4 of 19 polls brought nothing new mid-meeting[^live] |
| Granola revises text it already served | Appending only the text after the previous `total_chars` offset[^probe] gave, over 170 utterances, 2 duplicated (timestamp, speaker) utterances, 1 out-of-order stamp and one utterance spliced mid-word[^live] |
| Re-fetching the complete transcript each poll | 246 utterances, 0 duplicates, 0 out-of-order stamps[^follow][^live] |

The Granola desktop app's local cache on macOS is encrypted (`cache-v6.json.enc` in `~/Library/Application Support/Granola/`), so the MCP server is the only route to a live transcript; the cache was not opened or decrypted.[^live]

# Relevant configuration

| Variable | Description | Value |
|---|---|---|
| `GRANOLA_MCP_SERVER` | Name of the Granola server in mcp-cli[^call] | `granola` by default |
| `GRANOLA_OUT_DIR` | Where the wrapper keeps raw responses and stderr[^call] | `$TMPDIR/granola-plugin` by default |
| `MCP_DAEMON_TIMEOUT` | Idle time before mcp-cli closes its connection daemon[^design] | 60 s by default |
