---
name: no-mistakes
description: >-
  Cursor-native soft gate before commit/push/PR: intent, build/test, style,
  diff review, then ship only when green. Ship postures: push, pr, or hold
  (gate then wait for human review). Default-on when shipping unless the user
  says skip no-mistakes / bypass gate. Use when the user asks to no-mistakes,
  validate before push, gate/ship safely, open a PR, push a branch, hold after
  the gate, or /no-mistakes — even if they only say "ship it", "push", "create the PR",
  "open a PR", "ready for review", "gate", or "don't push yet". Prefer this over
  pushing unvalidated agent work. Not the Kun Go binary yet.
---

# no-mistakes (soft gate)

Cursor-native pre-ship validation. Inspired by
[kunchenguid/no-mistakes](https://github.com/kunchenguid/no-mistakes); the Go
git-proxy binary is **not** required (see `references/upstream-tool.md`).

**When it runs.** Read `run` from this skill's config (`default` unless a file overrides it). Read `go_ahead` the same way (`off` unless a file overrides it).

- `default` — about to commit (if shipping), push, or open a PR after agent work: **run this gate** unless the user explicitly bypasses.
- `on-request` — do **not** run on ship, push, or PR. Run only when they name no-mistakes, the soft gate, or `/no-mistakes`. Ack the skip in one line when you ship without it.

`destructive-actions` still applies when the gate does not run.

**Prefer this over Cursor "Agent review on commit"** (Quick/Deep auto-review).
Keep that product setting **off** — quality control goes through this soft
gate, not light mid-task/commit auto-reviews. Do not suggest enabling it.

**Destructive ops:** orthogonal skill `destructive-actions`. Run an **early
destructive plan scan** before long checks; Tier B/C must clear up front. Gate
green never authorizes Tier C (`yes authorize permanent deletion` still required).

**Security review (planned, not implemented):** optional step, **default OFF**.
When implemented: run only on **risk heuristics** (auth/crypto/network/secrets/
permissions/PII stores) or **explicit user ask**; allow `skip security review`.
Do not enable for every ship by default. Until a dedicated security-scan
step exists, use `/review-security` when the user asks or when the diff
touches auth, crypto, network, secrets, or permissions. Secrets and PII
remain **ask-you**. If the parent confirms either **before** §5, skip the
dedicated review subagent (see `references/soft-gate.md`).

## Announce (required)

First user-visible line when the skill runs:

> Running **no-mistakes** soft gate (**validate-only** | **task-first**). Say **skip no-mistakes** / **bypass gate** to ship without the full checklist.

Proceed immediately after that line (not a permission prompt). **Always** end with
the outcome summary in `references/soft-gate.md` (status, mode, ship posture,
**auto-fix cycles used/5**, **issues auto-fixed**, ask-you count, checks, ship
result) so it is obvious the gate ran and what it did.

## Bypass

Treat as bypass (ack in one line, then normal git rules — no checklist):

- `skip no-mistakes`, `skip no-mistake`, `bypass gate`, `skip soft gate`
- `just push` / `push without gate` / clear “no gate” intent

## Mode selection

| Invocation | Mode |
|------------|------|
| Bare `/no-mistakes`, “validate before push,” “run the soft gate,” “gate this,” ship/PR/push with work already done | **Validate-only** |
| `/no-mistakes <task>`, “do X then no-mistakes,” “implement X and ship/validate” | **Task-first** |
| Ambiguous | **Validate-only** — do not invent a task |

**Task-first:** do the work → commit on a feature branch if shipping → soft gate → ship only if green (or bypassed).

## Ship posture (after the gate is green)

The gate always runs first (auto-fix capped at **5** cycles). Ship action is chosen only from the user’s wording — do not infer size of the change:

| Posture | Say / trigger | After green |
|---------|---------------|-------------|
| **push** | **“push”** or **“ship it”** | Commit (if needed) → **push**. No PR unless they also said create the PR. If the gate is **blocked**, do not push. |
| **pr** | **“create the PR”** or **“open a PR”** | Commit (if needed) → push → **`gh pr create`** with the outcome summary in the **PR body** (never the commit message). If the gate is **blocked**, do not push or open a PR. |
| **hold** | **“ready for review”**, **“gate”**, **“don’t push yet”** (also: bare `/no-mistakes`, “run the gate”, “run the soft gate”, “validate before push” with no ship verb) | **Stop.** No push, no PR. Outcome summary + wait for an explicit follow-up (`push` / `ship it` / `create the PR` / further edits). |

- If push/PR and hold cues both appear, **hold** wins.
- After **hold**, a later **“push”** / **“ship it”** / **“create the PR”** re-runs the gate if the tree changed since the green run; if unchanged, may ship without a full re-gate.
- **`go_ahead`** (config, default `off`): when `on`, **push** and **pr** stop after
  the outcome summary and `git diff --stat base...HEAD`, and ship only after an
  explicit human go-ahead for that diff. When `off`, ship on green as above.

## Finding classes

Load `references/finding-classes.md`.

- **auto-fix** — agent fixes the **reported instance** and continues (tests, style, mechanical); **max 5** focused fix/re-check cycles per gate run, then block + ask-you. If the smallest honest remedy would **grow the diff**, it is not auto-fix (`finding-classes.md` → Keep auto-fix on the reported instance).
- **ask-you** — stop, quote finding, wait for approve / fix guidance / skip (includes secrets **and** PII / personal identifying information — see `finding-classes.md`). Changing a test to make it pass is ask-you, never auto-fix (`finding-classes.md` → Tests are the evidence). Also: honest fix would extend the change (new abstraction, algorithm swap, extra call sites). Confirmed secrets or PII **before** §5 → skip the dedicated review subagent; emit BLOCKED; wait. Other ask-you (intent, API contract, scope) still get §5 if it has not launched.
- **no-op** — summary only.

## Soft gate steps

Load `references/soft-gate.md`. **Run-then-report** (not a per-step wizard).
After intent: **ground** load-bearing assumptions (skill `grounding`: block
on a high-stakes miss, assume and continue when the stake is low), then the **early destructive plan scan** (`destructive-actions`) before
build/test/review. Pause for **ask-you**, Tier B/C destructive permission, or
the **5-cycle** auto-fix cap. Interactive step-by-step only if the user asks
for that run.

**Diff review** must use a **dedicated review subagent** (not this chat’s
implementation context) — see soft-gate §5 — **unless** the parent already
confirmed secrets or PII. Then skip §5 (`Diff review: skipped-early-safety`);
do not launch a reviewer for a second look. Default: **newest Grok** on
this session’s Task `model` list (prefer `fast` of that same version if
listed). Else newest Composer. Escalate to the **newest** Claude Opus
thinking tier only when Risk is high or the diff touches security. Never pin a numeric slug
in this skill — slugs go stale. Never pick an older Grok (e.g. 4.5) when
a newer one (e.g. 4.6) is on the list.

**Second reviewer (blind to intent).** Every gate also launches a second, fresh
review subagent on the newest Composer (never the first reviewer's model; never a
pinned slug), in parallel with the first. It gets only the repo path, the base ref,
how to get the diff and the untrusted-data rule: **no intent, no criteria, no list of
where to look, no test results** (`references/soft-gate.md` §5). Its findings are
listed as written. Mechanical or doc findings inside the change are auto-fixed like
any other; the rest go to the human as one ask-you. The first reviewer alone
gets the acceptance criteria. Skipped with §5 on `skipped-early-safety`.

## When to load references

| Need | Read |
|------|------|
| Checklist, build/test discovery, outcome format | `references/soft-gate.md` |
| This skill's config keys only | `powershell -NoProfile -File C:\Projects\dev-hub\machine\Read-DevHubConfig.ps1 -Section no-mistakes -ProjectRoot <repo>` when a user or project config file exists. Defaults: `run=default`, `risk_default=low`, `security_review=skipped`, `go_ahead=off` |
| auto-fix vs ask-you vs no-op | `references/finding-classes.md` |
| Second reviewer prompt (blind to intent) | `references/blind-reviewer.md` |
| Deletes / wipes / force-push / history rewrite | Skill `destructive-actions` |
| Kun binary install later | `references/upstream-tool.md` |
