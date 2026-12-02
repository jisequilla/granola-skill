# granola-skill

Marketplace `j3r3-granola` with one plugin, `granola`: Claude Code skills that read Granola through the official Granola MCP server via `mcp-cli`, and capture a meeting as an OKF fragment.

## Layout

- `.claude-plugin/marketplace.json`: the marketplace.
- `plugin/granola/`: the plugin, the only source of the skills.
  - `skills/granola/`: read-only access and the shared scripts. `scripts/granola-call.sh` is the single entry point to Granola; `scripts/fetch-transcript.sh` fetches a complete verbatim transcript.
  - `skills/granola-to-okf/`: bridge to `okf-fragment`.
  - `skills/granola-live/`: follows a meeting in progress; `scripts/live-follow.sh` re-fetches its transcript on an interval.
- `spikes/`: throwaway experiments that settled a design question.
- `knowledge/`: the project's OKF bundle, managed with the `okf-builder` plugin.

## Working here

- Load the plugin locally: `claude --plugin-dir ./plugin/granola`.
- Every Granola call goes through `granola-call.sh`. A new tool joins its `READ_TOOLS` list only if it does not change Granola or the session.
- Read `mcp-cli info granola <tool>` before documenting a parameter; the server's schema is the source of truth, not a connector's.
- The why of the plugin (decisions, the Granola interface, runbooks, open questions) lives in `knowledge/`, not in the SKILL.md files. Manage it with the `okf-builder:knowledge-architect` agent and the `okf-*` skills; do not hand-write concepts.
- Never test `granola-to-okf` against this repo's own `knowledge/`: real meetings would land in it. Use a throwaway bundle.
