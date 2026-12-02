#!/usr/bin/env bash
# Calls one read-only Granola tool through mcp-cli and prints the text it returns.
# Usage: granola-call.sh <tool> '<json-args>'
#        granola-call.sh --preflight
set -uo pipefail

SERVER="${GRANOLA_MCP_SERVER:-granola}"
OUT_DIR="${GRANOLA_OUT_DIR:-${TMPDIR:-/tmp}/granola-plugin}"
READ_TOOLS="search_meetings get_meetings search_transcripts get_meeting_transcript get_meeting_attachment list_meeting_folders get_account_info get_agent_brief list_templates"

mask_secrets() {
  sed -E \
    -e 's/([Bb]earer )[A-Za-z0-9._~+\/=-]+/\1[REDACTED]/g' \
    -e 's/((access|refresh|id)_token|code|client_secret|code_verifier)([=":[:space:]]+)[A-Za-z0-9._~+\/=-]+/\1\3[REDACTED]/g'
}

preflight() {
  if ! command -v mcp-cli >/dev/null 2>&1; then
    echo "granola: mcp-cli is not installed or not on PATH." >&2
    return 2
  fi
  if ! command -v jq >/dev/null 2>&1; then
    echo "granola: jq is not installed." >&2
    return 2
  fi
  local info_err
  info_err="$(mktemp)"
  if ! MCP_STRICT_ENV=false mcp-cli info "$SERVER" 2>"$info_err" | grep -q 'search_meetings'; then
    echo "granola: mcp-cli cannot reach a Granola server named '${SERVER}'. Check the mcp-cli config (or set GRANOLA_MCP_SERVER) and the Granola sign-in. Last lines of stderr:" >&2
    grep -vE 'Missing environment variable' "$info_err" | tail -n 10 | mask_secrets >&2
    rm -f "$info_err"
    return 2
  fi
  rm -f "$info_err"
  echo "granola: preflight ok (server '${SERVER}')."
}

if [[ "${1:-}" == "--preflight" ]]; then
  preflight
  exit $?
fi

tool="${1:-}"
args="${2:-}"
if [[ -z "$tool" ]]; then
  echo "usage: granola-call.sh <tool> '<json-args>' | --preflight" >&2
  exit 64
fi
[[ -z "$args" ]] && args='{}'

if [[ " $READ_TOOLS " != *" $tool "* ]]; then
  echo "granola: '$tool' is not one of the read tools this plugin calls: $READ_TOOLS" >&2
  exit 65
fi
if ! jq -e 'type == "object"' >/dev/null 2>&1 <<<"$args"; then
  echo "granola: the arguments must be a JSON object." >&2
  exit 65
fi

mkdir -p "$OUT_DIR"
stamp="$(date +%Y%m%dT%H%M%S)-$$"
out="$OUT_DIR/$tool-$stamp.json"
err="$OUT_DIR/$tool-$stamp.err"

MCP_STRICT_ENV=false mcp-cli call "$SERVER" "$tool" "$args" >"$out" 2>"$err"
status=$?

if [[ $status -ne 0 || ! -s "$out" ]] || ! jq -e '.content' >/dev/null 2>&1 <"$out"; then
  echo "granola: '$tool' failed (exit $status). Last lines of stderr:" >&2
  grep -vE 'Missing environment variable' "$err" | tail -n 20 | mask_secrets >&2
  head -c 2000 "$out" | mask_secrets >&2
  exit 1
fi

if jq -e '.isError == true' >/dev/null <"$out"; then
  jq -r '.content[]? | select(.type == "text") | .text' <"$out" | mask_secrets >&2
  exit 1
fi

jq -r '.content[]? | select(.type == "text") | .text' <"$out"
