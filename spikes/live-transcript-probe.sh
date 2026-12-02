#!/usr/bin/env bash
# Spike: does the Granola MCP server serve a meeting's transcript while it is still being recorded?
# Polls get_meeting_transcript and logs, per poll, whether text was available, how much is new,
# and the lag between the wall clock and the newest [HH:MM:SS] stamp in the transcript.
# The log never contains transcript text; the new text goes to a separate file under $TMPDIR.
#
# Usage: live-transcript-probe.sh [meeting-id] [interval-seconds] [minutes]
#   Without meeting-id it picks the newest meeting you captured today.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
call="$here/../plugin/granola/skills/granola/scripts/granola-call.sh"
meeting="${1:-}"
interval="${2:-60}"
minutes="${3:-20}"
intent="Testing whether a meeting transcript is available while the meeting is in progress"

if [[ -z "$meeting" ]]; then
  today="$(date +%Y-%m-%d)"
  args="$(jq -nc --arg d "$today" --arg i "$intent" '{from_date: $d, captured_by_me_only: true, limit: 1, max_participants: 0, intent: $i}')"
  meeting="$("$call" search_meetings "$args" | awk '/<meetings_data/{p=1} p' | grep -oE '<meeting id="[^"]+"' | head -n 1 | sed -E 's/.*id="([^"]+)"/\1/')"
  if [[ -z "$meeting" ]]; then
    echo "probe: no meeting captured by you today yet. Start recording in Granola, or pass the meeting id." >&2
    exit 2
  fi
fi

run_dir="${TMPDIR:-/tmp}/granola-live-probe/$(date +%Y%m%dT%H%M%S)"
mkdir -p "$run_dir"
log="$run_dir/probe.log"
text="$run_dir/transcript-delta.txt"
echo "probe: meeting $meeting, every ${interval}s for ${minutes} min" | tee "$log"
echo "probe: log $log" | tee -a "$log"
printf '%-8s %-12s %8s %7s %-9s %s\n' clock status total new last_said lag_s | tee -a "$log"

offset=0
end=$(( $(date +%s) + minutes * 60 ))
while (( $(date +%s) < end )); do
  args="$(jq -nc --arg m "$meeting" --argjson o "$offset" --arg i "$intent" \
    '{meeting_id: $m, offset: $o, max_chars: 40000, include_timestamps: true, intent: $i}')"
  now_clock="$(date +%H:%M:%S)"
  if ! page="$("$call" get_meeting_transcript "$args" 2>"$run_dir/last.err")"; then
    printf '%-8s %-12s\n' "$now_clock" "call-failed" | tee -a "$log"
    sleep "$interval"; continue
  fi
  body="$(printf '%s\n' "$page" | awk '/^\{/{p=1} p' | jq -c 'select(has("conversation_id") | not)' 2>/dev/null | head -n 1)"
  reason="$(jq -r '.transcript_unavailable.reason // .transcript_unavailable // empty' <<<"$body" 2>/dev/null)"
  if [[ -z "$body" || -n "$reason" ]] || jq -e '.transcript == null' >/dev/null <<<"$body"; then
    printf '%-8s %-12s\n' "$now_clock" "${reason:-unavailable}" | tee -a "$log"
    sleep "$interval"; continue
  fi

  total="$(jq -r '.total_chars' <<<"$body")"
  if (( total < offset )); then
    printf '%-8s %-12s %8s\n' "$now_clock" "shrank" "$total" | tee -a "$log"
    offset=0; sleep "$interval"; continue
  fi
  delta="$(jq -j '.transcript // ""' <<<"$body")"
  new=$(( total - offset ))
  last_said="$(grep -oE '\[[0-9]{2}:[0-9]{2}:[0-9]{2}\]' <<<"$delta" | tail -n 1 | tr -d '[]')"
  lag=""
  if [[ -n "$last_said" ]]; then
    lag=$(( $(date -j -f %H:%M:%S "$now_clock" +%s) - $(date -j -f %H:%M:%S "$last_said" +%s) ))
  fi
  printf '%-8s %-12s %8s %7s %-9s %s\n' "$now_clock" "ok" "$total" "$new" "${last_said:--}" "${lag:--}" | tee -a "$log"
  printf '%s' "$delta" >>"$text"

  if jq -e '.truncated == true' >/dev/null <<<"$body"; then
    offset="$(jq -r '.next_offset' <<<"$body")"
    continue
  fi
  offset="$total"
  sleep "$interval"
done

echo "probe: done. Log: $log  New text: $text (delete it when finished)" | tee -a "$log"
