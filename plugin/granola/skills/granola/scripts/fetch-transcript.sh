#!/usr/bin/env bash
# Writes the verbatim transcript of one Granola meeting to a file, paging until it is complete,
# and its metadata (id, title, meeting_at, note URL, recorder) to <outfile>.meta.json.
# Usage: fetch-transcript.sh <meeting-id-or-note-url> <outfile>
set -uo pipefail

meeting="${1:-}"
outfile="${2:-}"
if [[ -z "$meeting" || -z "$outfile" ]]; then
  echo "usage: fetch-transcript.sh <meeting-id-or-note-url> <outfile>" >&2
  exit 64
fi
if [[ -e "$outfile" ]]; then
  echo "fetch-transcript: $outfile already exists; choose another path." >&2
  exit 65
fi

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
call="${GRANOLA_CALL:-$here/granola-call.sh}"
intent="Capturing a meeting's transcript verbatim as a knowledge-base record"

offset=0
pages=0
: >"$outfile.part"
while :; do
  args="$(jq -nc --arg m "$meeting" --argjson o "$offset" --arg i "$intent" --arg c "${GRANOLA_PAGE_CHARS:-40000}" \
    '{meeting_id: $m, offset: $o, max_chars: ($c|tonumber), include_timestamps: true, intent: $i}')"
  page="$("$call" get_meeting_transcript "$args")" || { rm -f "$outfile.part"; exit 1; }
  body="$(printf '%s\n' "$page" | awk 'BEGIN{p=0} /^\{/{p=1} p')"
  body="$(printf '%s\n' "$body" | jq -c 'select(has("conversation_id") | not)' | head -n 1)"
  if [[ -z "$body" ]]; then
    echo "fetch-transcript: unexpected response from get_meeting_transcript." >&2
    rm -f "$outfile.part"
    exit 1
  fi

  reason="$(jq -r '.transcript_unavailable.reason // .transcript_unavailable // empty' <<<"$body")"
  if [[ -n "$reason" ]] || jq -e '.transcript == null' >/dev/null <<<"$body"; then
    echo "fetch-transcript: no transcript for this meeting (${reason:-unknown reason})." >&2
    rm -f "$outfile.part"
    exit 3
  fi

  if [[ $pages -eq 0 ]]; then
    jq '{id, title, meeting_at, created_at, recorder: .recording_context.recorder.name, total_chars}' <<<"$body" >"$outfile.meta.json"
  fi
  jq -j '.transcript' <<<"$body" >>"$outfile.part"
  pages=$((pages + 1))

  if jq -e '.truncated == true and (.next_offset != null)' >/dev/null <<<"$body"; then
    offset="$(jq -r '.next_offset' <<<"$body")"
  else
    break
  fi
done

mv "$outfile.part" "$outfile"
echo "fetch-transcript: wrote $outfile ($pages page(s), $(wc -c <"$outfile" | tr -d ' ') bytes) and $outfile.meta.json"
