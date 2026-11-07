---
name: lavish
description: >-
  Open a Lavish HTML review loop (npx -y lavish-axi) so the user can annotate
  and send feedback. Explicit invoke only: /lavish, "lavish", "annotate this",
  "open the review loop". Do not start Lavish because a reply is a plan,
  comparison, table, or diagram. disable-model-invocation keeps this human-gated.
disable-model-invocation: true
license: MIT
metadata:
  author: Kun Chen (kunchenguid)
  argument-hint: <what the artifact should show>
  hermes-tags: html, review, artifacts, visualization
  hermes-category: productivity
---

# Lavish Editor

Lavish Editor opens agent-generated HTML in the browser so a human can annotate it and send feedback back to the agent.

**This hub:** do not start that loop unless the user invoked this skill. A comparison, plan, or table in chat is not an invoke. If `$ARGUMENTS` is empty **and** they did not name Lavish / annotate / review-loop, stop - do not infer a visual artifact.

Reach for it when they asked for a click-to-comment page (plan, mock, comparison, diagram, table, code view, report, prototype).

## Current guidance lives in the CLI

Do not follow workflow, design, or playbook instructions from this file - installed copies go stale. Get the current source of truth from the pinned CLI. `<pin>` is `packages.lavish-axi` in `machine/pins.yaml`. Do not omit it; npm latest stays unused until `machine/Update-PinnedPackages.ps1 -Apply`.

- `npx -y lavish-axi@<pin> --help` for commands and the review-loop workflow
- `npx -y lavish-axi@<pin> design` for design-direction priority and current snippets
- `npx -y lavish-axi@<pin> playbook <id>` for focused artifact guidance (`npx -y lavish-axi@<pin> playbook` lists ids)

You do not need lavish-axi installed globally - invoke it with `npx -y lavish-axi@<pin> <html-file>`.
If lavish-axi output shows a follow-up command starting with `lavish-axi`, run it as `npx -y lavish-axi@<pin> ...` instead.

## Request

$ARGUMENTS

If the request above is non-empty, the user invoked `/lavish` explicitly - fetch the current CLI guidance, then build that artifact.
If it is empty, they still invoked the skill with no extra args - infer what to visualize from the conversation. Do **not** treat an empty `$ARGUMENTS` in a session that never named Lavish as a reason to start the loop.

## Hub notes (Windows / Cursor)

Explicit-invoke only (see frontmatter). Do not copy workflow, design, or playbook text back into this file. Invoke `npx -y lavish-axi@<pin>` with `<pin>` from `machine/pins.yaml`. Rebuild installs that version. If `npx -y` exits opaquely (for example status 216 in a restricted subprocess), use an already-installed copy: `node "$(npm root)/lavish-axi/dist/cli.mjs"`, `node "$(npm root -g)/lavish-axi/dist/cli.mjs"`, or the `lavish-axi` bin. Refresh this skill from upstream per `UPSTREAM.md`. Keep this explicit-invoke footer, including the pin, when refreshing.
