# PLAN: Grant agent-card-reconcile the readonly-forgejo READ tier
feature: 2026/2026-12-ad-272-chore-reconcile-forgejo-read
card: `CARD.yaml` — coordinator-written at kickoff (board run, AD-272).

## Goal
`agent-card-reconcile` cannot verify PR/merge state — `readonly-forgejo` is absent
from its catalog (webfetch denied, no git/api grant row) — so grant it the
`readonly-forgejo` READ tier as one sanctioned allow row. Out of scope: the write
tier (`global-forgejo*`), any shell widening, any new pipeline verb, the loop
file `.agents/loops/card-reconcile.md` (byte-frozen), and every other agent.

## Commands
- regen: `rulesync generate` (writes `.opencode/agents/agent-card-reconcile.md`,
  `.opencode/skills/agents-sync/references/permissions.md`, `AGENTS.md`)
- gate: `rulesync generate --check` (exit 0, "All files are up to date")
- test: `bash tests/cf178-reconcile/surface.sh` (K7 re-pin 27→28 + order)
- test: `bash tests/card-reconcile/surface.sh` (r1 shape census — green-expected)
- test: `bash tests/agent-perms/surface.sh` (A22 — green-expected)
- test: `bash tests/cf197-permissions-audit/surface.sh` — read NAMED legs
  t10/t34/t18 green, never the suite exit: t19 is RED at base on main
  (AD-194 `max_bytes` 175000 < MIN_CAP 200000, pre-existing, not C01's)
- test: `bash tests/dispatcher/surface.sh` (W8 session-API shape — green-expected)
- test: `bash tests/agent-narratives/surface.sh` (N12/N13 body posture — green-expected)
- test: `bash tests/services/forgejo-mcp.sh` (t11 BOARDS_ONLY arm re-pinned by
  C01 per the coord ruling 2026-12-15 — green-expected post-re-pin)
- smoke: `grep -n "readonly-forgejo" .rulesync/subagents/agent-card-reconcile.md .opencode/agents/agent-card-reconcile.md .rulesync/skills/agents-sync/references/permissions.md .opencode/skills/agents-sync/references/permissions.md` (triad must name the row in every home)
- LIVE (post-merge, not offline): a fresh agent-card-reconcile session catalogs
  `readonly-forgejo`. Offline proxy: mirror-correct + `rulesync generate --check` clean.
- Permission caveat: `.rulesync/**` outside `rules/`+`skills/` is an `ask` row for
  dev — the subagents edit and `rulesync generate` may need an interactive
  approval; record honestly which validations ran unattended vs. with user approval.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | readonly-forgejo* row + K7 re-pin + docs triad, one commit | M | 1 | [] | — |

One chunk only: the same-commit law (source + generated mirror + cf178-reconcile
K7 pin land together — pinned by tests/agent-perms A22 and tests/dispatcher W8)
forbids splitting; any split leaves the tree red between commits.

## Wave order
1. C01

## Risks / assumptions
- Slot choice is a best guess (Open questions Q1): row goes immediately after the
  `dev-boards*` row; K7's `BASE` tuple must insert
  `("readonly-forgejo*","*","allow")` at the matching position, `BASE_N` 27→28,
  and K7's `ok`/`fail` wording updated in the same edit (tests/cf178-reconcile/
  surface.sh ~lines 357–407). Wrong slot ⇒ only K7 order changes; cosmetic.
- The frontmatter comment "dev-boards* is the single MCP grant" (source line 35)
  goes stale — reword in the same edit (comment rules: why, no history narration).
- permissions.md line 60's "WITHOUT … either forge row" and "take **neither forge
  row**" clauses go false for the reconciler — reword, name the read row, keep
  the write tier's absence explicit; line 30 matrix cell + a new dated incidents
  entry (cf-254 precedent) carry the same truth. overview.md lines 567/582 name
  the reconciler; AGENTS.md regenerates from it — never hand-edit AGENTS.md.
- No admin-*/write-tier creep: `global-forgejo*` stays absent from the file.
- K7's appended-row control arm (a `shell curl *` copy must trip the equality
  check) survives the re-pin untouched.
- `.agents/loops/card-reconcile.md` body hash (cf178-reconcile K1) is the loop
  file's, not the agent's — this change does not touch it.
- t11 BOARDS_ONLY arm (tests/services/forgejo-mcp.sh) fails unconditionally
  once the reconciler source contains "forgejo" — coord ruled it into C01's
  same-commit scope (2026-12-15 DECISIONS); the line-1362 global-forgejo
  census keeps guarding the write tier.

## Open questions
One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

All four answered in the user's batched round (2026-12-15) on their recommended
options; plan approved as presented ("Approve with best guesses").

- **Q1 (EXPLORE §8) — ANSWERED (user, 2026-12-15 batched round).** Row slot: where
  in the permissions array? — answer taken: immediately after the `dev-boards*`
  row (MCP grants together; engine verbs and shell tail untouched) — K7 re-pins
  `BASE` at the matching position.
- **Q2 (EXPLORE §8) — ANSWERED (user, 2026-12-15 batched round).** permissions.md
  dated entry: inline cell edit only, or cell + new dated incidents entry? —
  answer taken: BOTH (cf-254 precedent).
- **Q3 — ANSWERED (user, 2026-12-15 batched round).** Dated-entry ID spelling —
  answer taken: label the entry "AD-272".
- **Q4 — ANSWERED (user, 2026-12-15 batched round).** Body-prose mention of the
  new read row — answer taken: frontmatter comment reword only; body untouched.