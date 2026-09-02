---
name: rules-check-drift
description: >-
  Check whether AGENTS.md / CLAUDE.md still match the codebase after recent
  changes. Explicit invoke only: /rules-check-drift, “check rule drift”,
  “are my agent rules stale”. Advisory: report the smallest fix; do not edit
  unless asked. disable-model-invocation keeps this human-gated.
disable-model-invocation: true
argument-hint: "[optional diff range, e.g. main...HEAD]"
---

# /rules-check-drift — keep the rules file true, not longer

Steering files (`AGENTS.md`, `CLAUDE.md`) are not documentation. Their failure
mode is being **wrong**: a stale path or drifted map misleads every future run.

Wrong rules are worse than missing rules. A longer rules file is worse than a
lean one. Most changes need **no** edit.

Adapted from [coleam00/skills rules-check-drift](https://github.com/coleam00/skills) (MIT). See `UPSTREAM.md`.

If this chat was not started with `/rules-check-drift` or an explicit drift-check
ask, **stop**.

## Input

- `$ARGUMENTS` — optional diff range. Default: uncommitted + staged (`git diff HEAD`); fall back to `main...HEAD` (or `master...HEAD`).
- **Normal project:** `AGENTS.md` and/or `CLAUDE.md` at repo root (and package-level copies). If `CLAUDE.md` is only `@AGENTS.md`, check `AGENTS.md`.
- **Hub (`C:\Projects\dev-hub` cwd or this repo):** also check `agent\AGENTS.md` and `dotfiles\cursor\rules\*.mdc` that name paths. Ignore README, `docs/` (except those steering files), and skill bodies.

## Process

1. `git diff` the range + `git status`. Note moved/renamed/removed files, new modules, changed conventions.
2. Read the steering file(s). Hold each claim against the change set.
3. Flag **only**:
   1. A stated rule or fact is now **false** (path deleted, command renamed).
   2. The architecture map drifted — fix the wrong entry; do not catalog every new file.
   3. A new **durable** invariant must hold going forward — add **one line**.
4. Do **not** suggest changelog bullets, restating the code, or rationale essays.

## Output

```
## Rules-file drift check — range: <range>

### Fix (now false)
| Where | What's wrong | Minimal fix |
|-------|--------------|-------------|
| ... | ... | ... |

### Add (new invariant only)
- <one-line rule> — established by <the change>

### Checked, still true — no edit
- <areas verified>
```

If nothing drifted: **The rules file is still accurate for these changes — no edits needed.**

## Rules

- **Advisory.** Report; apply or commit only if the user asks.
- Lean by default. When in doubt, suggest nothing.
- One bullet, not a paragraph. Reference the codebase; never paste code into the rules file.
