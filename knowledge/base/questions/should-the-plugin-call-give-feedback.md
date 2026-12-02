---
type: Open Question
title: Should the plugin ever call give_feedback
description: Whether the plugin should call Granola's give_feedback tool, as the Granola server instructions ask clients to, given that it sends data to Granola
tags: [question, granola, give-feedback, read-only]
status: draft
owner: human:jisequilla
question_status: open
generated: { by: okf-builder/claude-opus-5-5, at: 2026-12-02T15:08:45Z }
sources:
  - id: design
    resource: "Design conversation between human:jisequilla and Claude Code on 2026-12-02 (not kept as a fragment)"
    title: Design conversation where the question was raised
  - id: call
    resource: plugin/granola/skills/granola/scripts/granola-call.sh
    title: granola-call.sh, READ_TOOLS
---

# Question

Should the plugin ever call `give_feedback`, as the Granola server's instructions ask clients to do?

# Why it matters

The Granola server's instructions ask clients to call `give_feedback`.[^design] [ADR-0003](/base/decisions/ADR-0003-read-only-scope-and-okf-bridge.md) leaves it out of the allowlist because it sends data to Granola, an outward action the owner has not approved, so the wrapper refuses it today.[^call]

# What is known

Nothing beyond the reason for excluding it in ADR-0003.[^design]
