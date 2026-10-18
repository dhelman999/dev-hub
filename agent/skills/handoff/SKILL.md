---
name: handoff
description: >-
  Write a short disk handoff so a new session can continue. Explicit invoke
  only: /handoff. Does not compact the live chat. disable-model-invocation
  keeps this human-gated.
disable-model-invocation: true
---

# /handoff

Write durable state to disk. Do not compact this chat. Compaction drops the prompt cache and is a poor restart.

## Where

- Inside a git repo: `.dev-hub/handoffs/<yyyy-mm-dd>-<slug>.md`
- Otherwise: `C:\Projects\dev-hub\docs\handoffs\<yyyy-mm-dd>-<slug>.md`

`<slug>` is a few words from the goal. Create the directory if needed.

## File (no transcript)

```markdown
# <slug>

- Goal:
- Decisions:
- Open questions:
- Files touched:
- Next command:
```

One to three lines per field. No chat dump, no chain of tool output.

## After writing

Tell the user the path. Stop. Do not start the next task unless they asked for that too.

`/pickup` reads the file. This skill does not.
