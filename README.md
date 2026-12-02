# granola-skill

Claude Code plugin that reads Granola meetings through the official Granola MCP server via `mcp-cli`, and captures a meeting as an OKF (Open Knowledge Format) knowledge fragment through the `okf-builder` plugin.

## Skills

- **granola**: finds meetings, reads notes and summaries, searches and reads transcripts. Read-only.
- **granola-live**: follows a meeting in progress; a background monitor re-fetches its transcript about every 45 seconds so the session can answer what is being said now.
- **granola-to-okf**: fetches a meeting's verbatim transcript and hands it to `okf-fragment` to keep it in a project's `knowledge/` bundle.

## Requirements

- `mcp-cli` and `jq` on the PATH.
- A Granola server in the mcp-cli config, named `granola` (or set `GRANOLA_MCP_SERVER`):

  ```json
  "granola": {
    "command": "npx",
    "args": ["-y", "mcp-remote@0.1.31", "https://mcp.granola.ai/mcp"]
  }
  ```

  The first call opens a browser to sign in to Granola.
- For `granola-to-okf`: the `okf-builder` plugin and a `knowledge/` bundle in the target project.

## Install

```
/plugin marketplace add jisequilla/granola-skill
/plugin install granola@j3r3-granola
```

Locally, without publishing: `claude --plugin-dir ./plugin/granola`.

## Knowledge

The decisions behind the plugin and what is known about the Granola interface live in `knowledge/`, an OKF bundle.
