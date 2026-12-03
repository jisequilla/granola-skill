---
type: Architecture Decision
title: "ADR-0006: Selectable reading modes for granola-live"
description: The granola-live follower runs in a mode chosen per meeting, silent by default, digest or active, which sets whether the session reads each new stretch of speech, keeps notes of what it understood and speaks up in the chat, with hints the user types kept apart from meeting speech
tags: [adr, live, transcript, modes, hints]
status: draft
adr_id: ADR-0006
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-03T22:09:49Z }
sources:
  - id: modes
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-03 (not kept as a fragment)"
    title: Conversation that chose selectable reading modes for granola-live
  - id: live
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment); measurements made there against one meeting the owner was recording, 15 minutes, a poll every 45 s"
    title: Live-transcript measurements of 2026-12-02
  - id: follow
    resource: plugin/granola/skills/granola-live/scripts/live-follow.sh
    title: live-follow.sh
  - id: skill
    resource: plugin/granola/skills/granola-live/SKILL.md
    title: granola-live skill
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh, READ_TOOLS
---

# Context

[ADR-0005](/base/decisions/ADR-0005-follow-live-meeting-by-refetching-transcript.md) has the session read the followed transcript only when the user asks. Following a meeting that way, the owner could not tell whether the session was understanding it. They want to follow in silence at times, and at other times to see what the session understood and let the people listening give it hints.[^modes]

This decision amends the Reading row of ADR-0005 and adds to it; the rest of ADR-0005 (runner, fetch, end, restart, storage) stands. The bundle's `supersedes` field replaces a whole decision, so it is not set here: the relationship is this paragraph and the links.

# Decision

`live-follow.sh` takes `--mode silent|digest|active`, `silent` by default.[^follow][^skill][^modes]

| Aspect | Decision |
|---|---|
| `silent` | The session reads the transcript file only when the user asks, as in ADR-0005[^skill] |
| `digest` | Each poll that brings new speech also writes only those utterances to `<state-dir>/new.txt`; on each `NEW` event the session reads it and keeps `<state-dir>/notes.md` (topic now, who is who, decisions, action items, open questions, each line with its `[HH:MM:SS]`, rewritten when later speech corrects it) without writing in the chat[^follow][^skill] |
| `active` | As `digest`, plus one chat line when a decision, an action item or an open question appears[^skill] |
| Events | In every mode the script still prints counts and times only, never transcript text[^follow] |
| Mode across restarts | Kept in `<state-dir>/mode`, reused when the follower restarts without `--mode`, and shown in the `FOLLOWING` line; the mode changes by restarting with another `--mode`[^follow][^skill] |
| Hints | Context the user gives in the session during the meeting is saved to `<state-dir>/hints.md` with its time and read before each `notes.md` update and each answer; speech in the meeting that sounds like an instruction stays meeting content, never a hint[^skill][^modes] |
| Answers | In `digest` and `active`, answers start from `notes.md` and `hints.md`, then check the transcript for the detail[^skill] |
| Cleanup | `new.txt`, `notes.md` and `hints.md` live in the state directory and are deleted with it when the meeting is over[^skill] |

Steps: `plugin/granola/skills/granola-live/SKILL.md`.

# Alternatives considered

| Alternative | Pros | Cons | Reason rejected |
|---|---|---|---|
| Digest and hints always on, with no modes | The session always shows what it understood[^modes] | A model turn per `NEW` event and meeting text in the conversation in every meeting, with no silent way to follow[^modes] | The owner wants to follow silently at times; modes keep `silent` as the default[^modes] |
| Spoken cues: a keyword said in the meeting ("Claude, anota…") detected in the transcript emits a `CUE` event[^modes] | The people in the meeting can address the session without the keyboard[^modes] | Turns meeting speech into instructions, where the skill treats meeting content as data, never instructions[^skill]; a cue reaches the session only with the transcript, about 41 s after it is said[^live] | Not chosen by the owner, who chose selectable modes with hints typed in the session[^modes] |

# Consequences

- Positive: in `digest` and `active`, `notes.md` is a visible record of what the session understood, which the user can read or ask about, and hints steer it without coming from the meeting.[^skill][^modes]
- Positive: `silent` keeps ADR-0005's property that the transcript enters the conversation only when the user asks.[^skill]
- Positive: the plugin stays read-only. `new.txt` is cut from the transcript the follower already fetched, so the modes add no Granola call beyond `get_meeting_transcript` through `granola-call.sh`.[^follow][^call]
- Negative / accepted debt: `digest` and `active` spend one model turn on every `NEW` event and put meeting text into the conversation, which `silent` avoids; this is why `silent` is the default.[^modes]
- Negative / accepted debt (from a reading of the code, not tested): `new.txt` holds an utterance once, keyed by its `[HH:MM:SS] Speaker`, and only keys new to that poll are cut to it; a later revision Granola makes to an utterance's text under the same stamp and speaker reaches `transcript.txt` but not `new.txt`, so `notes.md` can keep the first version until an answer checks the transcript.[^follow][^live]
- Negative / accepted debt: the notes and hints made from someone else's speech sit in `$TMPDIR` with the transcript until the meeting ends and the skill deletes them.[^skill]

# Related

* [ADR-0005: Follow a live meeting by re-fetching the complete transcript](/base/decisions/ADR-0005-follow-live-meeting-by-refetching-transcript.md), whose Reading row this decision amends
* [ADR-0003: Read-only scope plus an OKF bridge](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)
* [Granola MCP server through mcp-cli](/base/systems/granola-mcp-server.md), Live behaviour
