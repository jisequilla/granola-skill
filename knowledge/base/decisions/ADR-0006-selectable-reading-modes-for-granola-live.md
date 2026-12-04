---
type: Architecture Decision
title: "ADR-0006: Selectable reading modes for granola-live"
description: The granola-live follower runs in a mode chosen per meeting, silent by default, digest or active, which sets whether the session reads each new or revised stretch of speech, keeps notes of what it understood and corrects them, and speaks up in the chat, with hints the user types kept apart from meeting speech
tags: [adr, live, transcript, modes, hints]
status: draft
adr_id: ADR-0006
decision_status: accepted
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-04T04:48:02Z }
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
  - id: stub
    resource: "Test of live-follow.sh with a stub fetcher in a Claude Code session with human:jisequilla on 2026-12-04, not against a real meeting (not kept as a fragment)"
    title: Stub-fetcher test of revision handling
---

# Context

[ADR-0005](/base/decisions/ADR-0005-follow-live-meeting-by-refetching-transcript.md) has the session read the followed transcript only when the user asks. Following a meeting that way, the owner could not tell whether the session was understanding it. They want to follow in silence at times, and at other times to see what the session understood and let the people listening give it hints.[^modes]

This decision amends the Reading row of ADR-0005 and adds to it; the rest of ADR-0005 (runner, fetch, end, restart, storage) stands. The bundle's `supersedes` field replaces a whole decision, so it is not set here: the relationship is this paragraph and the links.

# Decision

`live-follow.sh` takes `--mode silent|digest|active`, `silent` by default.[^follow][^skill][^modes]

| Aspect | Decision |
|---|---|
| `silent` | The session reads the transcript file only when the user asks, as in ADR-0005[^skill] |
| `digest` | Each poll that brings new or revised utterances also writes only those utterances to `<state-dir>/new.txt`; on each `NEW` or `REVISED` event the session reads it and keeps `<state-dir>/notes.md` (topic now, who is who, decisions, action items, open questions, each line with its `[HH:MM:SS]`, rewritten when later speech corrects it) without writing in the chat[^follow][^skill] |
| `active` | As `digest`, plus one chat line when a decision, an action item or an open question appears[^skill] |
| Revisions | Each poll compares the previous `transcript.txt` with the new fetch utterance by utterance; an utterance is a `[HH:MM:SS] Speaker` line with its continuation lines, identified by that prefix and how many times it has occurred so far; one only the new fetch has is new, one whose text changed, in its first line or a continuation line, is revised[^follow][^stub] |
| Events | In every mode the script prints counts and times only, never transcript text: `NEW n utterance(s), latest at T`, with `; m revised` when the same poll revised text, or `REVISED m utterance(s)` when it revised text and brought nothing new; a poll with no change prints nothing; only new utterances reset the idle timer[^follow][^skill][^stub] |
| Corrections | On `REVISED`, `digest` and `active` read `new.txt` and correct the lines of `notes.md` that came from the old text[^skill] |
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
- Positive: because Granola revises text it has already served,[^live] `notes.md` follows the corrected text: the session may rewrite notes it took from a first version. A stub-fetcher test, not a real meeting, reported two utterances with the same second and speaker as two, a first-line revision together with a new utterance, a revision of a continuation line only, and no event on unchanged polls.[^follow][^skill][^stub]
- Negative / accepted debt: in `digest` and `active`, a `REVISED` event also costs a model turn, though it brings no new speech.[^skill]
- Negative / accepted debt (from a reading of the code, not tested): an utterance is matched by its stamp, speaker and occurrence count, so a revision Granola makes to a stamp or a speaker reads as a new utterance, and the old one leaves `transcript.txt` without an event; an utterance inserted before another with the same stamp and speaker shifts the count and reads as a revision of it.[^follow]
- Negative / accepted debt: the notes and hints made from someone else's speech sit in `$TMPDIR` with the transcript until the meeting ends and the skill deletes them.[^skill]

# Related

* [ADR-0005: Follow a live meeting by re-fetching the complete transcript](/base/decisions/ADR-0005-follow-live-meeting-by-refetching-transcript.md), whose Reading row this decision amends
* [ADR-0003: Read-only scope plus an OKF bridge](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md)
* [Granola MCP server through mcp-cli](/base/systems/granola-mcp-server.md), Live behaviour
