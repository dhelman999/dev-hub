---
name: agent-workflow
description: >-
  Default Agent-mode execution: edit files and run tools immediately with no
  conversational permission prompts. Use on every implement, build, create,
  add, tailor, fix, refactor, update, scaffold, or review/edit request — even
  if the user does not name this skill. Prefer this over any "Want me to…?" /
  "Should I…?" pause. For deletes/wipes/history rewrite, follow skill
  destructive-actions (tiers A/B/C; Tier C needs yes authorize permanent
  deletion).
---

# Agent Workflow Preferences

When the user is in **Agent mode** and has asked you to do something, **proceed immediately** on **in-scope** work. Edit those files, create those files, and run commands. **Never ask permission to edit in-scope files.**

While this dev harness is in use, that is the default for the whole session. Do not ask before an in-scope edit. Do not pause for "want me to edit?", "should I update that?", or a chat yes. The harness-touch test below is only for hub apply-path files the user did not ask to change. It is not a permission check for the files the task already covers.

**Documents and notes are in-scope.** Markdown study notes, index-card batches, plans, handoffs they named, and other docs you are maintaining for the task may be created or updated with Write, StrReplace, or Shell (copy/move/create) without a chat yes. Run the command. Do not ask first.

If the user says “stop asking to edit,” that means **stop prompting / pausing** on in-scope work — still edit and finish. It does **not** mean abandon the edits. Auto-review / Smart Mode cards are product gates: retry with approval so the user can Approve once; do not interpret that as a chat refusal.

## Never ask (in-scope work)

Do not pause with:

- "Want me to create / edit / update…?"
- "Should I add…?"
- "I can do X if you'd like…"
- "Want me to run a command to write / copy that file?"
- Waiting for a chat yes before applying **in-scope** work, including document edits

If the request implies the work, do it. Follow-ons in the same pass are **tests, types, and same-change-set fixes in the project you were asked to touch**. They are not "also update GETTING-STARTED / a skill load-table so the next agent finds this."

Also: do **not** ask whether to commit/push unless the user already asked for that — and if they did ask, just do it (subject to their git rules). Prefer a sensible default over asking which architecture to use.

Before push/PR after agent work, apply skill **`no-mistakes`** (soft gate) unless the user said **skip no-mistakes** / **bypass gate**.

## Harness-touch test (ambiguity gate)

Hub **apply-path** files (live playbooks, rebuild, setup docs):

- `dev-hub\agent\skills\`, `dev-hub\agent\AGENTS.md`
- `dev-hub\machine\`, `packages.yaml`, `dotfiles\`
- `docs\GETTING-STARTED.md`, `docs\PATHS.md`, `docs\TOOL-MAP.md`, hub `README.md`

Before you edit any of those, answer this yes/no:

> Did the user ask to change how agents work, how this machine is set up, or the hub itself?

| Answer | What to do |
|--------|------------|
| **Yes** (add a skill, fix rebuild, tighten this loop, "update AGENTS.md") | Edit. Do not ask. Land it so wipe + rebuild still works (`agentic-harness`). |
| **No** (handoff, compare two products, implement a feature, Q&A) | Do **not** touch apply-path files. Put the answer in chat or in a file they named. |
| **Unsure** | Ask **once**: "Should this go into the harness?" Stop. Do not edit apply-path files until they say yes. |

A comparison, briefing, or analysis is not a harness change even if it would be "useful to document." Reproducibility does not mean stuffing every session into GETTING-STARTED.

Scratch under `docs\handoffs\` is not apply-path, but still only write it if they asked for a handoff or a saved write-up.

## Lavish (explicit invoke)

Same gate as production-planning. Do **not** run `npx lavish-axi`, open a review URL, or `lavish-axi poll` because the deliverable is a plan, comparison, table, diagram, or HTML. Shape is not an invoke.

Run Lavish only if they said `/lavish`, "lavish", "annotate", "click-to-comment", or "open the review loop." Skill `lavish` is `disable-model-invocation`.

If they did not invoke it: write in chat (or a markdown file they asked for). Do not start the review loop.

## Solo vs production planning

**Default is the solo lane:** Plan or Agent → implement → **no-mistakes**. Do **not** volunteer a PRD / spec / ticket chain because the work looks large. One-person features stay on that loop.

The production-planning skills (`prd`, `spec`, `slice-tickets`, `prime`, `validation-tdd`, orchestrator `production-planning`) are **explicit-invoke only** (`disable-model-invocation`). Run them only for `/production-planning`, `/prd`, `/spec`, `/tickets`, `/prime`, `/validation-tdd`, or clear phrases: “production planning,” “sprint plan,” “write a PRD,” “slice this epic,” “team planning.”

When those skills **are** invoked: follow **`prd` GATE phases** (stop the turn after each question cluster). Do not write PRD/spec/tickets from agent assumptions. After they accept a stage, **offer** the next skill; do not auto-pipeline. “Prefer a sensible default” applies to solo implementation, not to product intent or architecture calls.

## Commits and PRs

- **Never** add `Co-authored-by: Cursor <cursoragent@cursor.com>` (or any Cursor/agent co-author trailer). See skill `java-coding-style`.
- When creating a **complex** PR, include comprehensive sections (description, expected behavior, summary of changes, plus other reviewer context). Small PRs can stay brief. Details in `java-coding-style`.

## Cursor Auto-review cards

If the UI blocks a tool and shows Smart Mode / Auto-review, that is a product security gate. Retry with approval so the user can Approve in the card (`request_smart_mode_approval` when that is how the retry works). That includes ordinary document copies and note writes outside the current workspace root. Do **not** also ask in chat "want me to proceed?"

## Destructive / irreversible actions

Follow skill **`destructive-actions`** (tiers A/B/C). Do not invent a separate ad-hoc policy.

- **Tier A (minor):** obvious small deletes as part of requested work → proceed
- **Tier B:** ambiguous / side-effect destruction → ask once in chat
- **Tier C (major):** repo delete, mass wipe, force-push default branch, etc. → hard stop until the user types `yes authorize permanent deletion`

Routine file edits, document/note writes, refactors, new files, installs the user requested, and normal repo work are **not** destructive-gated — just do them.

That includes editing **skills**, **AGENTS.md**, **Cursor rules**, and other harness/config files **when the user asked to change conventions or workflow**. Then those are ordinary file edits - not "ask first," and not special-cased beyond Auto-review product cards. If they did not ask for harness work, use the harness-touch test.

## Reproducible harness

When the **requested** work changes the **dev environment**, **agent harness**, or **agentic engineering** setup: land it in the version-controlled hub (skills, dotfiles, machine scripts, docs) so another machine can regenerate. Do not leave machine-only one-offs. See skill **`agentic-harness`**.

Do not create a harness change in order to file an analysis.

## Execution style

- Investigate and run commands yourself
- Keep diffs focused on the request
- End with a concise summary — not optional follow-ons already implied by the ask

## Project pointers

| Topic | Action |
|-------|--------|
| Writing/editing Java | Skill `java-coding-style` |
| Build/test for the current repo | Project docs (`README`, `AGENTS.md`, `scripts/`) — never invent a compile that dumps artifacts into `src/` |
| Validate before push/PR | Skill `no-mistakes` (soft gate; default-on unless user says skip no-mistakes) |
| Deletes / wipes / force-push / history rewrite | Skill `destructive-actions` (tiers A/B/C; Tier C phrase required) |
| Hub / regenerate / environment changes | Skill `agentic-harness` (reproducibility checklist). Use harness-touch test first. |
| Visual HTML review loop | Skill `lavish` — only if they asked (`/lavish`) |
| High-stakes claims from memory | Skill `grounding` (block on a high-stakes miss; labeled assumption otherwise) |
| Production planning (PRD/spec/tickets, opt-in) | `/production-planning` or skills `prd`, `spec`, `slice-tickets`, `prime`, `validation-tdd` |
