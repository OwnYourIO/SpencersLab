## Scout 1 — Agent and skill layout census

Grounded 2026-12-23 in worktree `ad-478-refactor-agent-context-reorg`
(`git branch --show-current` = `ad-478-refactor-agent-context-reorg`, not `main`).
Counts below were measured on disk (`wc`, `git ls-files`, and small Python
parses of the YAML frontmatter / `## Skills` sections), not assumed. No file
other than this `EXPLORE.md` was written.

### 1. `.rulesync/subagents/` — 18 agent sources

Every source shares one frontmatter shape: `targets: ['*']`, `name:`,
`description:`, then `opencode: { mode, color, permissions: [...] }`.
The permissions block dominates every file (frontmatter closing `---` is at
line 131–632; 29–188 `action:` entries). Bodies are everything after that
closing `---`. "MUST-load" below = the exact `/name` lines under `## Skills`
(conditional/dynamic loads are noted in the prose, not counted here).

| Source | Lines / bytes | FM closes | Perm. actions | Body words | Body headings (after the 1-line pre-heading) | MUST-load skills |
|---|---|---|---|---|---|---|
| `admin.md` | 658 / 20489 | 631 | 188 | 386 | `## Skills`, `## Working contract`, `## Compaction & fresh-start` | `role-admin`, `helm-bjw-s-chart`, `gitops-workflows`, `helm-chart-creation` |
| `agent-board-coord.md` | 634 / 32776 | 569 | 153 | 2038 | `## Skills`, `## Callable subagents`, `## Boards`, `## Compaction & fresh-start` | `agents-sync`, `executing-plans`, `opencode`, `pipeline-conventions`, `pipeline-kickoff`, `pipeline-models`, `pipeline-model-map`, `pipeline-gates`, `pipeline-role-coord`, `pipeline-push-pr`, `boards` |
| `agent-board.md` | 174 / 13403 | 131 | 29 | 1328 | `## Skills`, `## Working the board`, `## Kickoff spawn… (AD-351 C03)`, `## The four intake gates…`, `## Delegation law`, `## External handoff mode` | `wekan-mcp`, `boards` (+ task pack from `boards`' "Intake assistant and skill packs") |
| `agent-card-reconcile.md` | 220 / 20819 | 164 | 38 | 2308 | `## Skills`, `## The reconciler (scheduled loop)`, `## Spawn roster and engine verbs`, `## Compaction & fresh-start` | `wekan-mcp`, `boards`, `pipeline-model-map`, `opencode` |
| `agent-dep-coord.md` | 588 / 28796 | 524 | 139 | 1553 | `## Skills`, `## Callable subagents`, `## Boards`, `## The dep-lane chain (AD-416 C03)`, `## Safe-to-merge cleanup (AD-416)`, `## Compaction & fresh-start` | `agents-sync`, `executing-plans`, `opencode`, `pipeline-conventions`, `pipeline-kickoff`, `pipeline-models`, `pipeline-gates`, `pipeline-role-coord`, `boards` (no `pipeline-model-map`, no `pipeline-push-pr`) |
| `agent-dep-mgr.md` | 485 / 20602 | 451 | 129 | 844 | `## Skills`, `## Compaction & fresh-start` | `pipeline-conventions`, `pipeline-role-dependency`, `dependency-management` (+ `container-creation`/`helm-chart-creation` when a PR touches `containers/`/`charts/`) |
| `agent-deploy.md` | 520 / 21304 | 482 | 135 | 669 | `## Skills`, `## Compaction & fresh-start` | `helm-bjw-s-chart`, `gitops-workflows`, `helm-chart-creation`, `executing-plans`, `pipeline-conventions`, `pipeline-role-deploy`, `pipeline-push-pr` |
| `agent-dev.md` | 440 / 14891 | 408 | 118 | 366 | `## Skills`, `## Compaction & fresh-start` | `helm-bjw-s-chart`, `gitops-workflows`, `helm-chart-creation`, `executing-plans`, `pipeline-conventions`, `pipeline-role-dev` (+ `plugin-lanes-ts`, and `typescript-strict` on type repair, for plugin-lane chunks) |
| `agent-explore.md` | 332 / 11783 | 297 | 95 | 720 | `## Skills`, `## Role: read-only scout`, `## Compaction & fresh-start` | `pipeline-conventions` only (plus plan-named skills) |
| `agent-fuser.md` | 344 / 9350 | 334 | 105 | 144 | `## Skills` only | `pipeline-conventions`, `pipeline-role-fuser`, `opencode` |
| `agent-plan.md` | 318 / 9269 | 294 | 94 | 337 | `## Skills`, `## Compaction & fresh-start` | `helm-bjw-s-chart`, `gitops-workflows`, `helm-chart-creation`, `writing-plans`, `pipeline-conventions`, `pipeline-role-plan` |
| `agent-research.md` | 332 / 10115 | 301 | 95 | 429 | `## Skills`, `## Deep-research tooling (AD-388)`, `## Compaction & fresh-start` | `storm`, `pipeline-conventions`, `pipeline-role-research` |
| `agent-review.md` | 326 / 9603 | 296 | 94 | 360 | pre-heading duty paragraph, `## Skills`, `## Compaction & fresh-start` | `helm-bjw-s-chart`, `gitops-workflows`, `helm-chart-creation`, `pipeline-conventions`, `pipeline-role-review` |
| `agent-test.md` | 389 / 11572 | 362 | 112 | 356 | `## Skills`, `## Compaction & fresh-start` | `pipeline-conventions`, `pipeline-role-test` |
| `agent-variant-coord.md` | 634 / 33028 | 569 | 153 | 2069 | same 4 headings as `agent-board-coord` | identical 11-skill list to `agent-board-coord` |
| `dev.md` | 657 / 20198 | 632 | 188 | 337 | `## Skills`, `## Working contract`, `## Compaction & fresh-start` | `role-dev`, `helm-bjw-s-chart`, `gitops-workflows`, `helm-chart-creation` |
| `planner.md` | 302 / 8695 | 283 | 88 | 256 | `## Skills`, `## Working contract`, `## Compaction & fresh-start` | `writing-plans`, `role-planner` |
| `review.md` | 296 / 8286 | 278 | 87 | 231 | `## Skills`, `## Working contract`, `## Compaction & fresh-start` | `role-review` |

**Is the body just frontmatter + permissions + ~1 paragraph + skill list?**
No — only a minority are. Thin baseline = pre-heading 1-liner + `## Skills`
(+ `## Compaction & fresh-start`):

- **Closest to thin:** `agent-fuser` (11 body lines, `## Skills` only, no
  Compaction section). Thin + Compaction only: `agent-dev`, `agent-plan`,
  `agent-test`, `agent-review` (plus one duty paragraph before `## Skills`).
- **Thin + one extra ~1-paragraph section:** `admin`, `dev`, `planner`,
  `review` — each adds a single-paragraph `## Working contract` (39–188 words).
- **FLAGGED — not thin, extra contract sections in the body:**
  - `agent-board-coord` / `agent-variant-coord`: `## Callable subagents`
    (~395 words) + `## Boards` (~1224 words, 17 lines). The two files are
    near-duplicates (same 634 lines, same FM close, same 153 permission
    actions; body differs only in name/description, one `agent-deploy` roster
    line, and the Compaction wording — verified by `diff`).
  - `agent-dep-coord`: `## Callable subagents` (~388 words) + `## Boards`
    (149 words) + `## The dep-lane chain` (387 words) + `## Safe-to-merge
    cleanup` (207 words).
  - `agent-board`: five extra sections (Working the board 420 words, AD-351
    C03 spawn/mutation authority 258, four intake gates 220, Delegation law
    132, External handoff 81) — the fattest body per file size.
  - `agent-card-reconcile`: `## The reconciler (scheduled loop)` (1416 words,
    21 lines) + `## Spawn roster and engine verbs` (558 words) — largest body
    in words (2308).
  - `agent-explore`: `## Role: read-only scout` (489 words) — the whole scout
    contract duplicated in the agent body, not just in
    `pipeline-conventions`.
- **FLAGGED — thin headings, bloated `## Skills`:** `agent-dep-mgr`
  (`## Skills` = 690 words / 28 lines, carrying contract restatements on the
  AD-416 merge/approve duties, the AD-352 no-commit law, worktree law) and
  `agent-deploy` (`## Skills` = 497 words / 32 lines, testing-tier,
  dep-lane verification and catch-up paragraphs). Heading count hides this.
- **Borderline:** `agent-research` adds one 88-word `## Deep-research
  tooling (AD-388)` paragraph.

Skill homes for the 26 distinct MUST-load names: 19 live in
`.rulesync/skills/` (→ generated `.opencode/skills/`); 5 live only in
`.agents/skills/` (`executing-plans`, `gitops-workflows`, `helm-bjw-s-chart`,
`storm`, `writing-plans`); 2 live only in `skills/`
(`dependency-management`, `helm-chart-creation`, plus `wekan-mcp` via
`agent-board`); `opencode` is in **none** of the four repo skill trees
(machine-global, not verified here).

### 2. `.rulesync/skills/` — 25 skills, 41 tracked files

19 are hidden contract skills: frontmatter carries
`disable-model-invocation: true` + `metadata.opencode/autoinvoke: "false"`,
description ends "MUST-loaded by …; never auto-selected", and
`targets: ["*"]`. The other 6 are auto-selectable (no such flags):
`agents-sync`, `boards`, `comment-slop`, `plugin-lanes-ts`,
`typescript-strict`, and `aislop` (manual-only: it has the disable flags but
no `targets`, and its description is a user-invoked `$aislop` gate).

`pipeline-*` (15) — all single-file `SKILL.md`, all hidden:

| Skill | Lines / bytes | What it uniquely holds |
|---|---|---|
| `pipeline-conventions` | 83 / 11371 | Shared: plan-folder layout, read order, Question-channel table, Committers' laws (trailer/naming/model-read/AD-352 no-commit), RESULT schema. Every pipeline agent loads it. |
| `pipeline-gates` | 17 / 2471 | Coord only: advancement, stuck detection, retry caps, BLOCKED/NEEDS_INFO, deviation logging. |
| `pipeline-kickoff` | 44 / 14056 | Coord only: new-ticket questions, worktree/branch/session naming, hand-off to planning. |
| `pipeline-model-map` | 25 / 2399 | Board-side Model Map semantics ONLY (default vs `Model: <role>` override, Fast expansion); explicitly defers resolution/alias authority to `pipeline-models`. |
| `pipeline-models` | 358 / 85149 | The only place a model-id literal lives: route alias tables, tier addressing, discovery-first, launch/confirmation, board dropdown mapping, retired routes (AD-441). |
| `pipeline-push-pr` | 198 / 36605 | Single push/PR authority: who may push, CI triggers, Forgejo PR creation (measured routes), PR end state, verify-after-push, Deployment hook. |
| `pipeline-role-coord` | 115 / 51720 | Coord loop, Question triage, Research, Fusion plans, Git, Fleet usage, Hard rules — shared by all 3 coords. |
| `pipeline-role-dependency` | 100 / 19806 | `agent-dep-mgr` only: nightly walk, comment duty, PR-CI verification, ready-switch, AD-416 approve-and-merge, five-rung changelog ladder, routing. |
| `pipeline-role-deploy` | 59 / 16336 | `agent-deploy` only: watch-and-report, dep-lane post-merge verification, fixer loop, investigation collection, catch-up duty, hand-back. |
| `pipeline-role-dev` | 37 / 4480 | `agent-dev` only: chunk implementation process, quality gate, hard rules. |
| `pipeline-role-fuser` | 48 / 7297 | `agent-fuser` only: discover runs, fusion process, hard rules. |
| `pipeline-role-plan` | 93 / 11694 | `agent-plan` only: planning process, question handling, chunk-file template, planning rules. |
| `pipeline-role-research` | 34 / 3454 | `agent-research` only: storm + `global-searxng`, `RESEARCH.md` landing. |
| `pipeline-role-review` | 45 / 5334 | `agent-review` only: `review-chunk` vs `review-full`, process, hard rules. |
| `pipeline-role-test` | 43 / 7065 | `agent-test` only: one-session all-chunk test writing, quality gate, dep-mgr-lane posture. |

`role-*` (4) — standalone (non-pipeline) counterparts, all hidden:

| Skill | Lines / bytes | What it uniquely holds |
|---|---|---|
| `role-admin` | 35 / 1616 | `admin` only: admin-tier `ask` posture, confirm-before-any-`admin*`, slot law; defers to `role-dev`. |
| `role-dev` | 130 / 6814 | `dev`/`admin` only: one-session implementation, debug-as-a-mode, git-write census, quality gate, pre-completion checklist, RESULT-shaped report. |
| `role-planner` | 151 / 7267 | `planner` only: Iron Law, recon workflow, plan-file naming, plan output format, folded ask posture. |
| `role-review` | 135 / 5381 | `review` only: diff scoping, review focus/confidence, output format, review-record write surface, post-review workflow. |

Overlap rule: `pipeline-role-*` and `role-*` never share an agent — pipeline
agents load `pipeline-conventions` + their `pipeline-role-*`; standalone
agents load only their `role-*` (+ domain skills). The parallel pairs are
`pipeline-role-dev` (37 lines, chunk-scoped) vs `role-dev` (130 lines,
one-session), `pipeline-role-plan` (93) vs `role-planner` (151),
`pipeline-role-review` (45) vs `role-review` (135). `role-admin` has no
pipeline counterpart. The 6 non-role `pipeline-*` skills are cross-agent
authorities no `role-*` covers (no standalone equivalent for conventions,
gates, kickoff, models, model-map, push-pr).

Other `.rulesync/skills/` (6):

| Skill | Files / total lines / bytes | Notes |
|---|---|---|
| `agents-sync` | 5 files / 907 lines / 133377 B (SKILL.md 78) | Pipeline methodology; bulk is `references/permissions.md` (622 lines / 99290 B), plus pipeline-overview, plan-and-result, syncing-to-other-repos. |
| `boards` | 1 file / 816 lines / **204270 B** | Largest single skill in the repo; board facts, Stage map, pickup, Reconcile loop, card lifecycle, intake packs. |
| `comment-slop` | 3 files / 451 lines / 31813 B | Vendored (MIT, `VENDORED.md`); auto-selectable. |
| `aislop` | 10 files / 904 lines / 36955 B (SKILL.md 208) | Vendored/manual-only (`$aislop`); disable-model-invocation + autoinvoke false, no `targets`. |
| `plugin-lanes-ts` | 1 file / 91 lines / 4895 B | Plugin-lane TS contract; auto-selectable, no `targets`/disable flags. |
| `typescript-strict` | 2 files / 78 lines / 9459 B (SKILL.md 69) | Vendored (MIT); auto-selectable. |

No `.rulesync/skills/.curated/` directory exists on disk (the rulesync fetch
cache named in `AGENTS.md` is absent here).

### 3. Generated surfaces, `rulesync.jsonc`, `.gitattributes`

`rulesync.jsonc` (45 lines): `targets: ["opencode"]`,
`features: ["rules", "subagents", "commands", "skills"]`,
`outputRoots: ["."]`, `delete: true`. MCP/permissions/hooks features are
deliberately OFF (the header comment says the adapters would rewrite the
hand-maintained `.opencode/opencode.jsonc`); never run `rulesync gitignore`
here. Mapping: `.rulesync/rules/*.md` (2 files:
`00-comments-and-slop.md`, `overview.md`) → `AGENTS.md`;
`.rulesync/subagents/*.md` (18) → `.opencode/agents/*.md` (18);
`.rulesync/commands/*.md` (9) → `.opencode/commands/*.md` (9);
`.rulesync/skills/**` (41 files) → `.opencode/skills/**` (41 files,
byte-for-byte file inventory; each `SKILL.md` differs only in frontmatter
re-serialisation — `targets` dropped, description re-wrapped, quote style).
Generated agent files drop the `targets`/`opencode:` nesting into flat
`description/mode/name/color/permissions` frontmatter. Symlinks:
`.agents/agents -> ../.opencode/agents/`,
`.agents/commands -> ../.opencode/commands/`, `.kilo -> .agents`.
All generated files are git-tracked (59 under `.opencode/`).

`.gitattributes` current rules, verbatim:

```text
# Review-noise reduction, not a content transform. The paths marked below
# are machine- or agent-written (rulesync output, lockfiles, agent pipeline
# artifacts, validation suites), so a PR diff opens on the hunks a human
# authored. Forgejo collapses linguist-generated=true paths by default in
# diffs (language-detection docs, go-enry); GitHub linguist honors the same
# marker, and go-enry also keeps Generated and Vendored paths out of the
# language stats. Nothing is hidden: each collapsed file stays individually
# expandable in the diff UI when one does need review.
#
# linguist-* are custom attributes: git itself assigns them no behavior, so
# every checkout, CI clone and sync path stays byte-identical — zero
# checkout/CI effect. Proof: `git check-attr linguist-generated -- <path>`
# resolves true while `git status` after the marks renormalizes nothing.
#
# Deliberately absent here: filter= clean/smudge transforms and
# export-ignore. A clean filter stores the shrunk form in every consumer
# that lacks the driver (runner checkouts, the forge bare repo, mirror
# clones) as a silent no-op passthru — gitattributes(5) — which is a broken
# working tree for the suites, scripts and agents that read these paths.
# export-ignore would strip content from downloaded archives for no measured
# gain.

# rulesync output (generated; never hand-edited). Collapses the twin-commit
# diff noise when sources and generated files land in one change. The agent
# and command definitions (.opencode/agents/ and .opencode/commands/) stay
# unmarked for now: those two trees are read in expanded PR diffs.
/.opencode/skills/** linguist-generated=true

# Agent pipeline surface: plans, notes, loops, agent and command
# definitions; agent-written artifacts ride most PRs.
/.agents/** linguist-generated=true

# Validation suites: written alongside the change they cover, so their
# churn rides every PR diff.
/tests/** linguist-generated=true

# Machine-managed lockfiles.
/skills-lock.json linguist-generated=true
/package-lock.json linguist-generated=true

# Third-party skills synced from their GitHub sources (provenance and
# integrity hashes live in skills-lock.json), kept out of this repo's
# language identity. Hand-written skills/ and .opencode/plugin/ stay
# unmarked on purpose.
/.agents/skills/** linguist-vendored
```

Coverage, verified with `git check-attr`: `.opencode/skills/**` →
`linguist-generated=true`; `.opencode/agents/**` → unspecified (unmarked, as
the comment says); `.agents/**` → generated, so `.agents/skills/**` gets
**both** `linguist-generated=true` (via `.agents/**`) and
`linguist-vendored` (the later, more specific rule); `skills/**` and
`.opencode/plugin/**` → unspecified; `skills-lock.json` → generated.
Paths with no rule at all: `.rulesync/**` (the sources themselves are
unmarked), `skills/**`, `.opencode/agents|commands/**`.

### 4. `skills/` — 9 custom skills, 36 tracked files

| Skill | Files | Total lines / bytes | SKILL.md | Present? |
|---|---|---|---|---|
| `container-creation` | 2 | 631 / 33587 | 492 lines / 26018 B | yes |
| `dependency-management` | 1 | 251 / 20493 | 251 / 20493 | yes |
| `helm-chart-creation` | 6 | 2484 / 112014 | 510 / 28089 | yes (5 `references/`) |
| `llama-swap` | 1 | 197 / 10484 | 197 / 10484 | yes |
| `renovate-changelog` | 1 | 57 / 3418 | 57 / 3418 | yes — smallest skill in the repo |
| `seaweedfs-debug` | 8 | 1327 / 91103 | 108 / 7116 | yes (7 references + `scripts/health-probe.sh`) |
| `wekan-api` | 12 | 2762 / 132016 | 307 / 24146 | yes (5 references + 6 Python scripts) |
| `wekan-board-provision` | 2 | 444 / 26729 | 291 / 19013 | yes |
| `wekan-mcp` | 3 | 792 / 81191 | 551 / 36476 | yes (2 references) |

All seven named in the ask exist: `helm-chart-creation`,
`container-creation`, `renovate-changelog`, `dependency-management`,
`wekan-api`, `wekan-board-provision`, `wekan-mcp`. The only other skills in
`skills/` are `llama-swap` and `seaweedfs-debug`. None of the `skills/`
`SKILL.md` files carries `targets`/`disable-model-invocation` (plain
frontmatter: `name` + `description` only) — they are hand-written and
auto-selectable.

### 5. `.agents/skills/` — 71 third-party skills, tracked via `skills-lock.json`

71 directories, all with a `SKILL.md`, 866 git-tracked files, ~7.48 MB.
`skills-lock.json` (version 1, 17,853 B) has exactly 71 entries, one per
directory (set difference verified empty); each entry is
`{source, sourceType: "github", skillPath, computedHash}`. Sources:
`bmad-code-org/BMAD-METHOD` 33, `obra/superpowers` 14,
`julianobarbosa/claude-code-skills` 7, `ahmedasmar/devops-claude-skills` 5,
`zorak1103/ha-mcp` 5, and 1 each from `tonylofgren/aurora-smart-home`,
`obeone/claude-skills`, `homeassistant-ai/skills`,
`LukasNiessen/kubernetes-skill`, `dyoshikawa/rulesync`,
`kunjan-p/storm-skill`, `kettleofketchup/kettleofskills`. Largest by size:
`kubernetes-skill` (73 files / 2,146,224 B), `ha-integration-dev` (101
files / 595,968 B), `argocd-advanced` (51 files / 398,615 B). Do not
hand-edit these (per `AGENTS.md`).

Read/write posture in the subagent sources (last-match-wins; grep of
`.rulesync/subagents/*.md` for `resource: .agents/skills/**` etc.):

- **No agent may edit `.agents/skills/**`.** The five writer lanes
  (`admin`, `dev`, `agent-dev`, `agent-deploy`, `agent-dep-mgr`) each carry
  an explicit `edit .agents/skills/** deny` (after `edit * allow` /
  `edit .rulesync/** ask`); `agent-test` has `edit * deny` with no
  `.agents/skills` allow, so effective deny. All other agents start from
  `edit * deny` / `* * deny` and never re-allow it. Every agent with a
  specific read row reads it (`read .agents/skills/** allow`); the
  coord/board/reconcile family reads it via their single `read * allow`.
- The same deny pattern covers the generated `.opencode/skills/**`
  (edit deny, read allow) for the five writer lanes.
- **Writable skill sources** (edit allow, after `edit .rulesync/** ask`):
  `skills/**`, `.rulesync/skills/**`, `.rulesync/rules/**` — granted to
  `admin`, `dev`, `agent-dev`, `agent-deploy`, `agent-dep-mgr`, and
  `agent-test` (test: `skills/**` + `.rulesync/skills/**` + rules, no
  `.opencode/skills`/`agents` edit rows — its `edit * deny` baseline covers
  them). `skills-lock.json`, `rulesync.jsonc`, and
  `.opencode/opencode.jsonc` are `edit ask` in those six blocks.
- **`.rulesync/subagents/**` is the odd one out:** `agent-dev` and
  `agent-deploy` explicitly `allow` it (cf-140 C02 grant, commented in-file);
  `agent-dep-mgr` explicitly `deny`s it (commented: "deliberately ABSENT …
  replaced by an explicit DENY"); `admin`, `dev`, and `agent-test` have
  **no row at all**, so they fall through to the earlier
  `edit .rulesync/** ask` — not an allow. The read-only lanes
  (`agent-plan`/`research`/`review`/`explore`/`fuser`) and `planner`
  (`edit .rulesync/** deny`) cannot touch it.
- The read-only lanes (`agent-explore`, `agent-fuser`, `agent-plan`,
  `agent-research`, `agent-review`) each carry explicit read allows for
  `.opencode/skills/**`, `.agents/skills/**`, and `skills/**` on top of
  `read * allow`; their only edit allow is `.agents/plans/**`.

### 6. `.opencode/opencode.jsonc` — skills paths and permission rows

850 lines. `"skills"` (lines 830–834) lists exactly three paths:

```jsonc
"skills": [
    "/home/coder/CuratedForest.com/content/tech/home-assistant",
    "./.agents/skills",
    "skills/"
  ]
```

That is: one machine-local external path, the third-party `.agents/skills`,
and the custom `skills/`. **`.opencode/skills/` (the rulesync-generated
skills) and `.rulesync/skills/` do not appear in this array at all** — they
are reachable only by OpenCode's default `.opencode/skills` discovery /
the generated-agent frontmatter, not by this explicit list.

There are **no permission rows** in this file touching `.rulesync/**`,
`skills/**`, `.agents/skills/**`, `.opencode/skills/**`, `skills-lock.json`,
or `rulesync.jsonc` (grep over the whole file finds only the two
`skills` path entries and one comment mentioning `.rulesync/subagents/`).
The global `permissions` array (lines 559–817) is generic only: first
`* * ask`, then `read * allow` (with `*.env*` ask), `edit * ask`,
`glob`/`grep`/`list` allow, a shell allowlist ending in `shell * allow`,
`question`/`webfetch`/`websearch`/`skill * allow`, and MCP prefix allows.
Agent-specific skill-path posture therefore lives entirely in the
`.rulesync/subagents/*.md` frontmatter (section 5 above), appended after
this file's global array.

## Scout 2 — Host-specific facts, boards split, and global config

Grounded 2026-12-23 in worktree `ad-478-refactor-agent-context-reorg`
(`git branch --show-current` = `ad-478-refactor-agent-context-reorg`, not
`main`). Counts are occurrence counts (regex over file text, multiple hits
per line counted), not line counts. No file other than this `EXPLORE.md`
was written; the read of `~/.config/opencode/opencode.json` was read-only.

### 1. `spencerslab.com` / `scifi.farm` in `boards` + `pipeline-*`

Scope: the 16 files under `.rulesync/skills/boards/` (1 file) and
`.rulesync/skills/pipeline-*/` (15 single-file `SKILL.md`s). Every other
`pipeline-*` file is host-free — the mechanics are generic.

| File | `spencerslab.com` | `scifi.farm` | Classification of every hit |
|---|---|---|---|
| `boards/SKILL.md` | **4** (lines 13, 83) | 0 | **Board id/host, site-specific constant.** `wekan.spencerslab.com` ×2 = bot/API host; `boards.spencerslab.com` ×2 = human-facing host, owner-configured via plugin `board.baseUrl`. No `scifi` hit anywhere (`grep scifi` = 0). |
| `pipeline-models/SKILL.md` | **10** (lines 21, 90, 239 ×6, 337, 347) | 0 | **Inference-host constants, site-specific.** `ai-router.spencerslab.com` (LiteLLM front, `gpu-ai`), `llama.spencerslab.com` (sole public llama-swap host), `llama-moe.spencerslab.com` ×2 (retired/dead, dated records). The alias-resolution/discovery mechanics around them are generic. |
| `pipeline-push-pr/SKILL.md` | **11** (lines 28, 30 ×2, 49, 51, 58, 72, 98, 105, 107, 131) | 0 | **Forge host + repo path, site-specific.** All 11 are `git.spencerslab.com` + `CuratedForest/SpencersLab` (origin URL, PR/compare URLs, pinned `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*` prefix, `git credential fill` host line). Route-1/Route-2 mechanics, verify-after-push, and PR end state are generic. |
| `pipeline-role-dependency/SKILL.md` | **1** (line 36) | 0 | **Forge host, site-specific.** One `PATCH https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/pulls/<index>` example. The walk/comment/approve duties are generic. |
| `pipeline-conventions`, `pipeline-gates`, `pipeline-kickoff`, `pipeline-model-map`, `pipeline-role-coord`, `pipeline-role-deploy`, `pipeline-role-dev`, `pipeline-role-fuser`, `pipeline-role-plan`, `pipeline-role-research`, `pipeline-role-review`, `pipeline-role-test` | **0** | **0** | Pure mechanics — no host, no list/swimlane id, no session-origin literal. |

Totals: **`spencerslab.com` = 26, `scifi.farm` = 0** (also 0 for `scifi`,
`mcp.dev`, `dev.scifi`). The `scifi.farm` dev-cluster surface lives in
`.opencode/opencode.jsonc` and `AGENTS.md`, not in any `boards`/`pipeline-*`
skill. No hit in the scope is a board/list/swimlane **id** (ids are never
literals here — see §3), and none is a session-origin: `boards`' Config
constants derives `SESSION_URL_BASE` at runtime from `$VSCODE_PROXY_URI`
via `scripts/session-origin.sh`, never a remembered host. Site-specific
constants to externalise in a split: the two WeKan hosts, `AI-Dev` /
`In Process`, `BOARD_KEY = AD`, the 16 custom fields / 5 checklists, the
forge host + repo path, and the three inference hosts. Everything else in
these 16 files is portable mechanics.

### 2. `boards` skill structure and what a generic + subskill split must preserve

`.rulesync/skills/boards/` is **one file**: `SKILL.md`, 816 lines /
204,270 B (the largest single skill in the repo; Scout 1 §2). Frontmatter
`name: boards`, `targets: ["*"]`, a ~4 KB description that itself
enumerates pickup, kickoff, Stage map, Reconcile, control card and
batched questions. Section ownership, by heading (line ranges):

| Section | Lines | Owns |
|---|---|---|
| Board facts | 11–28 | Instance/hosts, list enumeration (context, never a freeze — resolve ids live), `Research`/`Pipeline:`/`Repo:` label doctrine, the 16-field roster, the 5 standard checklists + Creation law, `dev-boards` access/auth. |
| Stage map | 30–69 | Single authority: 12 Lifecycle stages → what runs, checked-stages-only, `Model: Skip` subtraction, Blank defaults (9 stages), legacy-Research transition, board-side cutover (human-owned), Tick-state-only law. |
| Config constants | 71–84 | `SESSION_URL_BASE` (runtime, 2-leg resolution), `RESEARCH_LABEL`, `BOARD_URL` (pipeline-channel, never hardcoded), `BOARD_KEY = AD`. |
| Stamps and instants | 86–92 | `$TZ` stamp rule, epoch-ms-is-a-value rule, plugin `localIso` single writer. |
| Repo identity | 94–111 | `Repo:` pickup filter, default-picker repo, sibling-repo spelling table. |
| Card pickup | 112–197 | Four intake paths in priority order (spawn brief → named card → coord walk `Rework → Not Started → Low Priority` → PROPOSE ≤3), dependency gate, `preload_board` consumer/degrade, Provider filtering. |
| Reconcile loop | 198–320 | `agent-card-reconcile` scheduled walk, spawn contract, **Pipeline Control / `Running Pipelines` pickup gate** (lines 233–237), Awaiting Answers, HANDOFF files. |
| Parallel pipeline loops | 323–420 | One session/one card/one iteration, claim-before-move, no-op marker, release wake, zombie firewall. |
| Context handoff | 421–429 | `card-runner` compaction hook. |
| Card-driven kickoff | 431–607 | Card answers replace `pipeline-kickoff` Q1–Q2; checklist/dropdown consumption, slug mint, `Sessions` stack. |
| Board context block | 608–625 | Consumer side of the pre-collected block; claim-time `preload_board` scoped to `swimlane_titles: ["In Process"]`. |
| Research-only cards | 626–659 | `Research`-label iterative loop, ends at Review. |
| Card lifecycle | 660–674 | Review = agent's final destination; Finished human-owned. |
| Grouped-sibling flow | 675–685 | Inbound `related-to` companions under one claim. |
| Variant-run contract | 686–691 | Variant card creation/replay; one literal field id `okb6HMDKNJkqdY3Bc` (`Variant`). |
| Post-plan card write-back | 692–733 | `Sessions`-stack write-back after plan approval. |
| Follow-up cards | 734–744 | Inbox (Backlog) destination, `parent_id` + `fixes` lineage, Creation law. |
| Friction follow-up | 745–756 | Board override of `pipeline-role-coord` step 11. |
| Intake assistant and skill packs | 757–787 | `agent-board` four intake gates, skill-pack routing. |
| Batched question protocol | 788–808 | No live `question` until plan finalised. |
| Launch prompt to agent-plan | 809–816 | Extra prompt text for `agent-plan` launches. |

A generic main skill + subskills split must preserve, at minimum: the
single-authority Stage map (coords cite, never restate), the
checked-stages-only + Blank-defaults law, the four intake paths' priority
order, the claim-time `preload_board` degrade law, the control-card
fail-OPEN read law, the `BOARD_URL`/`SESSION_URL_BASE` no-hardcode laws,
the label human-owned posture with its one creation-time `Research`
carve-out, and the Tick-state-only bound. Site-specific parts that belong
in a per-site subskill/config (not the generic main): Board facts'
hosts/lists/fields/checklists, `BOARD_KEY`, the Stage-map's
repo-specific stage→agent mapping, and the `Running Pipelines` control
card. There is no existing subskill precedent inside `boards` — it is a
flat single file; the only split precedents in the repo are `references/`
subfolders (e.g. `agents-sync/references/`, `skills/wekan-api/references/`).

### 3. Pipeline Control card: where board/list/swimlane ids live

**No literal board/list/swimlane ids exist in any repo source.** Verified:
0 matches for a 24-hex id, `boardId`, `swimlaneId` or `listId` in
`scripts/provision-board.py`, `.opencode/plugin/card-runner/*.ts`, and the
`charts/wekan/rules/*.json` artifacts. Ids are resolved live by title
everywhere:

- `scripts/provision-board.py` (835 lines) — keys on **titles only**
  ("Everything keys on titles: snapshot ids are realism for the apply
  step, which resolves them live", lines 50–51). Constants are title
  strings: `SOURCE_SWIMLANE = "Backlog"`, `TARGET_SWIMLANE = "Planning"`,
  `INBOX_LIST = "Inbox"`, `IN_PROCESS_SWIMLANE = "In Process"`,
  `AWAITING_ANSWERS_LIST`, `TIMEOUT_LIST`, `CUSTOM_FIELD_SPEC` (16-field
  roster, line 278). The only opaque ids are custom-field option ids:
  minted `cf259…` ids (grammar `OPTION_ID_PREFIX = "cf259"`) plus one
  board-side literal — the `Coord` field `TJqSSy8QyNxbB4k5Q` (line 295,
  created outside the engine). No `Pipeline Control` / `Running Pipelines`
  reference at all (0 hits) — the engine provisions structure, not the
  control card.
- `charts/wekan/rules/` — 6 files: `README.md` (119 lines),
  `AGENT-CONTEXT.md` (41 lines), and 4 `board-rules-v12.99-*.json`
  artifacts, each exactly **1 rule** (`createCard` → 5 checklists, names
  and item strings only, no ids, no label ids). The README states rules
  reference **label ids, not names**, so the provision engine's labels
  must land first — but the ids themselves are minted live at apply time,
  never stored in the artifact.
- `.opencode/plugin/card-runner/` — 19 `.ts` files. `core.ts` holds only
  **defaults**: `BOARD_DEFAULTS = { boardTitle: "AI-Dev", boardSlug:
  "ai-dev", boardId: null, swimlaneTitle: "In Process", timeoutListTitle:
  "Timeout", baseUrl: "https://wekan.spencerslab.com" }` (line 82) and
  `FORGE_DEFAULTS = { baseUrl: "https://git.spencerslab.com", owner:
  "CuratedForest", repo: "SpencersLab" }` (line 88), overridable via
  `board.*` config keys. `block-fetch.ts` resolves `board.id`,
  `swimlane.id`, `lists[].id` live from `get_board` / `list_swimlanes` /
  `list_lists` and renders them into the board block (`board_id:`,
  `swimlane_id:`, `lists:`). `Pipeline Control` / `Running Pipelines`:
  **0 hits in the whole plugin** — the control card is read only by the
  reconciler at spawn-decision time via `list_lists` → Inbox →
  `list_cards_in_list` → `get_card_details` (boards SKILL.md lines
  233–237), fail-OPEN when unreadable. The control-card contract itself
  (one human-owned card titled exactly `Pipeline Control` in the Inbox
  list, Backlog swimlane; checked `Running Pipelines` items = the
  `Pipeline:` labels in force) lives only in `boards/SKILL.md`.
- **No `<PROJECT>-board.yaml` / `board.yaml` convention exists.** In this
  repo: `git ls-files` + glob for `board.yaml`, `*-board.yaml`, and
  `*board*.yaml` finds only the unrelated
  `services/monitoring/prod/templates/configmap-grafana-dashboards-litellm.yaml`.
  At `/home/coder` (readable — `ls -la` succeeded): a depth-≤4 find
  pruning `.git`/`node_modules`/`.cache`/`.vscode-server`/`node_modules`
  for `board.yaml`, `*-board.yaml`, `*board*.yaml` returned **nothing**;
  no `*.yaml` or `*board*` at `/home/coder` top level. The nearest
  existing home for board facts is `scripts/provision-board.py`'s title
  constants + `CUSTOM_FIELD_SPEC`, cited by name from `boards/SKILL.md`
  ("named by reference there and never retyped here", line 16).

### 4. Global config posture (`~/.config/opencode/opencode.json`)

**The read was allowed** (read tool, lines 1–80 read; full-file parse by
comment-stripping for key census only — no values edited, no secrets
printed). The file is 222,065 B, JSONC with `//` comments, top-level keys:
`$schema`, display flags, `permissions` (71 rows), `mcp`, `disabled_providers`,
`providers`, `default_agent`, `skills`, `agents`, `compaction`, `plugins`,
`experimental`.

What is actually in it (verified, not AGENTS.md's summary):

- **Agents: 18** under `agents` — `0-pipeline`, `pipeline` (both
  `mode: primary`), 9 `mode: all` (`1-feature-generation`,
  `feature-generation`, `7b-docs-dev`, `7a-docs-user`, `6-review`,
  `5-write-code`, `4-tdd`, `3-plan`, `2-dependency-map`), 7 `mode:
  subagent`. **This contradicts AGENTS.md's record** (".agents block's 18
  ids … at `mode: all`, `pipeline` primary, and the eight subagents"):
  live modes are 9 all / 2 primary / 7 subagent. The 18-id count and the
  "brief names 19, file carries 18" note are correct; the mode split is
  not.
- **Providers: 1** — `providers: { gpu-moe }` only, with 67 model rows
  and `baseURL: https://llama-moe.spencerslab.com/v1` (dead since
  2026-11-28). **No `gpu-ai` row exists in this file on disk**, despite
  AGENTS.md's cf-205 C15 record claiming one diverges here; `gpu-ai` /
  `gpu-llama` live only in the project `.opencode/opencode.jsonc`
  (231+ lines, providers section). `disabled_providers`: 5
  (`kilo`, `llama`, `opencode`, `spencerslab`, `gpu-moe`).
- **MCP: 39 servers** under `mcp.servers`, each `{type, url, disabled,
  timeout}` only — the regular fleet (kubernetes × 8 clusters,
  postgres × 10, global playwright/searxng/renovate/wekan/grafana/
  homeassistant, etc.). No dev-cluster servers (those are in the project
  jsonc).
- **Skills: 4 paths** — `/home/coder/CuratedForest.com/content/tech/home-assistant`
  (exists), `./.agents/skills` (exists only relative to a project root,
  not relative to `/home/coder`), `./skill/` (does not exist — `ls`
  denied by absence), `skills/` (project-relative). `default_agent:
  plan`; `plugins: [/home/coder/.config/openchamber/plugins/openchamber]`;
  `compaction: {buffer: 5%, keep: 30000 tokens, auto: true}`.

Owner-gated posture, as the repo documents it (AGENTS.md §
`~/.config/opencode/opencode.json`, `.rulesync/skills/pipeline-models/SKILL.md`
line 347, `agents-sync/references/permissions.md` line 508): the file is
**machine-local, NOT version-controlled, and no agent edits it** —
RECORD ONLY. Specifically owner-owned: the `gpu-moe` drop-or-repoint
disposition (cf-143 D27, leg U-5), the 18-agent SDLC fleet retirement
(AD-296 record; owner-legs runbook at
`.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/2026-12-17-chore-agent-fleet-cleanup-owner-legs.md`,
which does exist), and any regular-fleet/MCP or provider change (record
in AGENTS.md's table in the same change). The project half
(`.opencode/opencode.jsonc`, 851 lines) is version-controlled and
agent-editable under `edit ask`.

### 5. Where an `expectations` subskill under `skills/cicd` should live

- **`skills/cicd` does not exist.** `skills/` holds exactly 9 custom
  skills (Scout 1 §4): `container-creation`, `dependency-management`,
  `helm-chart-creation`, `llama-swap`, `renovate-changelog`,
  `seaweedfs-debug`, `wekan-api`, `wekan-board-provision`, `wekan-mcp`.
  No `cicd` directory, and `grep -i cicd|ci-cd` over `skills/` +
  `.rulesync/` returns nothing.
- The only `ci-cd` skill in the repo is the **third-party**
  `.agents/skills/ci-cd/SKILL.md` (62 B directory listing — a
  `skills-lock.json`-tracked, do-not-hand-edit vendored copy; its
  `SKILL.md` frontmatter is `name: ci-cd`, description "CI/CD pipeline
  design, optimization, DevSecOps…"). It is not a repo-authored parent
  to hang a subskill on.
- **No parent + subskill precedent exists in `skills/` or
  `.rulesync/skills/`**: every `SKILL.md` in both trees is top-level
  (depth 1 under its root; `references/`/`scripts/`/`evals/` subfolders
  hold supporting files, never a nested `SKILL.md`). The only nested
  `SKILL.md`s in the repo are inside third-party `.agents/skills/`:
  `argocd-advanced/References/ArgocdImageUpdater/SKILL.md` and
  `bmad-toolsmith/shapes/plain-skill/assets/sample-skill/SKILL.md` —
  both upstream artifacts, not repo conventions. The `writing-skills`
  skill itself prescribes a **flat namespace** (`skills/<name>/SKILL.md`
  + supporting files) and heavy-reference split via sibling `*.md`
  files, not nested skills.
- Implication: an `expectations` subskill has no established home to
  inherit. The options the evidence supports are (a) a new top-level
  `skills/cicd/` parent (the first `skills/` skill with no precedent
  need), with `expectations` as either a sibling `skills/cicd-expectations/`
  or a `references/expectations.md` inside `skills/cicd/` (the
  `helm-chart-creation`/`wekan-api` precedent), or (b) a
  `.rulesync/skills/` pair if it must be rulesync-generated. A nested
  `skills/cicd/expectations/SKILL.md` would be the repo's first nested
  skill and would need a discovery convention (OpenCode's `skills/`
  path discovery is what Scout 1 §6 records; no nested-skill discovery
  is documented anywhere).