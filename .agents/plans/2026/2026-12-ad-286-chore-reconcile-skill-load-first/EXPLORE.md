# EXPLORE.md — AD-286: post-compaction skill-load-first step in reconcile agent instructions

Scout grounding for the chore: add an explicit post-compaction FIRST step (load
MUST-load skills) to the reconcile agent's re-grounding order. Instruction text
only; `.agents/loops/card-reconcile.md` stays byte-frozen; no permission or
question-notify changes. All paths relative to the worktree root.

## 1. Source of truth: `.rulesync/subagents/agent-card-reconcile.md` (185 lines)

### MUST-load skill set (already listed)

`## Skills` section, lines 136–144. Line 138: "You MUST load (via the
`/skill-name` slash command or the `skill` tool):" followed by lines 140–142:

```
/wekan-mcp
/boards
/opencode
```

Line 144: "`wekan-api` is not in the MUST-load list: load it on demand, only
when a wekan-mcp tool's raw-REST semantics or server internals are unclear."
Line 134 (body intro): "Your working-surface contract lives in the skills below
— load them before doing anything else."

### Every compaction / re-grounding passage (quoted)

- **Line 163** (last bullet of `## The reconciler (scheduled loop)`):
  "Your own context stays survivable per the same compaction-pointer contract
  every pipeline session gets (the next tick bootstraps from the loop body and
  the board, like any resumed run)."
- **Lines 181–183**, `## Compaction & fresh-start` — the section the ticket
  targets. Line 183, verbatim (one paragraph):
  "The repo-wide `card-runner` hook re-writes your summary into a compact
  pointer and lands a keyed instructions note at the next step — that note is
  the law of the summary, obey it. You bootstrap from the loop body, not from
  memory: the boards skill's Reconcile section, the board reads, and your
  MUST-load skills re-tell you everything the launch carried — never re-ask
  what the loop already answers. When your context thins or a compaction
  fails, you re-ground IN THIS session at the next step: **make the tracked
  state current, then re-consume the loop body, the marker lookup and the
  board reads at the boundary** — no successor spawn, no handoff release, no
  end. If your context dies, report it in-band; the next tick's lookup finds
  the marked session or a fresh start takes over — files and the board are the
  bus. The mechanics live in the boards skill's Context handoff (compaction)
  and Reconcile sections — load them, never re-derive from this paragraph."
  (Bold = the ordered sequence the ticket amends; skill-load is mentioned only
  in the PRECEDING sentence as something that "re-tells" you, never as a step
  of the ordered re-grounding sequence — that is the gap.)
- **Line 185**: pointer paragraph — "The `pipelineDispatcher` marker, the
  proxy behavior and every Reconcile mechanic are single-authored in the
  boards skill's Reconcile section — load it, never re-derive from this
  paragraph."

### Where the new step fits

Inside the line-183 paragraph of `## Compaction & fresh-start` (lines
181–183), rewriting the ordered clause so the sequence becomes (1) load the
MUST-load skills, (2) make the tracked state current per the hook note,
(3) re-consume the loop body / marker lookup / board reads at the step
boundary, (4) continue the tick — no successor spawn, no handoff release, no
end. Adjacent anchor text for the edit: the sentence beginning "When your
context thins or a compaction fails" and the em-dash tail "— no successor
spawn, no handoff release, no end." No new section needed; the line-163
bullet stays as-is (it cites the contract, not the order). No permission
change is needed — the file already carries `skill` allow (source lines 26–28:
`action: skill / resource: '*' / effect: allow`).

## 2. Generated surface

- `.opencode/agents/agent-card-reconcile.md` — confirmed path. Body is
  byte-identical to the source body (verified: awk-stripped frontmatter,
  `diff` clean). In the generated file: `## Skills` MUST-load list at lines
  101–105, `## Compaction & fresh-start` header at line 144, the compaction
  paragraph at line 146. It is rulesync output — regenerate, never hand-edit.
- Other generated surfaces referencing the reconcile agent's compaction
  behavior: `.opencode/skills/boards/SKILL.md` (generated from
  `.rulesync/skills/boards/SKILL.md`) — line 247 (Reconcile section: "the
  reconciler re-grounds in place — the marker lookup in its loop text and the
  board reads are re-consumed at the step boundary; files and the board are
  the bus") and line 390 ("The scheduled session's re-grounding — the hook
  covers `agent-card-reconcile` … it re-grounds IN PLACE — the loop body, the
  marker lookup and the board reads are re-consumed at the step boundary").
  Both also omit a skill-load step, but the ticket scope is reconcile-agent
  instruction text only — reported, not proposed. A repo-wide grep for
  `agent-card-reconcile` under `.opencode/` found no other generated surface
  touching compaction behavior (hits were: coord-agent roster lines, the
  agents-sync permissions reference — permissions only — and the hand-managed
  plugin files, which are not generated).

## 3. card-runner compaction pointer contract (cite only — plugin out of scope)

`.opencode/plugin/card-runner/compaction.ts` (hand-managed, never
rulesync-generated):

- `HANDOFF_ENTRY_KEY = "pipeline-handoff"` (line 29) — the keyed-instructions
  entry the note lands under.
- `HANDOFF_FULL_AGENTS` roster (lines 38–44) — includes `agent-card-reconcile`
  (line 43); membership selects the FULL leg.
- `HANDOFF_FULL_NOTE` (lines 64–68) — the note text itself; it already says
  "re-read the plan folder in the read order, **re-load the MUST-load
  skills**, and continue at the step boundary" (line 66) and closes with "The
  reconciler re-grounds in place too: no fresh-spawn, no end." (line 68). So
  the hook note carries the skill-load leg; the agent file's own ordered
  sequence is what omits it — the fix closes the agent-side gap, the plugin
  needs no edit.
- `HANDOFF_GENERIC_NOTE` (lines 69–71) — the non-pipeline leg, for
  completeness.

## 4. Repo hard rule (skills load first)

`.rulesync/rules/overview.md` line 626 (source of AGENTS.md):

> "- **Always load referenced skills** The first thing Agents should do is
> load any referenced or relevant skills, then the plan file (if one),
> immediately followed by the skills referenced there."

## 5. Sync verification (agents-sync skill)

Source: `.rulesync/skills/agents-sync/SKILL.md` (generated copy at
`.opencode/skills/agents-sync/SKILL.md`), "Editing the pipeline" steps, lines
54–57: (1) edit the `.rulesync/` sources; (2) `rulesync generate` (targets /
features from `rulesync.jsonc`), commit generated surfaces alongside sources;
(3) `git status` diff — only the generated files the change implies; (4) "Re-run
the generator twice; the second run must be a no-op (idempotence check)."
Line 30: "verify with `git diff` that only the intended files changed." Line
69: "diff after `rulesync generate` — a rewrite you didn't expect means a
source you didn't know about." `rulesync generate --check` also exists (AGENTS.md
"Where things live"; `references/permissions.md` line 373 notes a
comment-bearing source passes it) — usable as the verification gate, but the
skill's own checklist is generate + git-diff + double-run idempotence.

## 6. Sibling agents — same gap elsewhere? (report only; scope is reconcile-only)

All in `.rulesync/subagents/`, each with a `## Compaction & fresh-start`
section:

- `agent-board-coord-pr.md` lines 564–570 and `agent-board-coord-local.md`
  lines 532–538: ordered clause "make the card's plan-folder state current
  first, then run the resume convention for a fresh start — your card and its
  registration stay put: no successor spawn, no handoff release, no end." No
  explicit skill-load step in the agent text either — but the boards skill's
  coord protocol covers it: `.rulesync/skills/boards/SKILL.md` line 387: "the
  in-session bootstrap … read the plan folder in the read order, then load the
  MUST-load skills, then continue on the checked stages." So for the coord
  family the skill-load leg exists in the cited authority; for the scheduled
  reconciler, boards SKILL.md line 390's re-grounding sentence names only
  "the loop body, the marker lookup and the board reads" — no skill-load leg
  anywhere in its chain. The reconciler is the only agent whose post-compaction
  order has no skill-load step in either its own text or its cited authority.
- `agent-coord-local.md` lines 482–488 / `agent-coord-pr.md` lines 514–520:
  same pattern as the board-coord pair (covered via boards line 387).
- Non-board pipeline agents (`agent-plan/research/test/explore/review`,
  `code`, `code-pr`, `dev-*`, `ask`, `debug`, `planner`, `review`): generic
  "files are the bus / report in-band" shape, no ordered re-grounding
  sequence — no comparable gap.

## Gotchas

- `.agents/loops/card-reconcile.md` (46 lines) contains NO compaction text
  (grep: only line 46 mentions skill loading, at tick start: "then load the
  boards skill and run exactly one Reconcile iteration") — the byte-freeze
  does not conflict with the edit, which lives entirely in the agent source.
- Working tree was clean at scout time (`git status --porcelain` empty; HEAD
  `cd655bc35`).
- The `.agents/agents` symlink → `.opencode/agents/`: the generated agent file
  is the live surface; source edit + regenerate is the only sanctioned route.