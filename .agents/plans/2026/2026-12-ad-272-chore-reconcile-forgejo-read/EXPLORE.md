# EXPLORE.md — ad-272-chore-reconcile-forgejo-read (AD-272)

Scout grounding for granting `agent-card-reconcile` the `readonly-forgejo` READ tier.
Worktree: `.agents/worktrees/ad-272-chore-reconcile-forgejo-read` (off main dac3856d3).
All facts below read from disk in this worktree; line numbers are at scout time.

## 1. Source of truth: `.rulesync/subagents/agent-card-reconcile.md`

- Permissions live in the rulesync subagent frontmatter under
  `opencode.permissions` (lines 9–126), a hand-managed YAML array of
  `{action, resource, effect}` rows. Baseline: row 0 is `action: '*', resource: '*',
  effect: deny`; ordering law is **last-match-wins** (the D12 comment at lines 13–16).
- **Confirmed absent**: no `readonly-forgejo` row anywhere in the file (grep over
  `.rulesync/subagents/*.md` shows the row only in agent-coord-local/pr,
  agent-board-coord-local/pr). The file's ONLY MCP grant is `dev-boards*` allow
  (lines 41–43), whose comment (line 35) explicitly says "dev-boards* is the
  single MCP grant" — that comment becomes stale with this change and must be
  edited alongside the row.
- Current row census: 27 rows (deny-all, read-allow + 2 env denies, skill,
  question, execute, dev-boards*, pipeline_reconcile_state, pipeline_status,
  shell-deny + 12 shell allows, edit-deny + 2 edit allows, subagent-deny).
- Placement constraints from the live test pins (see §4): the new
  `readonly-forgejo*` row must NOT land between the `dev-boards*` row and the
  `pipeline_*` rows in a way that breaks "pipeline block sits after dev-boards*
  and before the shell '*' deny" (tests/card-reconcile/surface.sh r1, cf-194 C03
  arm). Cleanest slot: immediately after the `dev-boards*` row (keeps the MCP
  block together, engine verbs next, shell tail untouched). Any slot before the
  shell-deny also works for the shape pins, but cf178-reconcile K7 pins exact
  order (27-row equality), so whichever slot is chosen, K7 must re-pin to the
  new order in the same commit.
- Exact row shape to copy (from agent-coord-pr.md lines 84–86):

  ```yaml
      - action: readonly-forgejo*
        resource: '*'
        effect: allow
  ```

  (hyphen spelling verbatim — respelling matches nothing behind the deny-all,
  per permissions.md :61 law; `readonly*` prefix is the read tier, never
  `global-forgejo*` write tier.)

## 2. Sanctioned pattern: `.rulesync/subagents/agent-coord-pr.md`

- Row at lines 84–86 (quoted above), sitting in the fleet block after the six
  `global-*`/`readonly-global-*` rows and before the `global-forgejo*` write
  row (lines 95–97) and the `opencode` anchor (98–100). Ordering note there:
  "family grants ride together, the load-bearing git push tail stays last".
- The coord family's block is NOT the shape for the reconciler: the
  reconciler carries no `global-*` fleet rows and no `opencode`/`execute`-style
  coord rows — copy ONLY the three-line row (action/resource/effect), not the
  surrounding fleet block. The card-reconcile body's own doctrine (line 170:
  "the surface is deliberately small, and widening it takes a fresh human
  ruling") is satisfied by the card request itself; scope bounds per the card:
  read tier only, no write tier, no shell widening, no new verbs.
- Twin law: agent-card-reconcile is NOT part of any -local/-pr twin pair (it is
  a single scheduled walker; no `agent-card-reconcile-pr` exists in
  `.rulesync/subagents/`). The twin-rule constraint (pairs move shared rows in
  one commit) does not apply. Confirmed by globbing `.rulesync/subagents/`:
  the only reconcile agent file is `agent-card-reconcile.md`.

## 3. Generated twin: `.opencode/agents/agent-card-reconcile.md`

- rulesync emits the permissions array at 2-space indent, keys
  `action`/`resource`/`effect`, **comments stripped** (the source's YAML
  comments do not appear in the mirror), hyphen spellings verbatim. Mirror
  currently shows the same 27 rows in the same order (verified lines 11–60).
- Expected generated diff for this change: exactly one new three-line row
  `action: readonly-forgejo* / resource: '*' / effect: allow` inserted at the
  chosen slot. Source and mirror must land in the SAME commit (same-commit
  law, pinned by tests/agent-perms A22 and tests/dispatcher W8).

## 4. Test pins that bite (dev must move these in the same change)

Hard re-pin REQUIRED (will go red otherwise):
- `tests/cf178-reconcile/surface.sh` **K7** (~lines 360–410): parses the
  reconciler's permissions from BOTH `$REC_SRC` and the mirror and demands
  byte-equal order against a hardcoded 27-row `BASE` tuple plus `BASE_N = 27`.
  Adding the row ⇒ 28 rows, order includes the new row. Dev must: append/insert
  `("readonly-forgejo*","*","allow")` at the chosen position in `BASE`, bump
  `BASE_N` to 28, and update the K7 `ok` message wording (it names the ruled
  row set). This is the cf-254 precedent pattern ("appended-row control
  rejected" arm stays).

Green-expected (verify, do not edit unless they bite):
- `tests/card-reconcile/surface.sh` r1: shape checks — dev-boards* exactly
  once, no broad `dev*`, no `admin-*` allow, pipeline_* exact-set and
  relative order, edit-allow census. A readonly-forgejo* row trips none of
  these (it is not `dev*`-prefixed in the checked sense — the check is
  `action == "dev*"`, and `readonly-forgejo*` ≠ `dev*` prefix — and not
  edit/pipeline). Should stay green; run it.
- `tests/agent-perms/surface.sh` **A22** (~lines 3130–3375): same shape-census
  style; checks single dev-boards*, no broad dev*, no admin- allows, edit
  census. readonly-forgejo* trips none. Should stay green; run it.
- `tests/cf197-permissions-audit/surface.sh`: t10 (deny-all-primary set —
  unaffected, baseline rows unchanged), t34 (edit-allow census only —
  unaffected), t18 (permissions.md hyphen-law wording — unaffected). t35
  ratchet is on boards SKILL.md size, NOT permissions.md. Should stay green.
- `tests/dispatcher/surface.sh` W8: session-API grant contract shape —
  unaffected by an MCP row.

Permission-truth triad (agents-sync law — a permission surface is only done
when source, matrix, and suites move together; cf-197 drift lesson, cited in
t34's comments): the matrix file must move with the row — see §6.

## 5. Validation commands

- `rulesync generate --check` — binary at `~/.nvm/versions/node/v26.5.0/bin/rulesync`
  (on PATH in this worktree; **verified clean at scout time**, exit 0, "All
  files are up to date"). After the source edit: run `rulesync generate`
  (regenerates `.opencode/agents/agent-card-reconcile.md` + AGENTS.md from
  `.rulesync/rules/`), then `rulesync generate --check` must be clean again.
  Never hand-edit `.opencode/agents/` (hard rule).
- Suite runs (offline-deterministic, no MCP): `bash tests/cf178-reconcile/surface.sh`,
  `bash tests/card-reconcile/surface.sh`, `bash tests/agent-perms/surface.sh`,
  `bash tests/cf197-permissions-audit/surface.sh` (per-directory runs; suites
  cd to repo root themselves).
- Card's named second validation — "a fresh agent-card-reconcile session
  catalogs readonly-forgejo" — is a LIVE session check, not runnable offline;
  the human/coord verifies post-merge (or via a fresh session on the branch).
  Scout note: the catalog derives from the generated mirror, so mirror-correct
  + `rulesync generate --check` clean is the offline proxy.
- Grep-check pattern for permission-surface changes (repo convention):
  `grep -n "readonly-forgejo" .rulesync/subagents/agent-card-reconcile.md
  .opencode/agents/agent-card-reconcile.md .rulesync/skills/agents-sync/references/permissions.md
  .opencode/skills/agents-sync/references/permissions.md` — every file in the
  triad must name the row after the change.

## 6. Docs/rules text that enumerates the grants (report — edit per plan, not by scout)

- `.rulesync/skills/agents-sync/references/permissions.md` (source; mirror
  `.opencode/skills/agents-sync/references/permissions.md`):
  - Line 60: "the scheduled walker `agent-card-reconcile` carries the same
    deny-all + `read *` + narrow `dev-boards*` shape WITHOUT the global rows
    **or either forge row** (cf-140 C06 …)" — the "or either forge row" clause
    goes false; the cell must name the new read-tier row with a dated entry
    (incidents-section convention, cf-254 precedent: t34 greps for dated
    `cf-254`-style entries, so a dated ad-272/cf entry is the pattern).
  - End of line 60: "No other role carries a per-server write-tier forge row —
    `agent-card-reconcile` and `agent-board` take **neither forge row** (no PR
    duty)" — "neither forge row" goes false for the reconciler (read tier
    joins; write tier stays absent). Must be reworded.
  - Line 25/27/28 coord cells: unchanged (coords keep their rows).
- `.rulesync/rules/overview.md` (source of AGENTS.md; regenerate AGENTS.md via
  rulesync — never hand-edit):
  - Line 567: "The coord family (all four variants) additionally carry … the
    `readonly-forgejo*` prod-forge read row …" — the reach enumeration; the
    reconciler joining the read row needs a mention here (and in the "eight
    rows" prose only if it constrains the reconciler, which it does not — that
    count is coord-family-specific).
  - Line 582 (MCP table, `readonly-forgejo` row): "granted to the coord family
    (explicit row) and every wildcard-prefix role (`readonly*` allow)" — the
    reconciler is neither; the row text needs the reconciler named.
  - Line 531 (forge pair paragraph): no per-agent enumeration, no edit needed.
- `.rulesync/skills/boards/SKILL.md`: mentions of `readonly-forgejo` (lines 46,
  241) are about the deploy fixer and Deployment-checked runs — no reconciler
  grant enumeration there; no edit required for this change (the Reconcile
  section does not enumerate the reconciler's MCP rows).
- `AGENTS.md` (generated) — regenerates from overview.md; no direct edit.

## 7. Gotchas

- Last-match-wins: the new allow row must sit AFTER the `'*'` deny baseline
  (it will, anywhere in the block) and its position vs. the pipeline/shell
  rows is pinned by cf178-reconcile K7's exact-order equality — choose the
  slot first, then re-pin K7's BASE to that exact order.
- The frontmatter comment at source lines 35–40 ("dev-boards* is the single
  MCP grant") and the body's narrow-surface prose are comments/prose, not
  pins — but leaving "single MCP grant" true-sounding is slop; update the
  comment in the same edit (comment rules: explain why, no history narration).
- No admin-*/write-tier creep: card-reconcile keeps `global-forgejo*` absent.
- `rulesync generate` also regenerates AGENTS.md — if overview.md is edited in
  the same change, both land together; `rulesync generate --check` gates it.
- Do NOT touch `.agents/loops/card-reconcile.md` (byte-frozen body, hash-pinned
  by tests/cf178-loops and cf178-reconcile body_hash arm) — this change does
  not need it.

## 8. Questions for coord/human (no-questions rule — recorded, not asked)

- Best guess on slot: insert immediately after the `dev-boards*` row (MCP
  grants together, engine-verb block and shell tail untouched); impact if
  wrong: only K7's re-pin order changes — cosmetic, no functional difference.
- Whether the agents-sync permissions.md matrix cell for the reconciler needs
  a new dated incidents-section entry vs. an inline cell edit: cf-254's t34
  precedent did BOTH (cell + dated entry). Best guess: same shape. Impact if
  skipped: t34-style greps in future tickets could read the stale cell as
  drift; cf197 itself does not grep for this specific phrase today.

RESULT
status: DONE
chunk: explore
files_changed: [.agents/plans/2026/2026-12-ad-272-chore-reconcile-forgejo-read/EXPLORE.md]
commands_run: [grep readonly-forgejo .rulesync/subagents/*.md => pass, rulesync generate --check => pass (clean at base)]
deviations: none
friction: none
open_questions: slot choice (recommend right after dev-boards*) and permissions.md dated-entry shape — both recorded in EXPLORE.md §8 with best guesses; neither blocks planning
next_suggested: plan the change as one commit — source row + comment, rulesync generate (mirror + AGENTS.md), cf178-reconcile K7 re-pin (27→28 + order), permissions.md + overview.md matrix/docs edits, then the four suite runs + rulesync generate --check