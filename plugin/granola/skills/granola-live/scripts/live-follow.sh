#!/usr/bin/env bash
# Follows a Granola meeting in progress: re-fetches its complete transcript on an interval, keeps the
# latest copy in a file, and prints one short event line per poll that brings new utterances.
# Event lines carry counts and times only, never transcript text.
# Usage: live-follow.sh <meeting-id> [interval-seconds=45] [idle-minutes=10] [max-minutes=180] [--mode silent|digest|active]
# In digest and active modes, each poll that brings new speech also writes those utterances to new.txt.
# Stop early: touch "<state-dir>/STOP". Safe to restart: state persists in the state dir.
set -uo pipefail

usage="usage: live-follow.sh <meeting-id> [interval-seconds] [idle-minutes] [max-minutes] [--mode silent|digest|active]"
mode=""
positional=()
while (( $# )); do
  case "$1" in
    --mode) mode="${2:-}"; shift 2 || { echo "$usage" >&2; exit 64; } ;;
    --mode=*) mode="${1#--mode=}"; shift ;;
    *) positional+=("$1"); shift ;;
  esac
done
meeting="${positional[0]:-}"
interval="${positional[1]:-45}"
idle_min="${positional[2]:-10}"
max_min="${positional[3]:-180}"
if [[ -z "$meeting" ]]; then
  echo "$usage" >&2
  exit 64
fi

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fetch="$here/../../granola/scripts/fetch-transcript.sh"
dir="${GRANOLA_LIVE_DIR:-${TMPDIR:-/tmp}/granola-live}/$meeting"
mkdir -p "$dir"
chmod 700 "$dir"
transcript="$dir/transcript.txt"
keys="$dir/keys.txt"
[[ -f "$keys" ]] || : >"$keys"
rm -f "$dir/STOP"
if [[ -z "$mode" ]]; then
  mode="$(cat "$dir/mode" 2>/dev/null || echo silent)"
fi
case "$mode" in
  silent|digest|active) echo "$mode" >"$dir/mode" ;;
  *) echo "live-follow: unknown mode '$mode'; $usage" >&2; exit 64 ;;
esac

utterance_keys() {
  grep -oE '^\[[0-9]{2}:[0-9]{2}:[0-9]{2}\] [^:]+' "$1" | sort -u
}

new_utterances() {
  awk -v keysfile="$1" '
    BEGIN { while ((getline k < keysfile) > 0) want[k] = 1 }
    match($0, /^\[[0-9][0-9]:[0-9][0-9]:[0-9][0-9]\] [^:]+/) { keep = (substr($0, 1, RLENGTH) in want) }
    keep
  ' "$2"
}

started=$(date +%s)
last_growth=$started
errors=0
waiting_reported=""
echo "FOLLOWING $meeting in $mode mode every ${interval}s (ends after ${idle_min} min without new speech or ${max_min} min); transcript: $transcript"

while :; do
  now=$(date +%s)
  if [[ -f "$dir/STOP" ]]; then
    echo "ENDED stopped by request; transcript: $transcript"; exit 0
  fi
  if (( now - started >= max_min * 60 )); then
    echo "ENDED maximum of ${max_min} min reached; transcript: $transcript"; exit 0
  fi
  if (( now - last_growth >= idle_min * 60 )); then
    echo "ENDED no new speech for ${idle_min} min (meeting likely over); transcript: $transcript"; exit 0
  fi

  tmp="$dir/fetch.$$.txt"
  rm -f "$tmp" "$tmp.meta.json"
  "$fetch" "$meeting" "$tmp" >/dev/null 2>"$dir/last.err"
  status=$?

  if (( status == 3 )); then
    reason="$(grep -oE '\(([a-z_ ]+)\)' "$dir/last.err" | tr -d '()' | tail -n 1)"
    if [[ "$waiting_reported" != "$reason" ]]; then
      echo "WAITING transcript not available yet (${reason:-unknown})"
      waiting_reported="$reason"
    fi
    sleep "$interval"; continue
  elif (( status != 0 )); then
    errors=$((errors + 1))
    echo "ERROR fetch failed ($errors in a row): $(tail -n 1 "$dir/last.err" | cut -c1-200)"
    if (( errors >= 5 )); then
      echo "ENDED after 5 failed fetches in a row; see $dir/last.err"; exit 1
    fi
    sleep "$interval"; continue
  fi
  errors=0
  waiting_reported=""

  utterance_keys "$tmp" >"$dir/keys.new"
  comm -13 "$keys" "$dir/keys.new" >"$dir/keys.added"
  new_count="$(wc -l <"$dir/keys.added" | tr -d ' ')"
  if (( new_count > 0 )) && [[ "$mode" != silent ]]; then
    new_utterances "$dir/keys.added" "$tmp" >"$dir/new.txt"
  fi
  mv "$tmp" "$transcript"
  mv "$tmp.meta.json" "$transcript.meta.json"
  mv "$dir/keys.new" "$keys"

  if (( new_count > 0 )); then
    last_growth=$(date +%s)
    last_said="$(tail -n 1 "$keys" | grep -oE '[0-9]{2}:[0-9]{2}:[0-9]{2}')"
    echo "NEW $new_count utterance(s), latest at $last_said; $(wc -c <"$transcript" | tr -d ' ') bytes total"
  fi
  sleep "$interval"
done
