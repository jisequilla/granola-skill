> Architecture decision records (ADR).

# Architecture decisions

* [ADR-0001: Access Granola through mcp-cli](ADR-0001-access-granola-through-mcp-cli.md) - The plugin reaches Granola only through the official Granola MCP server registered in mcp-cli, not through the claude.ai Granola connector or a community Granola CLI _(draft)_
* [ADR-0002: Repository layout follows the okf-builder pattern](ADR-0002-repo-layout-marketplace-plugin-knowledge.md) - The repository holds the marketplace at its root, the plugin in plugin/granola/ and the project's knowledge in knowledge/ beside it, as the okf-builder repository does _(draft)_
* [ADR-0003: Read-only scope plus an OKF bridge](ADR-0003-read-only-scope-and-okf-bridge.md) - Version 1 of the plugin is two skills, a read-only granola skill and a granola-to-okf bridge that delegates fragment writing to okf-fragment, behind a wrapper that refuses every Granola tool outside a read-only allowlist _(draft)_
* [ADR-0004: Transcript assembled by script](ADR-0004-transcript-assembled-by-script.md) - The transcript handed to okf-fragment is assembled by fetch-transcript.sh, which pages get_meeting_transcript by next_offset into a temporary file, and is never retyped by the model, so the record stays verbatim _(draft)_
* [ADR-0005: Follow a live meeting by re-fetching the complete transcript](ADR-0005-follow-live-meeting-by-refetching-transcript.md) - The granola-live skill follows a meeting in progress with live-follow.sh under Claude Code's Monitor tool, re-fetching the complete transcript every 45 s into a private temporary directory and emitting only counts and times, never transcript text _(draft)_
