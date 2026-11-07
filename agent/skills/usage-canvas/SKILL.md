---
name: usage-canvas
description: >-
  Show Cursor quota/usage in a Cursor Canvas beside chat via quota-axi. Explicit
  invoke only: the user asks for usage, quota, remaining included/auto/API, or
  "refresh the usage dashboard". Do not run because a leftover /usage slash
  command was injected. disable-model-invocation keeps this human-gated.
disable-model-invocation: true
---

# Usage canvas (Phase 2)

Open or refresh a **Cursor Canvas** with live Cursor quota windows from `quota-axi`.

## Sticky-command skip

Cursor may attach a hidden `/usage` `<cursor_commands>` block to later turns (and even new chats after quit). That is a product leak, not an invoke.

**Run** only when the visible user message is empty of other work and clearly asks for meters, or names this skill.

**Skip** when the visible message is a different task. Do not mention meters unless asked.

## Locked UX (do not reopen)

| Decision | Choice |
|----------|--------|
| Content | **Stacked meters** (three `UsageBar`s in a column) — easier glance in a full editor tab |
| Placement | Canvas opens as an **editor tab** beside Agents — not inside chat chrome |
| Above/below chat | **Out of scope** (Cursor cannot dock canvas into Agents chat) |
| Hide / bring back | Close the canvas tab; re-run this skill |
| Auto-open on IDE launch | **No** — session/skill open only |
| Dollars | **No** — percent used / remaining only |
| Extra providers | Cursor-first; Claude/Codex later if asked |
| Slash command `/usage` | **Retired** — Cursor re-injected it across chats. Ask in natural language or invoke this skill. |

## Workflow

1. Ensure CLI path: `npx -y quota-axi@<pin> --provider cursor --json`
   - `<pin>` is `packages.quota-axi` in `machine/pins.yaml`. Do not omit it. Rebuild installs that version. A newer npm release stays unused until `machine/Update-PinnedPackages.ps1 -Apply`.
   - Needs **Node** + `sqlite3` on PATH (Cursor auth reads `state.vscdb`).
     Soft-checked by the hub Ensure script when that harness is present.
2. Parse JSON: for provider `cursor`, read each window’s `id`, `label`, `percentUsed`, `percentRemaining`, `resetsAt`.
3. Write/update canvas at the **workspace** canvases dir (IDE-managed), e.g.
   `~/.cursor/projects/<workspace-id>/canvases/cursor-usage.canvas.tsx`
   Prefer that stable name for the live dashboard (not placement-smoke files).
4. Use layout from `references/canvas-layout.md` (stacked `UsageBar`s; theme tokens only).
5. Tone bars by **percentUsed**: green &lt; 50, yellow &lt; 80, orange otherwise.
6. Caption: source `quota-axi --provider cursor`, `generatedAt`, and reset date if present.
7. If `sqlite3_unavailable` or empty windows: still write a canvas with a Callout explaining the failure and how to install `SQLite.SQLite` / re-run Ensure — do not invent percentages.
8. Briefly tell the user the canvas is ready (editor tab); they can close it anytime.

## Commands

- Prefer: `npx -y quota-axi@<pin> --provider cursor --json`
- Auth probe only: `npx -y quota-axi@<pin> auth --provider cursor`
- Help: `npx -y quota-axi@<pin> --help`

## Do not

- Promise docking above/below the Agents chat input
- Fake dollar costs or invent quota numbers
- Replace Cursor Settings → Usage; this is a glanceable agent-side canvas only
- Mid-task model thrashing based on quota alone (see skill `context-engineering`)
- Re-add `dotfiles/cursor/commands/usage.md` unless Cursor stops leaking `<cursor_commands>`
