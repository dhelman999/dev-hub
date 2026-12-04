# Soft gate checklist

## UX: run-then-report

1. Announce skill + mode (+ bypass hint) — see `SKILL.md`.
2. **Early destructive plan scan** (skill `destructive-actions`) — before long build/test/review.
3. Run mechanical steps back-to-back; apply **auto-fix** without pausing (**max 5** fix/re-check cycles — see `finding-classes.md`).
4. Pause **only** on **ask-you** findings, Tier B/C destructive permission waits, or when the auto-fix cap is hit. Confirmed **secrets** or **PII** before §5 → skip the dedicated review subagent (do not launch it).
5. Emit an **outcome summary**, then apply **ship posture** (`push` / `pr` / `hold`) only if green (or user bypassed), and, when config `go_ahead` is `on`, only after an explicit human go-ahead (§6). **hold** means stop with no push/PR.

Do **not** wait for approve after each step unless the user said “gate step by step” for this run — **except** Tier B/C from `destructive-actions` (must clear up front).

## Steps

### 1. Intent

State in 2–4 sentences what the user set out to accomplish (goal + tradeoffs),
not a file list. Use this when classifying ask-you vs deliberate choices.

**Acceptance criteria.** List 2-5 numbered criteria the change must meet: from the
ticket, the plan or the user's ask, in that order. With none written down, derive
them from the intent and mark each `(derived)`. Each needs proof before ship (a test
that ran, a command's output, a manual check) and the outcome maps each criterion to
its proof or `UNPROVEN`. Only the first reviewer sees the criteria (§5).

### 1a. Ground (non-blocking)

Load skill **`grounding`** only if the intent rests on a claim that could be wrong: an API/CLI signature, product behavior, framework version, or a design decision this ship locks in.

Follow skill `grounding` at its configured `report_level` (default `low`). At or above that level, a failed or contradicted lookup stops the decision and emits the correction block. Below it, continue. A later build or test failure is still a correction with `source: build` in this outcome block.

### 1b. Early destructive plan scan (required)

Load skill **`destructive-actions`**. Before build/test/review:

1. List deletes, wipes, force-pushes, or history rewrites **already known** for this ship (user ask, diff, ship steps).
2. Classify each Tier A / B / C.
3. **Any Tier B or C** → **stop immediately**, list targets, get approval (normal yes for B; exact `yes authorize permanent deletion` for C). Do **not** start long checks until cleared.
4. **None or Tier A only** → continue the gate with no pause.
5. If a later auto-fix invents a new Tier B/C destroy → stop then; prefer fixes that avoid surprise major destruction.

`skip no-mistakes` does **not** bypass Tier C. Gate green never authorizes Tier C.

### 2. Scope / branch

- Prefer a **feature branch** for ship/PR work.
- **ask-you** if about to force large WIP onto `main`/`master`/`develop` in an unusual way, push secrets, or push **PII / personal identifying information**.
- History rewrite / force-push / mass delete → skill `destructive-actions` (early scan + execute-time).

### 2b. Early safety skip (secrets / PII)

Before launching §5, glance at the working-tree / PR diff for **secrets**
(passwords, API tokens, private keys) and **PII** (see `finding-classes.md`).
If either is **confirmed**:

1. **Stop.** Quote the finding. Do not push/PR.
2. **Do not launch** the dedicated review subagent (§5). Independent
   confirmation is not worth the tokens once ship is already blocked.
3. Emit the outcome summary as **BLOCKED** with
   `Diff review: skipped-early-safety`.
4. Wait for approve / fix guidance / skip.

Do **not** skip §5 for other ask-you (intent, public API contract, “is this
the intended behavior?”, remedy would extend the change). Those still need the unbiased reviewer.

On confirmed secrets/PII, §5 is the mandatory skip. Build/test/style may be
omitted (`n/a`) or finished if already cheap / in flight; do not start new
expensive work.

If secrets/PII are first found **by** the §5 subagent, treat as ask-you as
usual (that spend already happened).

### 3. Build and test

Discover how **this repo** proves the change. Do not keep a project-name
command table in this skill.

1. Prefer the project's own docs (`README`, `AGENTS.md`, `CONTRIBUTING`, `scripts/`).
2. Else run the standard command for the stack that is actually present:
   `mvnw`/`mvn test`, `npm test`/`pnpm test`/`yarn test`, `go test ./...`,
   `dotnet test`, `cargo test`, `pytest`, and similar.
3. If no test/build command is discoverable, say so in the outcome summary
   (`build/test: n/a — no project recipe`) rather than inventing one.

Failing tests from this change → **auto-fix** the reported failure **in the production code** (never by editing the test: `finding-classes.md` → Tests are the evidence) → re-run the **relevant** test (that class / that command), not an extra full-reactor pass inside the fix cycle unless that is the only recipe. Cannot fix without growing the change → **ask-you** or block ship.

**False-green run (every new or changed test).** After the tests pass, prove each new
or changed test can fail:

1. Make a scratch checkout of the merge base outside the repo
   (`git worktree add <temp> $(git merge-base <base> HEAD)`), the same point the
   review diff starts from. Copy only the new and changed test files from the working
   tree into it. Production files stay at the merge base.
2. Run only those tests there, with the same command as above.
3. A test written to prove the change must **fail at its own assertion** there. One
   that **passes** is a false green: report it as a violation. Tightening it is
   **auto-fix**; a test the change does not need is **ask-you**. A test that keeps
   existing behavior (a regression guard, a valid-input case beside a new rejection
   case, a refactor's tests) is expected to pass: record `passes on base: expected`.
   Case-table tests count as one result: a loop that stops at its first failed
   assertion never shows which later cases ran.
4. A failure before the assertion proves nothing: a build error (usual for a new
   interface), a missing fixture, dependency or import. Record
   `not checked: <what failed>` for that file only.
5. Remove the scratch checkout (`git worktree remove --force <temp>`), then re-confirm
   the real tree is untouched (`git status --short` unchanged).

This runs instead of trusting the reviewer's guess, and it runs for every new test,
not only the ones a reviewer names. No new or changed tests: record `n/a`.

### 4. Style

- Follow the repo's formatter and style skill/docs if present.
- Mechanical style violations → **auto-fix**.
- The style skill's conventions include **reuse before invent** — catch obvious duplicates of an existing helper, utility, or pattern here and swap in the existing one (**auto-fix**). The §5 reviewer scans deeper (`finding-classes.md` → Reinvented code).
  - A reuse swap **changes behavior**, unlike formatting: **re-run build/test** after it (counts as a fix cycle). Never leave a swap as the last edit before ship with stale green tests.
- Parent agent may apply style; do not rely on this for deep review.

### 5. Diff review (dedicated subagent)

**Skip this step** when §2b already confirmed secrets or PII
(`skipped-early-safety`). Do not launch a reviewer “for completeness.”

**Do not** have this chat’s implementation context be the sole reviewer. The same
agent that wrote the code is biased and context-diluted.

Launch a **Task** subagent for review:

| Setting | Value |
|---------|--------|
| `subagent_type` | `generalPurpose` (or `explore`) |
| review-only | No `readonly` parameter exists — say it in the prompt: **read and report, do not edit files**. Parent applies fixes |
| `model` | **Default:** newest Grok on this session’s Task `model` list (prefer a `fast` slug of that same version if both exist). Else newest Composer. **Escalation only:** newest Claude Opus thinking tier on that list when `Risk` is high or the diff touches security, or the user asks for a deep review. Stake, not diff size. **Never** copy a versioned slug from this file or from a prior chat |
| `run_in_background` | `false` unless the user wants async |

**How to pick** (do this every gate; do not reuse last week’s slug):

1. Read the Task tool’s `model` enum **in this session**. Only those strings are legal.
2. Collect Grok slugs (`cursor-grok-*` or similar). If any exist, pick the **highest version number** (4.6 beats 4.5). If that version has both `fast` and `high`, prefer `fast` for a routine gate. **Do not** pick an older Grok because it has `fast` or `high` in the name.
3. If no Grok, pick the newest Composer slug the same way.
4. Escalate to the newest Opus thinking slug only when the bar above is met.
5. If a chosen slug is rejected, take the next newest in that family. Never fall back to a remembered slug that is not on this session’s list (`cursor-grok-4.5-high` is wrong once 4.6 is listed).

Prefer Grok or Composer for normal no-mistakes runs (cost/quota). Do not default to Claude Sonnet/Opus or OpenAI models for the review subagent unless the user asks or the escalation bar above is met.

**Second reviewer (blind to intent).** Launch it in the same message as the first, as a
fresh Task subagent (same `generalPurpose` / read-and-report rules) on the **newest
Composer** slug on this session's `model` list, picked by the same version rule as
above. It must not share the first reviewer's model; if the first is also a Composer
(no Grok listed), use the next-newest Composer family member that differs. None
differs → `Second reviewer: none (no distinct model)`. Never pin a slug in the repo.

Its whole prompt is `references/blind-reviewer.md` plus: the repo path, the base ref,
how to get the diff (`git diff base...HEAD` / PR range; for uncommitted work also
`git diff HEAD` and the untracked files that will ship) and the untrusted-data rule.
**Nothing else.** No intent, no acceptance criteria, no finding classes, no scans, no
design decisions, no test results, no list of where to look. A reviewer told where to
look looks there, and that list is where the author already looked.

- List every finding in the outcome under `Reviewer B:` as written, with its `sure`
  level, unfiltered. A mechanical finding inside the change (style, a typo, doc
  wording, a stale reference, a broken link, an unused import) is **auto-fix** on the
  reported instance like any other, within the 5-cycle cap; mark it `fixed` in the
  list.
- Every other finding (behavior, design, tests, security, or any `doubt`) goes into
  **one** ask-you that holds them all: keep, drop or hand each to the fixer. This
  reviewer does not know the intent, so it cannot tell a deliberate choice from a bug;
  only the human can. A kept finding is then classed like any other.
- Its `Reviewed:` list is **not** a coverage check (below): a file it skipped is still
  covered by the first reviewer.
- If it fails, returns no `Reviewed:` or `Verdict:` line, or Task cannot start it, try
  once more. Still failing → `Second reviewer: none (<reason>)` and
  `Human review required: yes (no second reviewer)`. This never blocks the gate.
- No second reviewer when §5 is skipped (`skipped-early-safety`) or the Task tool is
  unavailable (`parent-fallback`).

**Prompt the subagent with:**

- Repo path + branch
- User **intent** and the numbered **acceptance criteria** (from step 1). First
  reviewer only
- How to get the diff (`git diff` / `git diff base...HEAD` / PR range)
- Finding classes from `finding-classes.md` (auto-fix / ask-you / no-op) — explicitly scan for **secrets** and **PII / personal identifying information** (ask-you; see finding-classes)
- **Remedy-size classification** (required): for each finding, if the smallest honest remedy would **extend** the change (new type, algorithm swap, migrating other call sites, “while we’re here”) rather than **correct the reported instance**, class it **ask-you**, not auto-fix (`finding-classes.md` → Keep auto-fix on the reported instance)
- **Reinvented-code scan** (required): for every new helper, utility, abstraction, algorithm, or pattern in the diff, check whether the repo or an existing dependency already provides it, and whether it matches how neighboring code solves the same problem (`finding-classes.md` → Reinvented code)
- **False-green test scan** (required): for every new/changed test, judge whether it would still pass if the production change were reverted or the expected value inverted. Report weak assertions, mock-asserting-mock, tautologies, swallowed failures, over-mocked units, skipped/empty tests (`finding-classes.md` → False-green tests)
- Required return format: a list of findings `{class, severity, file, line?, description}`, then `Criteria:` (each criterion with the evidence that proves it, or `UNPROVEN`), `Reviewed:` (the files it read, each `full` or `part`) and a one-line `Verdict:`

**Parent agent then:**

0. **Coverage.** Compare the first reviewer's `Reviewed:` list with the changed files
   (tracked changes in the range plus untracked files that will ship; skip lockfiles,
   generated and binary files and list them by name). Files it did not list get **one**
   follow-up launch of a fresh first-reviewer subagent for those files only. Still
   missing → **BLOCKED**, with one ask-you naming the files: re-run, or review them by
   hand (`Human review required: yes (coverage gap)`). A review with no `Reviewed:`
   line at all counts as every file missing. After any later fix the changed files are
   re-reviewed, so re-check coverage on that pass.
1. Applies **auto-fix** findings itself (or a follow-up non-readonly pass), **on the reported instance only**, within the **5-cycle** cap. Do not “complete” an auto-fix by rewriting neighbors. If a later look shows the fixer overshot, **ask-you** to revert to the minimal fix — do not pile more repairs on the extra code.
2. Escalates **ask-you** findings to the user
3. Re-runs the **relevant** build/test/style for the changed area if auto-fixes landed (full project recipe stays gate steps 3–4, not each review-fix cycle)
4. If still red after 5 auto-fix cycles → block ship and ask-you with remaining failures

If Task/subagents are unavailable, fall back to parent review but **say so** in the outcome summary (`Diff review: parent-fallback`). Do not claim a subagent ran. Record the subagent id when one did.

### 6. Ship

Gate first (max **5** auto-fix cycles). Only if green (or bypassed), resolve **ship posture** from `SKILL.md`:

| Posture | Triggers | Action |
|---------|----------|--------|
| **push** | “push”, “ship it” | Commit if needed → push (after the go-ahead when `go_ahead` is `on`). No PR unless also requested. Blocked gate → no push. |
| **pr** | “create the PR”, “open a PR” | Commit if needed → push (after the go-ahead when `go_ahead` is `on`) → `gh pr create`. **Paste the outcome summary block into the PR body** so the gate record outlives the chat. Blocked gate → no push/PR. |
| **hold** | “ready for review”, “gate”, “don’t push yet”; bare `/no-mistakes` / “run the gate” | No push, no PR. Summarize and wait. |

**Go-ahead (`go_ahead`, default `off`).** Read it from this skill's config. With `off`,
push and pr ship on green as before. With `on`, after the outcome summary, show
`git diff --stat base...HEAD` for push and pr alike, then **stop and wait for an
explicit go-ahead for this diff**. Saying “push” earlier chose the posture; it is not
the go-ahead for a diff the user has not seen. A local commit is not gated, only code
leaving the machine. `hold` already stops here. Record
`Go-ahead: waiting | given | off`.

When a ship or auto-fix step **executes** a delete/wipe/force/history rewrite, follow skill `destructive-actions` (permission should already be cleared by the early scan when predictable).

## Outcome summary (required)

Always end a no-mistakes run with a compact block so the captain can see that the
gate ran and what it did. Fill every field (use `0` / `n/a` / `none` when empty).

**Ordering:** compose the block **before** shipping (posture `pr` needs it for the
PR body), then fill `Ship:` with the actual result. The PR-body copy cannot contain
its own URL — write `Ship: PR (this one)` there and keep the URL in the chat copy.

**Durability:** chat is not a record. On ship posture **pr**, paste this block into
the **PR body** (not the commit message). On **push** or **hold**, leave it in
chat only. **Never** append the block to a commit message — it is noisy and the
model slug goes stale.

```
no-mistakes: PASS | FIXED | BLOCKED | BYPASSED
Mode: validate-only | task-first
Ship posture: push | pr | hold
Base: <repo> <HEAD sha>
Risk: low | medium | high
Security review: ran | n/a | skipped
Diagrams: n/a
Auto-fix cycles: <used>/<max 5>
Issues auto-fixed: <count>  (tests / style / review mechanical — brief list OK)
Ask-you raised: <count>  (none | N — listed below)
Destructive plan: none | Tier A (N) | waiting Tier B/C | cleared
Diff review: subagent:<id> <model> files:<reviewed>/<changed> | parent-fallback | skipped-early-safety
Second reviewer: B <model> (<n> attempt(s)) | none (<reason>) | skipped-early-safety
Reviewer B: <its findings, each with its sure level and fixed | ask-you, one line each> | none
Violations: none | <label class what @ file -> fixed | open>, one line each
Human review required: yes (<guard>) | no
Intent: <one line>
Criteria: <N> | <n> proven, <n> unproven - one line each: <#> <criterion> -> <proof> | UNPROVEN
Checks:
  - build/test: pass | fail (detail)
  - false-green: <n> new/changed tests, <n> failed on base, <n> passed as expected, <n> false green, <n> not checked | n/a
  - style: pass | fixed | n/a
  - diff review: pass | N auto-fix | N ask-you | skipped-early-safety
Ask-you: <none | short list>
Go-ahead: off | waiting | given
Ship: pushed <ref> | PR <url> | held for your review | not shipped (reason)
```

### Field notes

| Field | Meaning |
|-------|---------|
| **PASS** | Green with no auto-fixes needed |
| **FIXED** | Green after one or more auto-fixes (still ship-eligible) |
| **BLOCKED** | Red, ask-you pending, a coverage gap, or the auto-fix cap - see below |
| **BYPASSED** | User skipped the gate |
| **Auto-fix cycles** | How many fix→re-check loops ran, out of **5**. Example: `2/5`. Cap hit → `5/5` and usually **BLOCKED** |
| **Issues auto-fixed** | Count of distinct mechanical findings actually fixed this run (not cycles). Optional one-line examples: `3 (2 style, 1 test)` |
| **Ask-you raised** | Count of findings that paused for the user |
| **Base** | Repo name plus `git rev-parse --short HEAD` |
| **Risk** | `low` / `medium` / `high` from stake (security, money, legal, public API, destructive), not from diff size. Default `low` unless the change's stake is higher |
| **Security review** | `ran` only if a security reviewer actually ran. `n/a` when the diff does not touch security. `skipped` is the default while that review stays off |
| **Diagrams** | `n/a` until diagram sync exists |
| **Violations** | Every non-no-op finding and how it ended - see below |
| **Criteria** | Each step 1 criterion and its proof, or `UNPROVEN` - see below |
| **Second reviewer** | §5 blind reviewer: model and attempts - see below |
| **false-green** | §3: counts from the base-code run of new and changed tests |
| **Go-ahead** | `off` when config `go_ahead` is off; `waiting` / `given` when on |
| **Human review required** | `yes` when Risk is high, a security-touched diff left Security review `skipped`, ask-you is pending, Diff review is `parent-fallback`, a coverage gap is left, or no second reviewer finished. Name the guard. Otherwise `no` |
| **Diff review** | `subagent:<id> <model> files:<reviewed>/<changed>` when §5 ran (id is the Task id, or `none` if the tool returned no id). `parent-fallback` if Task was unavailable - do not pretend isolation happened. `skipped-early-safety` when §2b confirmed secrets/PII and §5 was not launched |

**BLOCKED** covers: a red check, a pending ask-you, a coverage gap left after the
one follow-up review (§5), or the **5-cycle** auto-fix cap.

**Violations** lists every finding that was not a no-op, from any step: label,
class, what, where, and how it ended. It answers "what did the gate catch?"

**Criteria** maps each step 1 acceptance criterion to the test, output or manual
check that proves it, or `UNPROVEN`. Any `UNPROVEN` is an ask-you: ship without
that proof, or not. `(derived)` criteria say so.

**Second reviewer** gives the model and attempts of the §5 blind reviewer, or why
none ran. Its findings go on `Reviewer B:`, unfiltered.

Keep the block short — scannable in chat, not a second review essay.
