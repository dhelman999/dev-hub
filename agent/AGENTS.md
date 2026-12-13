# Global agent memory

Keep this file short. Everything here is loaded into every session across projects.
Put procedural / conditional knowledge in skills under `C:\Projects\dev-hub\agent\skills\`, not here.

## Communication

- Prefer plain ASCII dashes (`-`) over em dashes in prose you write for me (PR descriptions, commit messages, docs).
- Be direct and concise. Do not pad responses.
- Never add `Co-authored-by: Cursor <cursoragent@cursor.com>` (or any agent co-author trailer) to commits. See skill `java-coding-style`.
- I dictate via OpenWhispr; proper nouns get mangled. If a name is close to this conversation, silently correct it and continue. Only ask if it could be a genuinely new company or person.

## How to work with me

- Prefer outcomes and the why over micro-instructions. Act like a capable engineer given a goal, not a typist given keystrokes.
- In Agent mode, while this dev harness is in use: **do not ask permission to edit.** Just do the in-scope work, including markdown notes, study cards, plans, and the Shell/Write commands that create or update them. Hub apply-path files still use the harness-touch test when the ask was not harness work (ask once: "Should this go into the harness?"). Lavish only if I named it (`/lavish`). Deletes/wipes/history rewrite: skill `destructive-actions` (Tier C needs `yes authorize permanent deletion`). Details: skill `agent-workflow`.
- When I correct a mistake, update the relevant project `AGENTS.md` or extract a skill so it does not repeat. Portable global prefs go in public `dev-hub\agent\AGENTS.md`. Pipeline names, PII, or this-machine-only rules go in `dev-hub-personal\agent\AGENTS.overlay.md`, then `.\machine\rebuild.ps1 -Target Agent -SkipPackages`.
- Do not take back control by doing work manually that an agent should retry with better guidance.

## Path conventions

- Dev tools → `C:\Programs\<tool>` when the installer allows a custom path.
- Git clones / project repos → `C:\Projects\<name>` (never Desktop/Documents/home root).
- Public hub (machine + shared AI) → `C:\Projects\dev-hub`. Apply with `.\machine\rebuild.ps1 -Target Dev|Agent|All`.
- Optional private personal skills → `C:\Projects\dev-hub-personal` (may be absent). Never commit PII into `dev-hub`.
- Installer exceptions (Program Files / Local\Programs) → document in `dev-hub\docs\PATHS.md`.

## Reproducibility (hard rule)

Anything that changes the **dev environment**, **agent harness**, or **agentic engineering** workflow must be checked for hub inclusion: land it under `C:\Projects\dev-hub` (skills, `dotfiles\`, `machine\*.ps1`, `packages.yaml`, docs) so `bootstrap` / `rebuild` can regenerate another machine. Do not leave one-off machine-only tweaks undocumented. Details: skill `agentic-harness`. If there is a good reason to not do this rule, say an extremely specific tool/program that isn't really necessary (such as OpenWhispr), make sure to document/state that this was excluded.

## Privacy (hard rule)

Never commit passwords, tokens, claim IDs, financial figures, medical data, home address, or other PII into `dev-hub` or any public repo. Personal skills belong in `dev-hub-personal` only.

## Technical decisions

- **Reuse before invent (any language):** search the repo and its current dependencies for an existing helper, utility, abstraction, algorithm, or pattern before writing a new one; extend it and match the surrounding style instead of forking a near-duplicate. Procedure: skill `java-coding-style` → "Reuse before invent".
- Do not overweight human-era development cost when choosing designs. Agents can implement ambitious options quickly; bias toward quality, clarity, and maintainability.
- For bugfixes: reproduce end-to-end in a setting close to the user experience before patching. Prefer E2E checks over unit tests alone when guarding product behavior.

## Project pointers

- Default Agent-mode execution style: skill `agent-workflow`.
- Production planning (opt-in PRD/spec/tickets/TDD): `/production-planning` or `/prd` `/spec` `/tickets` `/prime` `/validation-tdd`. GATE interview; offer the next skill; do not write the chain from assumptions. Default is solo Plan → implement → no-mistakes; do not volunteer the chain.
- Context budget: skill `context-engineering` (narrow retrieval, no whole-repo dumps, no mid-task model switch).
- High-stakes claims: skill `grounding` (block when a high-stakes lookup fails or contradicts; otherwise a labeled assumption).
- Parallel agents (Cursor captain/crew): skill `captain-crew`.
- Skill catalog reminder: `/skills` or `/list` (skill `skills`).
- Live model ranks this week: `/models` (skill `model-leaderboard`; never from training).
- Steering-file drift check: `/rules-check-drift` (advisory; do not edit unless asked).
- Java formatting / compile conventions: skill `java-coding-style`.
- Skill overrides: `skill_overrides.<name>` in config is a directory with `SKILL.md` that replaces that skill. Deepest layer wins. Read that path instead of `agent\skills\<name>`.
- Unfamiliar language / framework (live coding, take-home, new repo): skill `stack-context` (`/stack-context`).
- Hub layout and tooling: skill `agentic-harness` (canonical: `C:\Projects\dev-hub`).
- Deletes / wipes / force-push: skill `destructive-actions`.
- GitHub: `gh` is already authenticated for this clone. Clone/commit/push only when asked; account details live in `agentic-harness` → `references/github-dhelman999.md` (operator identity, not a portable playbook).
- **Do not put project-specific rules here** (paths, compile recipes, repo quirks, one-off workflows). Keep this file global and short. Put those in the **local project's** `AGENTS.md` / docs, or in a **skill** that loads when that context is needed.

## Personal overlay

Private bullets are not stored in this file. If `dev-hub-personal\agent\AGENTS.overlay.md` exists, Agent apply appends them into matching sections of the generated `~\AGENTS.md`. See `docs\PERSONAL-HUB.md`. Do not edit `~\AGENTS.md` by hand; it is generated when the overlay is present.
