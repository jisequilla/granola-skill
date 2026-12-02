---
type: Open Question
title: Should a later version add write tools
description: Whether a later version of the plugin should call Granola's write tools for folders, titles, private notes and summaries, which version 1 refuses
tags: [question, granola, write-tools, scope]
status: draft
owner: human:jisequilla
question_status: open
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation where the question was raised
---

# Question

Should a later version of the plugin add Granola's write tools: folders, meeting titles, private notes and summaries?

# Why it matters

[ADR-0003](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md) scopes version 1 to reading. Adding any write tool would change that decision.[^design]

# What is known

Version 1 refuses every write tool through the wrapper's allowlist.[^design]
