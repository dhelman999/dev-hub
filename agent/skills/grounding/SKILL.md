---
name: grounding
description: >-
  Stake classifier for claims that might come from training data. Block and
  show a correction when a high-stakes lookup fails or contradicts the claim.
  Low-stakes gaps continue with a labeled assumption. Build and test failures
  count as corrections in the ship report.
---

# Grounding (stake classifier)

Look up before you lock a design. Do not ask permission to look something up.

## Classifier

Read `report_level` first (`low` unless config says otherwise). Stop and emit the correction block only when the miss is at or above that level and the lookup failed or contradicted the claim.

| Level | Stop and report |
|-------|-----------------|
| `low` | Public API, security boundary, money, legal, destructive action |
| `medium` | Those, plus a medium design lock or a large code flaw (wrong algorithm, broken invariant) |
| `high` | Those, plus a non-trivial doc or behavior claim |

Below the level: do not block and do not emit a correction block. If you still proceed on an unverified bet, one `Assumption (unverified)` line is enough.

Do not hard-stop on wording, naming, or a claim you just read in the file this turn. Wording and naming stay below every level.

Compiler and test failures count as grounding corrections in the no-mistakes ship report with `source: build`. They are not a second system.

## When to retrieve

Retrieve (repo, hub, official docs, or a runtime check) when any of these are true:

- Product / UI / CLI / API behavior that changes across versions
- A design call that is expensive to reverse (auth model, data store, public API shape)
- Security, money, legal, medical, PII, or destructive git/fs operations
- "Does X exist / how does X actually work?" where a wrong yes/no would mislead
- The claim is not already sitting in files you just read this turn

Skip retrieve when:

- You just read the source of truth
- Mechanical edits inside code you already opened
- Low-stakes wording, naming, or restating the user's last message

When unsure whether it is high-stakes, retrieve. How narrowly to retrieve is skill `context-engineering`.

## Where to look (stop at the first solid hit)

1. This repo - Grep/Glob/Read, then run the command or test if that is the proof
2. Hub skills / `AGENTS.md` / project docs already in the tree
3. Official vendor docs (WebFetch a known URL, or WebSearch then fetch the doc page)
4. Runtime: `--help`, a probe, or the actual UI artifact

Do not cite a source you did not open. Training data is not a citation.

## Correction block

Every time a lookup contradicts the claim, or a high-stakes lookup fails, or a build/test failure corrects a premise, emit:

```text
grounding correction
claimed: ...
found: ...
source: file | command | url | build
using: ...
```

`using` is the corrected fact you will follow, or `blocked` when the high-stakes decision stops.

Low-stakes miss (continue):

```text
Assumption (unverified)
Could not find verifiable documentation so we are making an assumption:
<xyz>
```

## Config

When a user or project config file exists, read only the `grounding` keys:

`powershell -NoProfile -File C:\Projects\dev-hub\machine\Read-DevHubConfig.ps1 -Section grounding -ProjectRoot <repo>`

Default `report_level` is `low`. Do not load other sections into the prompt.

## What not to do

- Do not prepend "I verified..." on routine replies.
- Do not dump search snippets. One path or URL is enough.
- Do not turn this into a research phase or a second ship report.
- Do not override `destructive-actions` or `no-mistakes`.

## Examples

| Situation | Action |
|-----------|--------|
| "What does this function I have open return?" | Answer from the file. No block. |
| Public API shape, docs contradict the plan | Correction block, `using: blocked`. |
| Rename a local test helper, docs silent | Labeled assumption, continue. |
| Tests fail after a change | Ship report correction, `source: build`. |

## Related

- Narrow retrieval: skill `context-engineering`
- Ship report: skill `no-mistakes`
- Deletes: skill `destructive-actions`
