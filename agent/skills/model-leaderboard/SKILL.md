---
name: model-leaderboard
description: >-
  Live 1–3 model ranks per category from current public benches, America-available
  plus a Cursor-this-week board. Use when the user runs /models, asks which
  models are best this week, or wants a coding/chat/reasoning leaderboard.
  Never answer from training. disable-model-invocation keeps this human-gated.
disable-model-invocation: true
---

# /models — live ranks, not memory

Every invoke does a **real WebSearch / WebFetch** (skill `grounding`). Never
rank from training data. Never pin winners in `AGENTS.md` or this skill — they
go stale the next week.

If this chat was not started with `/models` or an explicit “best models this
week” ask, **stop**.

## Locked choices

| Decision | Choice |
|----------|--------|
| Rank | **1 / 2 / 3** in that category this week. Name the benchmark, the date on the page, and the URL |
| Composite | **No** 1–10 list. No homemade weighted score |
| Main board | America-available (US account, no VPN): Cursor catalog, US lab APIs, or a major US aggregator (OpenRouter / Together / Fireworks / Groq). Include DeepSeek / Qwen **if they place**. Tag origin **US / EU / CN** (others if needed) |
| Free / open | Separate strip. Do not mix into “best coding” |
| Cursor board | Intersect America ranks with models pickable in **this** IDE. Prove membership from (1) this session’s Task `model` enum and (2) a live Cursor model-list lookup (docs / changelog / settings), not memory |
| Missing data | Drop the category or mark `Assumption (unverified)` for that row. Do not invent a score |

## Categories (2–3 names each)

Use whichever **live page still leads**. Drop a row rather than invent:

| Category | Typical named benches (pick the live one) |
|----------|-------------------------------------------|
| General / chat | LMSYS / LMArena text, or a current chat-quality board with dates |
| Coding | SWE-bench Verified, LiveCodeBench, or the page that currently leads |
| High-reasoning | GPQA, AIME-class, or a current reasoning board with dates |
| Security | A **named current** cyber bench only. If none is current, **omit the row** |
| Agentic / tool-use | BFCL, tau-bench, or another named current agent bench. Omit if stale |

## Workflow

1. Search and fetch the actual leaderboard pages. Record **page date** (or “retrieved YYYY-MM-DD” if the page has no date) and **URL** per rank.
2. For each category, take the top 3 America-available names on that bench. Tag origin. Note if a CN/EU model placed but is America-available via aggregator.
3. Free/open strip: models that place **and** are open-weight or a published free tier this week. Separate from the main ranks.
4. Cursor this week: intersect. A model is Cursor-pickable only if it appears in **this session’s Task `model` enum** or on a **live** Cursor docs/changelog/settings list fetched now. If the live Cursor list cannot be fetched, say so and only use the Task enum.
5. Write/update the workspace canvas (see `references/canvas-layout.md`):
   `~/.cursor/projects/<workspace-id>/canvases/model-leaderboard.canvas.tsx`
6. One short chat line: canvas is an editor tab; close the tab to hide; `/models` again to refresh. Include a markdown link to the `.canvas.tsx` file.

## Do not

- Answer from training or last week’s chat
- Invent a 1–10 or a composite “best overall”
- Mix free/open into the main coding/chat ranks
- Name a Cursor model that was not proven this session or from a live Cursor list
- Cache winners in global memory
- Skip WebSearch because “you already know”

## Commands

Slash: `/models` (`dotfiles/cursor/commands/models.md`)
