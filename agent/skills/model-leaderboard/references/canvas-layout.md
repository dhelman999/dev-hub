# Canvas layout (locked)

Write `model-leaderboard.canvas.tsx` with imports from `cursor/canvas` only.
Read `~/.cursor/skills-cursor/canvas/SKILL.md` and `sdk/index.d.ts` before writing.
Theme tokens via `useHostTheme()` — no hardcoded hex, no gradients, no emojis, no box-shadows.

## Structure

1. **Header** — `H1` “Model ranks this week” + `Pill` (Live). Caption: fetch date + “Close tab to hide · /models to refresh”.
2. **America-available board** — one `Table` per category that has live data. Columns: Rank, Model, Origin (US/EU/CN), Bench, Page date, URL (as `Link` or short text). At most 3 rows.
3. **Cursor this week** — separate `Card` or `Table`. Only proven Cursor-pickable names. Caption names the two proofs (Task enum + live Cursor list URL).
4. **Free / open** — compact strip (`Row` of `Pill`s or a short table). Not mixed into the main ranks.
5. **Sources** — footer `Text` listing URLs fetched. If a category was dropped, one `Callout` saying why (no live named bench), not an empty table.

## Omit

- Empty category tables
- Placeholder “TBD” ranks
- Any 4th–10th place
