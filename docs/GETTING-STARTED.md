# Getting started

## Clean machine

1. Install Git and Node.js LTS if you do not already have them. Winget is expected on Windows; the script uses it for the rest. GitHub CLI is optional (rebuild installs it when winget is present).
2. Create roots (or let bootstrap do it):
   - `C:\Programs`
   - `C:\Projects`
3. Clone this repo:

```powershell
git clone https://github.com/dhelman999/dev-hub.git C:\Projects\dev-hub
cd C:\Projects\dev-hub
```

4. Bootstrap and apply:

```powershell
.\machine\bootstrap.ps1
.\machine\rebuild.ps1 -Target All
```

`bootstrap.ps1` creates the roots, checks for winget, and prints an optional Scoop install tip. Scoop is **not** required for Cmder / Cursor / skills.

`rebuild -Target All` (without `-SkipPackages`) will:

| Layer | Auto |
|-------|------|
| Dev | winget packages from `packages.yaml` (Notepad++ prefers `C:\Programs\Notepad++`, often falls back to Program Files); Scoop CLIs if Scoop is installed; **Cmder** to `C:\Programs\cmder` if missing; **Update-Clink** (latest Clink + `themes\`); **Hack Nerd Font**; Apply-Cmder configs, no sign-in shortcut; classic Win11 context menu; PowerShell 7+ profile copy |
| Agent | skills junctions + `AGENTS.md` hardlinks (generated file if personal overlay exists); optional personal skill junctions; Cursor and/or Claude Code UI files (`-AgentSurface Both` default); soft OpenWhispr + Lavish; quota-axi unless `-AgentSurface Claude`; Claude Code CLI soft-check unless `-AgentSurface Cursor` |

5. Optional: clone private personal skills (skip if you do not have access):

```powershell
git clone https://github.com/dhelman999/dev-hub-personal.git C:\Projects\dev-hub-personal
.\machine\rebuild.ps1 -Target Agent -SkipPackages
```

Details: [PERSONAL-HUB.md](PERSONAL-HUB.md).

6. Still manual:

| Item | Notes |
|------|--------|
| **OpenWhispr** | Install yourself; rebuild only detects and points at `agent\OPENWHISPR-SETUP.md` |
| **IntelliJ / Toolbox** | Install yourself; see [PATHS.md](PATHS.md) |
| **Cursor Attribution / Agent Review** | Set once in Cursor Settings (not automated) |
| **Cursor** | Install yourself. Close Cursor before Agent apply. |
| **Cursor editor layout** | Restored from `dotfiles\cursor\editor-layout.json` into Cursor's state database on Agent apply, after Cursor is installed. Close Cursor first so the running app does not overwrite the keys on exit. |
| **Claude Code CLI** | Install yourself; `Ensure-ClaudeCode.ps1` only detects. Provider env (Bedrock, ZDR) is not set by this hub; check `/status`. |
| **Scoop** | Optional; `irm get.scoop.sh \| iex` then re-run Dev without `-SkipPackages` for ripgrep/fd/jq/… |

## Selective apply

```powershell
.\machine\rebuild.ps1 -Target Dev     # machine/terminal (packages + Cmder + font + configs)
.\machine\rebuild.ps1 -Target Agent   # AI skills/memory + Cursor and Claude Code files (Both)
.\machine\rebuild.ps1 -Target Agent -AgentSurface Claude -SkipPackages  # playbooks + Claude Code only
.\machine\rebuild.ps1 -Target All -AgentSurface Claude                   # Dev machine + Claude, no Cursor copies
.\machine\rebuild.ps1 -Target Dev -SkipPackages   # Apply-Cmder + profile/links only
.\machine\rebuild.ps1 -Target Agent -SkipPackages # junctions/hardlinks + default Both UI files
```

`-AgentSurface Both|Cursor|Claude` (default **Both**) is ignored for `-Target Dev`. Claude-only skips `~\.cursor\skills` and Cursor AppData copies. Per-repo `CLAUDE.md` (`@AGENTS.md`) is not stamped by rebuild; use `.\machine\New-ProjectClaudeMd.ps1` in a clone.

Lavish (skill `lavish`, `npx -y lavish-axi@<pin>` from `machine\pins.yaml`) still applies on the Claude surface. Cursor Canvas (`usage-canvas`, `/models`) does not.

`-SkipPackages` skips winget, scoop, `Install-Cmder` (and therefore **Update-Clink**), and Hack Nerd Font. To refresh Clink without a full package pass:

```powershell
.\machine\Update-Clink.ps1
```

## Where to edit what

| Change | Edit here | Then |
|--------|-----------|------|
| Public skill or `AGENTS.md` | `dev-hub\agent\` | Skills are live via junctions. Public `AGENTS.md` is the template; if a personal overlay exists, re-run Agent apply to refresh `~\AGENTS.md` |
| Personal / PII skill | `dev-hub-personal\skills\<name>\` | Linked skills are live via junction; `hide-from-catalog` stays private-hub-only. Re-run Agent apply when adding a folder or changing that flag |
| Personal global memory | `dev-hub-personal\agent\AGENTS.overlay.md` | Agent apply composes gitignored `generated\AGENTS.md` and hardlinks `~\AGENTS.md` to it |
| Context / cost playbook | skill `context-engineering` | Live under `agent\skills\` |
| Risk-based RAG / assumptions | skill `grounding` | Live under `agent\skills\` |
| Parallel captain/crew | skill `captain-crew` | Live; full Firstmate deferred |
| Interactive HTML review (Lavish) | skill `lavish` + `npx -y lavish-axi@<pin>` | Explicit invoke (`/lavish`); pin from `machine\pins.yaml`; soft-checked by `Ensure-Lavish.ps1` on Agent rebuild |
| Cursor usage canvas | skill `usage-canvas` | Soft-checked by `Ensure-QuotaAxi.ps1`; needs Node + sqlite3. Ask in chat. `/usage` slash command retired (Cursor leaked it into later turns). |
| Live model ranks | skill `model-leaderboard` + `/models` | Live WebSearch each invoke; canvas `model-leaderboard.canvas.tsx` |
| Rules-file drift | skill `rules-check-drift` + `/rules-check-drift` | Advisory; do not edit unless asked |
| Parallel worktrees (treehouse) | `treehouse get --lease` | Soft-installed/upgraded to GitHub latest by `Ensure-Treehouse.ps1`; playbook in captain-crew |
| Cmder look / aliases | tweak live Cmder, then `Capture-Cmder.ps1` | Commit `dotfiles\cmder` |
| Cursor always-on rules | `dotfiles\cursor\rules\` | `rebuild -Target Agent -SkipPackages` |
| Claude Code hooks / settings | `dotfiles\claude\` | same Agent rebuild (`-AgentSurface Both` or `Claude`); merges `hooks` into `~\.claude\settings.json` |
| Cursor slash commands (`/skills`, `/list`, `/models`, `/rules-check-drift`, `/handoff`, `/pickup`, `/stack-context`, `/production-planning`, `/prd`, `/spec`, `/tickets`, `/prime`, `/validation-tdd`) | `dotfiles\cursor\commands\` | same Agent rebuild; also skill `skills`. Do not re-add `/usage`. |
| Machine BAT | `machine\verify.ps1` | Runs at the end of rebuild. Also `machine\Invoke-HarnessTests.ps1 -Profile bat\|smoke\|full` |
| Deny policy | `machine\policy\Test-DestructiveCommand.ps1` | Cursor and Claude hooks dot-source it. Pre-push is opt-in: `machine\Install-RepoPrePush.ps1 -Repo <clone>`. It replaces an existing hook and warns when that hook differs from the hub template. |
| Config layers | `machine\config.defaults.yml`, optional `dev-hub-personal\config.yml`, `<repo>\.dev-hub\config.yml` | Commented keys are inactive. Skills read their own section when invoked. `skill_overrides.<name>` is a directory with `SKILL.md` that replaces that skill; deepest path wins |
| npx pins | `machine\pins.yaml` | Rebuild installs that lavish-axi and quota-axi version. A newer npm release warns and does not fail verify. Bump with `.\machine\Update-PinnedPackages.ps1 -Apply`. treehouse stays GitHub latest. winget and scoop packages upgrade on rebuild |
| Production planning (opt-in) | skills `prd`, `spec`, `slice-tickets`, `prime`, `validation-tdd`, `production-planning` | Explicit invoke only; default is solo Plan → implement → no-mistakes |
| Harness Excalidraw (two-loop, no-mistakes) | `docs\diagrams\` | Public; work/interview boards stay in `dev-hub-personal\diagrams\` |

### Lavish vs Cursor Canvas

| Surface | Use for |
|---------|---------|
| **Lavish** | Click-to-comment HTML **when you ask** (`/lavish`, annotate, review loop). Do not auto-start because a reply is a plan or comparison. |
| **Cursor Canvas** | Analytical chat artifacts (tables, inventories, **usage dashboard**, **model ranks**) beside the thread - not a click-to-comment product loop |

### Usage canvas (Phase 2)

- Live meters: ask for usage / skill `usage-canvas` → `npx -y quota-axi@<pin> --provider cursor --json` (`<pin>` from `machine\pins.yaml`) → `cursor-usage.canvas.tsx` in the workspace canvases folder
- Opens as an **editor tab** beside Agents (close tab to hide). Not dockable above/below the chat input.
- Content: three **stacked** bars (included / auto / API). No fake dollar costs.
- The `/usage` slash command is **retired**. Cursor was stuffing its body into later turns (and new chats after quit) as a hidden `<cursor_commands>` block. That is a [product leak](https://forum.cursor.com/t/slash-commands-silently-re-inject-text-from-previous-invocations-into-new-chats/160125), not a hub feature. Meters still work if you ask in chat. `/models` can leak the same way if it starts doing so.

### Model leaderboard

- Live ranks: `/models` or skill `model-leaderboard` → WebSearch named benches → `model-leaderboard.canvas.tsx`
- 1 / 2 / 3 per category only. America-available board + Cursor this week + a separate free/open strip. Never from training.

## Pin updates

`rebuild.ps1` downloads the versions in `machine\pins.yaml`. It does not move those pins when npm publishes a newer release, and `verify.ps1` stays green. The check prints a warning with the newer version.

To take the newer version, or a version you name:

```powershell
.\machine\Update-PinnedPackages.ps1            # show drift only
.\machine\Update-PinnedPackages.ps1 -Apply     # write npm latest, then smoke
.\machine\Update-PinnedPackages.ps1 -Apply -Name lavish-axi -Version 0.1.96
```

`-Apply` restores the previous `pins.yaml` if `Test-PinnedPackages.ps1` fails. treehouse is not in this file's `packages:` list; `Ensure-Treehouse.ps1` still tracks GitHub latest.

## After editing skills or AGENTS.md

Skill body edits under `agent\skills` are live immediately (junctions).

Public `agent\AGENTS.md` is the portable template. If `dev-hub-personal\agent\AGENTS.overlay.md` exists, `~\AGENTS.md` is a generated compose - re-run Agent apply after either file changes:

```powershell
.\machine\rebuild.ps1 -Target Agent -SkipPackages   # repair links / re-copy UI files / recompose AGENTS.md
```
