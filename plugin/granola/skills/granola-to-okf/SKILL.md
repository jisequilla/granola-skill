---
name: granola-to-okf
description: Captures a Granola meeting as an OKF knowledge fragment - fetches its verbatim transcript and metadata through mcp-cli and hands them to okf-fragment, which redacts, writes and indexes the fragment in the project's knowledge/ bundle. Use when the user says "capture this Granola meeting in knowledge", "save the meeting with X as a fragment", "granola to okf", "keep yesterday's call in the bundle", or wants a Granola transcript recorded before distilling it.
---

# granola-to-okf

A bridge, not a second fragment writer. This skill only gathers what `okf-fragment` asks for from Granola; `okf-fragment` (plugin `okf-builder`) cleans, writes, logs and indexes the fragment. Never write a file under `knowledge/` from this skill.

## Preconditions (stop if one fails)

- The `okf-fragment` skill is available (plugin `okf-builder`). If not, tell the user to install it: `/plugin install okf-builder@j3r3-okf-builder`.
- A bundle exists: `knowledge/index.md`, searching upwards from the cwd. If not, propose `okf-init` and stop.
- Granola answers: `../granola/scripts/granola-call.sh --preflight` (paths are relative to this skill's base directory, shown when the skill loads; run scripts by their absolute path).
- The bundle's repository is one where this meeting may be kept. A fragment is a verbatim record: if the repository is shared or public, say so and get an explicit yes before going on.

## Steps

1. **Identify the meeting** with the `granola` skill (`search_meetings`), and confirm it with the user by title and date. One meeting per run.
2. **Read its metadata**: `get_meetings` with its ID gives the title, `meeting_at`, the note URL and `known_participants`.
3. **Fetch the transcript verbatim**, outside the repository:

   ```bash
   ../granola/scripts/fetch-transcript.sh <meeting-id> "$TMPDIR/granola-<meeting-id>.txt"
   ```

   The script, [../granola/scripts/fetch-transcript.sh](../granola/scripts/fetch-transcript.sh), pages through `get_meeting_transcript` until it is complete, with timestamps and speaker labels, and writes `<file>.meta.json` beside it. It never overwrites a file. Exit 3 means there is no transcript: report the reason and stop (`transcript_pending` → retry later). Never retype, summarize or reorder the transcript; the file is the record.
4. **Prepare the inputs `okf-fragment` asks for** and show them in one block:
   - record: the transcript file;
   - `occurred_at`: `meeting_at` from the metadata (the scheduled start, ISO 8601 with offset);
   - `origin`: `Granola · <title>` with the note URL as the source resource;
   - `participants`: one proposed actor per person, from `known_participants` and the speaker labels (`System audio (<name>)`, `Microphone`). The microphone is the recorder, who is not necessarily the speaker. The user confirms every mapping to `human:<id>`; never guess one.
5. **Hand over to `okf-fragment`** with those inputs. It redacts secrets and personal data, marks gaps, names and writes the fragment, logs it, indexes and lints the bundle. Follow its steps; do not distill in the same run unless the user asks.
6. **Clean up**: delete the transcript file and its `.meta.json` from `$TMPDIR` once the fragment is written, and tell the user.
