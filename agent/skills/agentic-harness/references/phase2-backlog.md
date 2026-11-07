# Phase 2 backlog

Document only for deferred installs — Phase 0–3 items below marked **Live** are in the hub.

| Tool / lane | Status | Why |
|-------------|--------|-----|
| context-engineering (skill) | **Live** | Cost/cache/retrieval playbook |
| grounding (skill) | **Live** | Risk-based RAG; assumption trail if unverified |
| captain-crew (skill) | **Live** | Cursor-native Firstmate bridge |
| lavish / lavish-axi | **Live** (Phase 1) | Interactive HTML annotate + agent feedback; `Ensure-Lavish.ps1` |
| quota-axi + usage canvas | **Live** (Phase 2) | `Ensure-QuotaAxi.ps1`, skill `usage-canvas` (explicit invoke; `/usage` command retired — Cursor re-injected it); editor-tab canvas, stacked meters |
| treehouse | Phase 3 — **Live** | `Ensure-Treehouse.ps1` (install **or upgrade** to GitHub latest). The one floating hub tool (`machine/pins.yaml`). captain-crew `treehouse-lease.md`; `%LOCALAPPDATA%\treehouse` |
| verify.ps1 BAT + pins | **Live** | `machine/verify.ps1` at the end of rebuild. `machine/pins.yaml` pins lavish-axi and quota-axi; rebuild installs those versions and does not fail when npm is newer. Bump with `Update-PinnedPackages.ps1 -Apply`. Smoke map: `machine/smoke-map.json` |
| Python port of hooks/verify | Deferred | One line only. No work in this rework. |
| no-mistakes (Go binary) | Soft gate skill first | Full git-proxy gate later; Cursor skill: `no-mistakes` |
| firstmate (full distro) | Phase 4 — deferred | Needs non-Cursor harness + mux backends; use `captain-crew` instead |
| gnhf | Phase 4 — deferred | Overnight long-running loops / batch lane |
| WezTerm / tmux / Neovim | Rejected for this machine | Cmder + IntelliJ + Notepad++ instead |
| Claude Design (claude.ai/design) | Optional manual | Design-system studio outside Cursor; not in rebuild |
| production-planning (PRD/spec/tickets/prime/TDD) | **Live** (opt-in) | Explicit invoke only (`/production-planning`, `/prd`, `/spec`, `/tickets`, `/prime`, `/validation-tdd`); default remains solo Plan → implement → no-mistakes |
| Quality-gate deepeners | Optional later | Solo/drills vs prod/OSS bars; CI wait; security scan off-by-default + risk/ask; mid-task smoke; Sonar/Go binary deferred — plan `context_and_phase2` |
| Upstream CLI vendor/pin | **Live** (personal hub) | lavish-axi spare in `dev-hub-personal\vendor\lavish-axi` (npm tarball + source). Default remains `npx -y`. quota-axi / treehouse still optional. Soft no-mistakes already hub-local. |

**Cursor soft gate:** skill `no-mistakes` under `dev-hub/agent/skills/no-mistakes` — default-on before push/PR unless bypassed. Upstream binary docs: that skill’s `references/upstream-tool.md`.

Sources: https://www.youtube.com/watch?v=5N-okeDdIuI · https://www.youtube.com/watch?v=2TgYw9wXv5s · https://www.youtube.com/watch?v=kPN564Kol14 · https://axi.md/ · https://github.com/kunchenguid/lavish-axi · https://github.com/kunchenguid/quota-axi · https://addyo.substack.com/p/agentic-code-quality
