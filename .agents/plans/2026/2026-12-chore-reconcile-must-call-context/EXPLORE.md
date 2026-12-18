# EXPLORE — AD-307 (ad-307-chore-reconcile-must-call-context)

## Scout: instruction-text-only change to the card-reconcile source — insertion points, generated mirror, validation (agent-explore, 2026-12-18)

Scope grounded per the launch ask: fresh-read-before-act + notify-on-failed-read
instruction text in `.rulesync/subagents/agent-card-reconcile.md` only.
No edits made; read-only throughout.

### 1. Source file structure and insertion points

File: `.rulesync/subagents/agent-card-reconcile.md` — 212 lines total.
Layout:

- **Lines 1–160 — frontmatter** (`targets`, `name`, `description`, `opencode:`
  block with `mode`, `color`, and the permission array). NOT in scope (no
  permission changes; ticket bound says body text only).
- **Line 161** — body preamble (AGENTS.md auto-load sentence).
- **`## Skills` (lines 163–171)** — MUST-load list `/wekan-mcp`, `/boards`,
  `/opencode`.
- **`## The reconciler (scheduled loop)` (lines 173–191)** — the posture
  bullet list; this is where the per-tick inputs / walk posture / failure
  posture live. Key lines:
  - L177: `You run exactly one Reconcile iteration per wake or tick, pipeline_status first — nothing else.` — already mandates the first read, but says nothing about the OTHER fresh reads or about failing.
  - L178: `Your per-tick session-state read and the reconcile write legs ride pipeline_reconcile_state …`
  - L184 (end): `The board facts a tick needs come from the typed reads the Reconcile section names, never from an ad-hoc shell call.`
  - L191: `Your own context stays survivable per the same compaction-pointer contract …`
  - **Best insertion point for "must make fresh reads / notify on failed read": a new bullet in this section** (e.g. after L178, adjacent to the pipeline_status/reconcile_state bullets) — the file's own posture law is "this file names your posture, it never restates the section's mechanics" (L175), so the new text must be posture-only and cite the `/boards` Reconcile section as the mechanics authority.
- **`## Spawn roster and engine verbs` (lines 193–206)** — spawn surface + verb duties. L202 restates the two engine-verb rows (relevant context, not an insertion point).
- **`## Compaction & fresh-start` (lines 208–212)** — compaction/bootstrap posture; contains "fresh-start" wording already (see §4). Secondary insertion candidate if the planner prefers the read-currency duty to sit with the bootstrap paragraph (L210 already says "re-ground IN THIS session … re-consume the loop body, the marker lookup and the board reads").

Notify-channel fact for the planner: the frontmatter carries `question '*' allow`
(L56–58), and the `question-notify` plugin pushes to the phone when an
`agent-*` session asks a question — so a "notify the user on any failed read"
instruction rides an existing, already-granted surface; no new permission row
is needed for the notify leg (consistent with the no-permission-changes bound).

### 2. Generated surface mirror behavior

`.opencode/agents/agent-card-reconcile.md` — 175 lines. The rulesync output
TRANSFORMS the frontmatter (flat `description:` folded scalar, flat permission
array, `opencode:` keys promoted to top level; YAML comments dropped — the
source's inline comments are not carried over) but the **BODY IS VERBATIM**:
generated lines 124–175 are byte-identical to source lines 161–212 (same
headings, same bullets, verified by reading both). Consequence: a body-text
edit to the source needs `rulesync generate` and both files change; a
frontmatter edit would additionally churn the generated permission block —
another reason the body-only bound keeps the diff to exactly one added
paragraph.

### 3. Validation commands

- `rulesync` CLI invocable: `rulesync --version` → `37.0.0`
  (`/home/coder/.nvm/versions/node/v26.5.0/bin/rulesync`; no PATH export needed
  for rulesync itself, unlike helm at `~/.local/bin`).
- `rulesync generate --check` currently passes: `✓ All files are up to date.`
  (exit 0, run 2026-12-18 on this worktree at f1be4340f). After the edit the
  planner runs `rulesync generate` (writes the generated surfaces) — then the
  **idempotence check**: run `rulesync generate` a second time, it must be a
  no-op (agents-sync skill, "Editing the pipeline" step 4).
- Expected diff after the change: exactly TWO tracked files —
  `.rulesync/subagents/agent-card-reconcile.md` (source) and
  `.opencode/agents/agent-card-reconcile.md` (generated mirror). Worktree is
  currently clean (`git status --porcelain` empty); `.agents/loops/card-reconcile.md`
  must NOT appear in the diff (byte-frozen per the scope bound).

### 4. Existing stale/fresh/notify language in the source

Grep of the source file (`stale|fresh|notif`, case-insensitive) — four hits,
none covering the ask:

- L180: `patch the record you just read, never a stale copy` — about the
  metadata PATCH read-merge-write, not about pre-tick context reads.
- L185/L210: `fresh-start` / `fresh human ruling` — compaction section and
  shell-widening law; unrelated to read currency.
- L208: `## Compaction & fresh-start` heading — same.
- No `notify`/`notif` hits in the body at all; the only notify-adjacent text
  is L185's `question-notify push predicate's ignored list` (describing the
  plugin's interrupt event exclusion, not a duty).

**Conclusion: nothing in the source already covers "make fresh context reads
before acting" or "notify on failed read" — the ticket's ask is fully additive.**
(`pipeline_status first` at L177 is the closest existing language; the new
text should extend, not duplicate, it.)

### 5. Frontmatter permission rows shape (recorded, NOT changed)

The frontmatter is a YAML `opencode.permissions` array, last-match-wins,
ordered: `'*'/'*' deny` baseline → `read '*' allow` (with `*.env*` denies) →
skill allow + eight `pipeline-role-*` denies → `question '*' allow` →
`execute '*' allow` → `dev-boards*` allow → `readonly-forgejo*` allow →
`pipeline_reconcile_state` allow → `pipeline_status` allow → `shell '*'` deny
with twelve literal allow rows behind it → `edit '*'` deny with two allow rows
(`charts/wekan/rules/**`, `.agents/plans/**/HANDOFF*.md`) → `subagent '*'`
deny. The engine-verb rows (L87–92) already exist for the exact two verbs the
ticket's fresh-read instruction names (`pipeline_reconcile_state`,
`pipeline_status`), and `read '*' allow` covers the scoped live board/context
reads — so an instruction-text-only change needs **zero permission edits**;
the planner confirms the diff touches body lines only.

### Result block inputs

- files_changed: `.agents/plans/2026/2026-12-chore-reconcile-must-call-context/EXPLORE.md` (this file; folder created)
- commands_run: read/glob/grep on the two agent files; `rulesync --version`; `rulesync generate --check` (pass); `git status --porcelain` (clean)
- open_questions: none blocking. One flag for the planner: the source's own law (L175, L212) is "posture only, mechanics single-authored in the /boards skill's Reconcile section" — if the fresh-read/notify wording needs mechanics detail, coord may need to decide whether the mechanics leg belongs in the `/boards` skill source instead (out of this ticket's stated bound; flagging, not deciding).

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-chore-reconcile-must-call-context/EXPLORE.md]
commands_run: [rulesync --version => pass, rulesync generate --check => pass, git status --porcelain => clean]
deviations: none
friction: none
open_questions: none — planner flag: source law is posture-only with mechanics single-authored in the /boards Reconcile section; if the new instruction needs mechanics, coord decides whether that leg exceeds the ticket's stated bound
next_suggested: agent-plan can draft the body-text insertion (new bullet in `## The reconciler (scheduled loop)` after L178 + optional Compaction-section rider) with a body-only diff gate on the two generated-file pair