# /rules-check-drift

Check whether this repo’s steering files (`AGENTS.md` / `CLAUDE.md`) still match the codebase.

1. Follow skill **`rules-check-drift`**.
2. Diff range: `$ARGUMENTS` if given, else uncommitted + staged, else `main...HEAD`.
3. Report only: now-false rules, drifted path map, one-line new invariants. Do **not** edit unless asked.
