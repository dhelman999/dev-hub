---
name: pickup
description: >-
  Read the newest disk handoff and continue from it. Explicit invoke only:
  /pickup. Does not compact the live chat. disable-model-invocation keeps
  this human-gated.
disable-model-invocation: true
---

# /pickup

Read disk state and continue. Do not compact this chat. Do not summarize the transcript to "save context."

## Which file

Search, in order, and take the newest match:

1. `<current-repo>/.dev-hub/handoffs/*.md` when the chat is inside a repo
2. `C:\Projects\dev-hub\docs\handoffs/*.md`

If the user named a slug or date, pick that file instead of the newest.

## Then

Follow `Goal`, `Decisions`, and `Next command`. Ask only about `Open questions` that block the next command. Do not restate the whole file back as a new plan.
