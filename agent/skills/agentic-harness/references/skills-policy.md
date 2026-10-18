# Skills install policy

## Commands

```powershell
npx skills find <query>
npx skills add <owner/repo> --list
npx skills add <owner/repo> --skill <name> -g -a cursor -a claude-code --copy -y
npx skills list -g
```

Discover: https://skills.sh

## Policy (why)

- Skills run with full agent permissions — treat third-party skills as code execution
- Do **not** `npx skills add … --all`
- Do **not** install viral “make agents better” packs without published evals
- Curated install already present: `skill-creator` (`anthropics/skills`)

## Skills in the public hub

Canonical directory: `C:\Projects\dev-hub\agent\skills`

- `agent-workflow`
- `java-coding-style`
- `stack-context` (unfamiliar language/stack: detect, pin verify loop, prune rule packs; `/stack-context`)
- `agentic-harness`
- `context-engineering` (cost / cache / retrieval / phase routing)
- `grounding` (stake classifier: block on a high-stakes miss, labeled assumption otherwise)
- `handoff` / `pickup` (disk session file; `/handoff` `/pickup`; do not compact)
- `captain-crew` (Cursor-native parallel captain/crew)
- `lavish` (HTML annotate review via lavish-axi; **explicit invoke** `/lavish`; upstream kunchenguid)
- `usage-canvas` (Cursor quota meters via quota-axi; explicit invoke; `/usage` slash retired)
- `model-leaderboard` (live 1–3 ranks per category + `/models`; never from training)
- `rules-check-drift` (advisory AGENTS.md / CLAUDE.md drift check + `/rules-check-drift`)
- `skills` (human `/skills` or `/list` — one-line catalog)
- `no-mistakes` (Cursor soft gate; Go binary still deferred)
- `destructive-actions` (delete/wipe/force-push permission tiers; Cursor shell hook is the backstop)
- `skill-creator` (upstream; do not rewrite casually)
- `production-planning` (opt-in orchestrator: PRD → spec → tickets; `/production-planning`)
- `prd`, `spec`, `slice-tickets`, `prime`, `validation-tdd` (standalone; explicit invoke / slash only)

## Personal skills (private companion)

Canonical directory: `C:\Projects\dev-hub-personal\skills` (optional)

`link.ps1` junctions a personal skill into `agent\skills` only when the personal hub is present **and** the skill is not `hide-from-catalog`. Never commit these into `dev-hub`. Do **not** enumerate personal skill names in this public file (interview / screen-share).
