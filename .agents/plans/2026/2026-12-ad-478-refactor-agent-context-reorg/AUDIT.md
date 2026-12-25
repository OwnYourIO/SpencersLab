# AD-478 C01 Audit — inventory, mapping tables, test baseline

Grounded 2026-12-23 on branch `ad-478-refactor-agent-context-reorg` at
HEAD `0a1c1b8b4823252e866a72c0a8e79c14c0a875f8` (agent-test's pin commit).
Every fact reused from `EXPLORE.md` cites its section; every count below was
re-derived live on this branch with the command shown. Where a live count
disagrees with `EXPLORE.md`, the live count wins and the drift is flagged in
§1.3 — `EXPLORE.md` was not edited. No production file was changed for this
chunk; the only write is this file. `~/.config/opencode/opencode.json` was
read read-only for a key census (§7); no values are recorded and nothing
under `~/.config/` was edited.

## 1. Re-verification of EXPLORE.md counts

Commands: `wc -l` / `git ls-files` / `ls -d … | wc -l` (counts) and a
frontmatter-split word count (`split("\n---\n")`, body = after the closing
`---`) for agent bodies. All reproduced exactly:

| Inventory (EXPLORE §) | EXPLORE | Live | Verdict |
|---|---|---|---|
| `.rulesync/subagents/*.md` (Scout 1 §1) | 18 | 18 | match |
| `.rulesync/skills/pipeline-*/` (Scout 1 §2) | 15 | 15 | match |
| `.rulesync/skills/pipeline-role-*/` (Scout 1 §2) | 9 | 9 | match |
| `.rulesync/skills/` dirs / tracked files (Scout 1 §2, §3) | 25 / 41 | 25 / 41 | match |
| `skills/` dirs / tracked files (Scout 1 §4) | 9 / 36 | 9 / 36 | match |
| `.agents/skills/` dirs (Scout 1 §5) | 71 | 71 | match |
| `boards/SKILL.md` lines / bytes (Scout 1 §2) | 816 / 204270 | 816 / 204270 | match |
| Subagent body word counts, all 18 (Scout 1 §1) | per table | identical, all 18 | match |
| `pipeline-*` line/byte table (Scout 1 §2) | per table | identical, all 15 | match |
| `skills/*` file/line/byte table (Scout 1 §4) | per table | identical, all 9 | match |
| `.opencode/opencode.jsonc` lines (Scout 1 §6) | 850 | 851 | +1 line; host census unaffected (§5.2) |
| `rulesync generate --check` baseline | — | `✓ All files are up to date.` exit 0 | green |

Agent-body fat list (EXPLORE Scout 1 §1, word counts re-derived): flagged,
not thin — `agent-board-coord` 2038, `agent-variant-coord` 2069,
`agent-dep-coord` 1553, `agent-card-reconcile` 2308, `agent-board` 1328,
`agent-explore` 720 (extra `## Role: read-only scout`), `agent-dep-mgr` 844
and `agent-deploy` 669 (thin headings, bloated `## Skills`). Thin baseline
(`agent-fuser` 144, `agent-plan` 337, `agent-test` 356, `agent-review` 360,
`agent-dev` 366, plus the four standalone agents at 231–386 words with one
`## Working contract` paragraph each) is unchanged. C08 thins only the
flagged extras; `## Compaction & fresh-start` stays (Q9).

### 1.3 Drift from EXPLORE.md / other grounding

1. **Global config (material).** `EXPLORE.md` Scout 2 §4 recorded
   `~/.config/opencode/opencode.json` as 222,065 B with an 18-agent
   `agents` block and a 4-path `skills` array. The live file (33,036 B,
   1263 lines, mtime 2026-12-23 09:42) has **no `agents` block at all**
   (`grep '"agents"'` = 0 hits) and a 3-path `skills` array. The
   SDLC fleet `AGENTS.md` records as retired-owner-side is absent from
   disk now; the mode-split contradiction Scout 2 §4 flagged is moot.
   Everything else in §4 reproduced (permissions 71 rows, 39 MCP servers,
   `gpu-moe` only with 67 model rows, 5 `disabled_providers`, no `gpu-ai`
   row). Recorded here and in §7; record correction stays owner-gated
   (Q11, C14). Live full census is in §7.
2. **`CARD.yaml` intake count wrong.** The card's intake findings claim
   "17 pipeline-* skills" in `.rulesync/skills/`. Live count is 15
   (6 process + 9 roles). The other intake claims (25 `.rulesync/skills`
   dirs, 4 `role-*`, 9 `skills/`) reproduced.
3. **Plan Commands names a missing suite.** The plan's Commands list
   `bash tests/agent-board-coord/surface.sh`; that file does not exist
   (exit 127). The directory holds `agents-md.sh`, `rulesync-surface.sh`
   and `gate.sh`; the baseline runs all three (§8) instead.
4. **Chunk C01 task (d) wording superseded.** The chunk file maps wekan
   sources to a flat `skills/wekan/references/*.md`. The second batched
   round overrode that: Q22 (mirror source trees) + Q7 (fold, entry
   points removed) + `DECISIONS.md` + `tests/wekan/surface.sh` all fix the
   mirrored layout in Table (d) below. The flat form is not executed.
5. Line-count method note, not drift: six subagent sources lack a trailing
   newline, so a `splitlines` count reads 1 higher than `wc -l` for them
   (`admin`, `agent-dev`, `agent-fuser`, `dev`, `planner`, `review`).
   `EXPLORE.md` used `wc -l`; its counts are the canonical ones.

## 2. Host census — reproduces Scout 2 §1 exactly

Command: `python3` regex `spencerslab\.com` / `scifi\.farm` occurrence count
(per hit, not per line) over `.rulesync/skills/boards/SKILL.md` plus
`sorted(glob(".rulesync/skills/pipeline-*/SKILL.md"))`:

| File | `spencerslab.com` | `scifi.farm` | Hits on lines |
|---|---|---|---|
| `boards/SKILL.md` | 4 | 0 | 13, 83 (WeKan bot/API + human-facing hosts) |
| `pipeline-models/SKILL.md` | 10 | 0 | 21, 90, 239 (×6 on one line), 337, 347 |
| `pipeline-push-pr/SKILL.md` | 11 | 0 | 28, 30 (×2), 49, 51, 58, 72, 98, 105, 107, 131 |
| `pipeline-role-dependency/SKILL.md` | 1 | 0 | 36 |
| other 12 `pipeline-*` files | 0 | 0 | — |
| **Total** | **26** | **0** | |

Classification is Scout 2 §1's, unchanged: 4 board/host constants, 10
inference-host constants, 11 forge host + `CuratedForest/SpencersLab`
constants, 1 forge example. All 26 externalize by Q5 (control card /
plugin defaults as last resort, C09); no `scifi.farm` hit exists in this
scope at all — the dev-cluster `scifi.farm` surface lives only in
`.opencode/opencode.jsonc` and `.rulesync/rules/overview.md` (§5.2, §5.3).

## 3. Mapping tables

### (a) `pipeline-*` → nested `agents/<sub>/` (Q1, Q20; C03 process, C04 roles)

Source tree: `.rulesync/skills/agents/<sub>/SKILL.md` (generated twin
`.opencode/skills/agents/<sub>/SKILL.md` via `rulesync generate`).
Frontmatter `name:` is `agents-<sub>` / `agents-role-<role>` — prefixed
unique names at nested paths. The parent `agents` takes the former
`pipeline-conventions` content verbatim plus a load-order index (Q23
best guess, `DECISIONS.md`).

| Old source | New path | Frontmatter `name:` | Chunk | Unique content (EXPLORE §2) |
|---|---|---|---|---|
| `pipeline-conventions` | `.rulesync/skills/agents/SKILL.md` | `agents` | C03 | Plan-folder layout, read order, Question-channel table, Committers' laws, RESULT schema |
| `pipeline-gates` | `agents/gates/SKILL.md` | `agents-gates` | C03 | Coord advancement, stuck detection, retry caps, BLOCKED/NEEDS_INFO |
| `pipeline-kickoff` | `agents/kickoff/SKILL.md` | `agents-kickoff` | C03 | New-ticket questions, worktree/branch/session naming |
| `pipeline-models` | `agents/models/SKILL.md` | `agents-models` | C03 | Only home of model-id literals; route tables, board dropdown mapping |
| `pipeline-model-map` | `agents/model-map/SKILL.md` | `agents-model-map` | C03 | Board-side Model Map semantics only; defers resolution to models |
| `pipeline-push-pr` | `agents/push-pr/SKILL.md` | `agents-push-pr` | C03 | Push/PR authority, Forgejo routes, PR end state |
| `pipeline-role-coord` | `agents/role-coord/SKILL.md` | `agents-role-coord` | C04 | Coord loop, Git, Fleet usage, hard rules — all 3 coords |
| `pipeline-role-dependency` | `agents/role-dependency/SKILL.md` | `agents-role-dependency` | C04 | `agent-dep-mgr` only: nightly walk, AD-416 approve/merge, five-rung changelog ladder |
| `pipeline-role-deploy` | `agents/role-deploy/SKILL.md` | `agents-role-deploy` | C04 | `agent-deploy` only: watch-and-report, fixer loop, investigation collection |
| `pipeline-role-dev` | `agents/role-dev/SKILL.md` | `agents-role-dev` | C04 | `agent-dev` only: chunk implementation process |
| `pipeline-role-fuser` | `agents/role-fuser/SKILL.md` | `agents-role-fuser` | C04 | `agent-fuser` only: discover runs, fusion process |
| `pipeline-role-plan` | `agents/role-plan/SKILL.md` | `agents-role-plan` | C04 | `agent-plan` only: planning process, chunk-file template |
| `pipeline-role-research` | `agents/role-research/SKILL.md` | `agents-role-research` | C04 | `agent-research` only: storm + `global-searxng`, `RESEARCH.md` landing |
| `pipeline-role-review` | `agents/role-review/SKILL.md` | `agents-role-review` | C04 | `agent-review` only: review-chunk vs review-full |
| `pipeline-role-test` | `agents/role-test/SKILL.md` | `agents-role-test` | C04 | `agent-test` only: one-session all-chunk test writing |
| *(none)* | `agents/role-explore/SKILL.md` | `agents-role-explore` | C04 | **New** (Q12) — `agent-explore`'s inline scout contract (489 words, EXPLORE §1) becomes a role skill; `tests/agent-explore` t6 already re-pinned to the new home |

The four standalone `role-*` skills (`role-admin`, `role-dev`,
`role-planner`, `role-review`) **keep their names and homes** (Q2) — they
never share an agent with a `pipeline-role-*` (EXPLORE §2 overlap rule);
the overlap assessment is written in `DECISIONS.md` by C04, not baked
into `agents` (Q23 best guess). Start state: 15 `pipeline-*` dirs,
9 `pipeline-role-*` dirs (§1).

### (b) `boards` → generic parent + five flat `boards-*` subskills (Q3; C05)

Section ownership is Scout 2 §2's heading table (line ranges from the
816-line `boards/SKILL.md`); homing below is the audit proposal, with the
single-authority needles pinned by `tests/boards-split/surface.sh` t3 as
the hard constraints. All six files are flat
`.rulesync/skills/<name>/SKILL.md`, frontmatter `name:` = directory name;
the parent is generic laws + load-order index only (≤250 lines, t1).
Site facts go to the control card (structured `site-facts:` block, Q14)
and the identifiers-only pointer `/home/coder/<PROJECT_NAME>-board.yaml`
(Q4, Q15); the pointer + control-card schema lives in a supporting file,
not a skill: `.rulesync/skills/boards/references/site-facts.schema.md`
(t4). No host/`BOARD_KEY`/field-id literal survives in any `boards*` file
(t2) — the 26-census (§2) and the `okb6HMDKNJkqdY3Bc` Variant id
(Scout 2 §2) all externalize.

| Destination | Sections homed (Scout 2 §2 ranges) | Needle pinned (t3) |
|---|---|---|
| `boards` (parent) | Board facts generic shell 11–28 (site constants → schema/control card); Config constants 71–84; Stamps and instants 86–92; Repo identity 94–111 | load-order index naming all five subskills |
| `boards-pickup` | Card pickup 112–197; Board context block 608–625; Parallel pipeline loops 323–420; Research-only cards 626–659 | `## Card pickup`, `preload_board` |
| `boards-kickoff` | Card-driven kickoff 431–607; Post-plan card write-back 692–733; Launch prompt to agent-plan 809–816; Follow-up cards 734–744 | `## Card-driven kickoff` |
| `boards-lifecycle` | Stage map 30–69; Card lifecycle 660–674; Grouped-sibling flow 675–685; Variant-run contract 686–691; Friction follow-up 745–756 | `## Stage map`, `checked-stages-only` |
| `boards-reconcile` | Reconcile loop 198–320; Context handoff 421–429 | `## Reconcile loop`, `Pipeline Control` |
| `boards-intake` | Intake assistant and skill packs 757–787; Batched question protocol 788–808 | `## Intake assistant` |

Loader sets after the split (t5): coords load `boards` + pickup/kickoff/
lifecycle/reconcile; `agent-board` loads `boards` + `boards-intake` +
`wekan`; `agent-card-reconcile` loads `boards` + `boards-reconcile` +
`boards-pickup`.

### (c) `skills/cicd` parent + four nested subskills (Q6, Q21; C06)

Hand-written tree (not rulesync): `skills/cicd/<source>/SKILL.md`,
frontmatter `name:` = `cicd-<source>`; the four top-level entry points
are removed when they nest; `llama-swap` and `seaweedfs-debug` are
untouched siblings. `skills/cicd/references/expectations.md` is a
reference file, not a loadable skill (Q8; carries the no-hand-bumped-
versions, ArgoCD-only and ExternalSecret+Bitwarden rules, t2). Process
language (`pipeline_claim` / `RESULT` / `chunk`) is banned from
`skills/cicd/**` (t3) — process homes in `agents/role-*`.

| Source (lines / files) | New path / name | `references/` moves | Process-vs-mechanics verdict (audit, C06 adjudicates) |
|---|---|---|---|
| `helm-chart-creation` (510 / 6) | `skills/cicd/helm-chart-creation/SKILL.md`, `cicd-helm-chart-creation` | 5 files, incl. `chart-templates.md` (t5) | Mechanics: repo locations, trio, sentinels, pinning, security, tiers, category matrix, reference charts. Process-adjacent: `## Workflow` (112–219, 7 steps) — re-home or trim to tool-use in C06 |
| `container-creation` (492 / 2) | `skills/cicd/container-creation/SKILL.md`, `cicd-container-creation` | 1 file (`image-size-and-cache.md`) | Mechanics: layout, Dockerfile conventions, pinning, consuming from a chart. Process-adjacent: `## Build pipeline` (44–207) and `## Checklist` (477) — C06 decides what stays as tool-use sequence |
| `renovate-changelog` (57 / 1) | `skills/cicd/renovate-changelog/SKILL.md`, `cicd-renovate-changelog` | none | Mechanics: the ladder + output contract. Overlaps the five-rung ladder in `agents/role-dependency` — C06 must cite, not duplicate |
| `dependency-management` (251 / 1) | `skills/cicd/dependency-management/SKILL.md`, `cicd-dependency-management` | none | Mechanics: pin locations, Renovate config options, MCP tooling. Process: `## The dependency-update research workflow` (23) and `## The dep-mgr lane` (150) → `agents/role-dependency` |

### (d) `skills/wekan` fold — mirrored source trees (Q7, Q22; C07)

`skills/wekan/SKILL.md` is the new parent (`name: wekan`), mechanics-only,
deferring process to `boards-*`. Each source mirrors under
`skills/wekan/<source>/` with its internal layout preserved; the mirrored
`SKILL.md` is demoted to a reference document (frontmatter dropped, plain
heading first, t2); the three top-level entry points are removed. This is
the Q22 mirror shape — the chunk file's flat `references/*.md` form is
superseded (§1.3 item 4).

| Source (files / lines) | Mirror destination | `references/` | `scripts/` |
|---|---|---|---|
| `wekan-api` (12 / 2762) | `skills/wekan/wekan-api/SKILL.md` | 5 files, verbatim | 6 Python files verbatim (`auth.py`, `boards_crud.py`, `attachments.py`, `checklists_comments.py`, `lists_swimlanes_cards_crud.py`, `webhook_receiver.py`) |
| `wekan-mcp` (3 / 792) | `skills/wekan/wekan-mcp/SKILL.md` | 2 files (`call-shapes.md`, `reconcile-context.md`) | none |
| `wekan-board-provision` (2 / 444) | `skills/wekan/wekan-board-provision/SKILL.md` | 1 file (`checklist-backfill-runbook.md`) | none (engine stays `scripts/provision-board.py`, title constants unchanged) |

Schema needles (`CARD.yaml`, `preload_board`, `get_card_details`) must
survive at the mirrored `wekan-mcp` path (t4); the parent router names all
three `wekan-*/SKILL.md` homes (t2).

## 4. Pin table — every `tests/**` pin of a moved surface

Census commands (run verbatim, 2026-12-23):

```sh
grep -rln 'pipeline-\|boards/SKILL.md\|helm-chart-creation\|container-creation\|wekan-mcp\|dependency-management' tests/   # 154 files
grep -rlnE '\.rulesync/skills/(pipeline-|boards)' tests/   # 81 files
grep -rlnE '\.opencode/skills/(pipeline-|boards)' tests/   # 67 files
grep -rlnE '/(pipeline-|boards)\b' tests/                  # 121 files (load-name pins)
grep -rhoE '\.rulesync/skills/(pipeline-[a-z-]+|boards)(/SKILL\.md)?|\.opencode/skills/(pipeline-[a-z-]+|boards)(/SKILL\.md)?' tests/ | sort | uniq -c   # 59 distinct old-path tokens
```

Re-pin rule: every `pipeline-<sub>` / `pipeline-role-<role>` path or load
name maps through Table (a); every `boards/SKILL.md` read maps through
Table (b) (parent or the homing subskill); every `skills/<cicd source>`
or `skills/wekan-*` path maps through Tables (c)/(d). Owning chunk owns
its re-pins in the same commit set (`DECISIONS.md` conventions).

Per-suite census for the plan's baseline suites (distinct old-path tokens
pinned, hits in parentheses; `—` = load-name pins only, no path pin):

| Suite | Old paths pinned | New homes |
|---|---|---|
| `tests/agent-perms` | `.rulesync/skills/boards/SKILL.md` ×4, `.opencode/skills/boards/SKILL.md` ×1 | `boards` parent / `boards-*`; A4 already re-pinned to `agents/role-test` (red, §8) |
| `tests/agent-narratives` | `.rulesync/skills/boards/SKILL.md` ×1 | `boards-*`; N14 already re-pinned to `agents/role-plan` (red, §8) |
| `tests/standalone-agents` | none | untouched by renames (standalone `role-*` stay) |
| `tests/agent-board-coord` (3 files) | 41 distinct tokens, 65 hits — every `pipeline-*` + `boards` | Tables (a)/(b); scope-census arms only (§8) |
| `tests/agent-deploy` | `pipeline-role-coord`, `pipeline-role-deploy`, `pipeline-models`, `pipeline-role-dev` (×7) | `agents/role-coord`, `agents/role-deploy`, `agents/models`, `agents/role-dev` |
| `tests/agent-dep-mgr` (5 files) | `boards`, `pipeline-role-coord`, `pipeline-role-dependency`, `pipeline-models` (×12) | `boards-*`, `agents/role-*`, `agents/models` |
| `tests/agent-explore` | `.rulesync/skills/pipeline-role-explore` ×1 (absence pin) | `agents/role-explore` (new; t6 re-pinned, §8) |
| `tests/pipeline-models` | `.rulesync/skills/boards/SKILL.md` ×3, `.opencode/…` ×1 | `agents/models` + `boards-*`; M1 re-pinned (red, §8) |
| `tests/pipeline-push-pr` | — (load names only) | `agents/push-pr`; P1 re-pinned (red, §8) |
| `tests/pipeline-gates` | — (load names only) | `agents/role-coord` + `agents/gates`; t1 re-pinned (red, §8) |
| `tests/wekan-mcp` (17 files) | `boards/SKILL.md` ×7 (source+mirror) | `skills/wekan/wekan-mcp/` mirror; 6 reds on the missing mirror (§8) |
| `tests/wekan-board-provision` (6 files) | `boards/SKILL.md` ×6, `pipeline-models/SKILL.md` ×2 | `boards-*`, `agents/models`; 2 live-board reds (§8) |

The wider census (81 source-path-pinning files across 58 suite dirs,
67 mirror-pinning files, 121 load-name files) is the full re-pin surface;
the per-suite rows above are the ones the baseline (§8) exercised. Later
chunks re-pin from the tables, not from memory; `tests/ad-478-audit` t4
pins that this table names the central suites.

## 5. Q13 surface census

### 5.1 (a) `card-runner` plugin defaults

`grep -rn 'BOARD_DEFAULTS\|FORGE_DEFAULTS\|spencerslab\.com\|scifi\.farm'
.opencode/plugin/card-runner/ --include='*.ts'` — exactly two code hits
plus one comment:

- `.opencode/plugin/card-runner/core.ts:82` — `BOARD_DEFAULTS`:
  `boardTitle: "AI-Dev"`, `boardSlug: "ai-dev"`, `boardId: null`,
  `swimlaneTitle: "In Process"`, `timeoutListTitle: "Timeout"`,
  `baseUrl: "https://wekan.spencerslab.com"`.
- `.opencode/plugin/card-runner/core.ts:88` — `FORGE_DEFAULTS`:
  `enabled: true`, `baseUrl: "https://git.spencerslab.com"`,
  `owner: "CuratedForest"`, `repo: "SpencersLab"`.
- `core.ts:277–278` spreads both into the config; `board.*` / `forge.*`
  config keys override them. `forge.ts:29` is a comment only
  (`git.spencerslab.com` canonical card-link surface). No `scifi.farm`
  anywhere in the plugin.

C09 outcome (Q16): host literals drop to `null` defaults with the
existing fail-open report; the two C09-tagged `node --test` failures in
§8 (`an unset board.baseUrl degrades to null`, `a null forge default
answers unknown`) are the designed reds that chunk closes.

### 5.2 (b) `.opencode/opencode.jsonc` hosts (851 lines)

`python3` regex `https?://([A-Za-z0-9.-]+)`: **16 URL hosts, 6 distinct**;
`spencerslab.com` 10 occurrences, `scifi.farm` 9:

| Host | × | Lines |
|---|---|---|
| `mcp.dev.scifi.farm` | 8 | 31, 40, 52, 61, 70, 79, 93, 221 (`url` values) |
| `ai-router.spencerslab.com` | 2 | 159 (`url`), 236 (`baseURL`) |
| `mcp.home-lab.spencerslab.com` | 2 | 124, 134 (wuulf-budget MCPs) |
| `mcp.infra.spencerslab.com` | 2 | 187, 207 (forgejo read/write MCPs) |
| `llama.spencerslab.com` | 1 | 523 (`baseURL`) |
| `opencode.ai` | 1 | `$schema` only |
| prose hits (comments) | 3 | 8, 9, 10 (scifi ×1, spencerslab ×2), 516 (llama) |

Existing `{env:}` interpolation: 2 occurrences, both `GPU_AI_API_KEY`
(lines 167, 248). C10 (Q17) converts every host above to `{env:VAR}`;
supplier is the workspace env (owner leg), and the unset/default contract
is probed first — never assumed. `skills` path array (lines 830–834):
external home-assistant path, `./.agents/skills`, `skills/` — the
generated `.opencode/skills` is not in the array (Scout 1 §6).

### 5.3 (c) `AGENTS.md` prose (`overview.md`, 853 lines)

`grep -o` occurrence counts: `spencerslab.com` **8**, `scifi.farm` **4**
(12 lines, one hit each). The generated `AGENTS.md` twin (859 lines)
carries the identical 12. Hosts named: `mcp.dev.scifi.farm` (×3),
`ai-router.spencerslab.com`, `llama.spencerslab.com` (×2),
`llama-moe.spencerslab.com`, `mcp.infra.spencerslab.com`,
`mcp.home-lab.spencerslab.com`, `git.spencerslab.com`, `git.scifi.farm`.
C11 (Q13(c)) de-hosts the prose to cite the control-card pointer and the
C10 `{env:VAR}` names instead of restating hosts.

### 5.4 (d) third-party `ci-cd` (read-only)

`.agents/skills/ci-cd/`: **17 tracked files** — `SKILL.md` (496 lines),
10 `assets/templates/{github-actions,gitlab-ci}/*.yml`, 5
`references/*.md`, 1 `scripts/pipeline_analyzer.py`. Frontmatter
`name: ci-cd`. `skills-lock.json` (version 1, 71 entries): `ci-cd` →
source `ahmedasmar/devops-claude-skills`, `sourceType: github`,
`skillPath: ci-cd/skills/SKILL.md`, `computedHash:
bec1f79d1209f2a6d256f0e1d5ee2a939d757ef4fdac65dbf1cd47560ea9ae7a`.
No edit is legal (vendored, hash-pinned). C12 (Q18) supersedes it by
MUST-load order (`/cicd` + `/cicd-*` first) with the hash pin unchanged;
no lockfile change.

### 5.5 (e) global `opencode` skill location

No on-disk `SKILL.md` with `name: opencode` exists in any repo tree
(`.rulesync/skills/`, `.opencode/skills/`, `.agents/skills/`, `skills/`),
and `~/.config/opencode/skills/` is an empty directory. The `opencode`
skill appears in this session's skill catalog, so it is supplied by the
OpenCode runtime/CLI, not by a file this repo owns. The global
`~/.config/opencode/opencode.json` `skills` array (3 paths, §7) points
nowhere near it. C13 (Q19) therefore absorbs it as a dependency record +
degrade only — no vendoring, no machine-global edit.

## 6. `.gitattributes` check-attr matrix

Command: `git check-attr linguist-generated linguist-vendored -- <paths>`
on the plan's Commands paths plus `skills-lock.json`, `tests/**`,
`AGENTS.md`, the plugin and the ticket folder:

| Path | `linguist-generated` | `linguist-vendored` | Rule source |
|---|---|---|---|
| `.opencode/skills/boards/SKILL.md` | true | unspecified | `/.opencode/skills/**` |
| `.opencode/skills/pipeline-models/SKILL.md` | true | unspecified | same |
| `.opencode/agents/agent-dev.md` | unspecified | unspecified | none (Q10: C14 sets explicit `false`) |
| `.opencode/commands/pipeline.md` | unspecified | unspecified | none (Q10: C14 sets explicit `false`) |
| `.agents/skills/ci-cd/SKILL.md` | true | set | `/.agents/**` + later `/.agents/skills/**` |
| `skills/cicd/SKILL.md` (not yet created) | unspecified | unspecified | none — future path resolves unmarked |
| `.rulesync/skills/boards/SKILL.md` | unspecified | unspecified | none (sources stay expanded) |
| `.rulesync/subagents/agent-dev.md` | unspecified | unspecified | none |
| `.opencode/plugin/card-runner/core.ts` | unspecified | unspecified | none |
| `skills-lock.json` | true | unspecified | explicit rule |
| `tests/agent-perms/surface.sh` | true | unspecified | `/tests/**` |
| `AGENTS.md` | unspecified | unspecified | none |
| `.agents/plans/…/AUDIT.md` (this file) | true | unspecified | `/.agents/**` |

Matches Scout 1 §3's verified coverage. C14's four-target reconciliation
(Q10): keep `.opencode/skills` generated and `.agents/skills`
generated+vendored, add explicit `linguist-generated=false` for
`.opencode/agents` and `.opencode/commands`, and judge `skills/` against
the final tree.

## 7. Global-config inventory (`~/.config/opencode/opencode.json`, read-only)

Key census only — parsed by comment-stripping outside strings (JSONC);
no values recorded, no edits. Live state (33,036 B, 1263 lines, mtime
2026-12-23 09:42; 6 `.bak` files sit beside it, unopened):

- Top-level keys (13): `$schema`, `auto_collapse_reasoning`,
  `terminal_command_display`, `code_edit_display`, `permissions` (71
  rows), `mcp`, `disabled_providers`, `providers`, `default_agent`,
  `skills`, `compaction`, `plugins`, `experimental`.
- `mcp.servers`: **39** servers (the regular fleet; no dev-cluster
  servers — those live in the project jsonc).
- `providers`: **`gpu-moe` only, 67 model rows**; `disabled_providers`:
  5 (`kilo`, `llama`, `opencode`, `spencerslab`, `gpu-moe`). No `gpu-ai`
  row exists (Scout 2 §4's live finding; the `AGENTS.md` record claiming
  one diverges is stale and stays uncorrected — owner-gated, Q11).
- **`agents`: no block at all** — the 18-agent SDLC fleet Scout 2 §4
  recorded is absent from disk (drift, §1.3 item 1).
- `skills`: 3 paths (`/home/coder/CuratedForest.com/content/tech/home-assistant`,
  `./.agents/skills`, `skills/`); `default_agent: plan`; `plugins`: 1
  (OpenChamber); `compaction`: `buffer`/`keep`/`auto`;
  `experimental`: `mcp_skills`/`mcp_apps`. `spencerslab.com` occurs 23
  times in the file (grep count).
- Posture unchanged: machine-local, not version-controlled, no agent
  edits it. Removal / record correction is an owner leg (C14 runbook).

## 8. Baseline — plan Commands suites on the untouched branch

Run 2026-12-23 from the repo root, before any write. Exit codes and the
first `FAIL:` line are verbatim. "Red" below is pre-existing or
designed-red by the pinning chunk — none of it was fixed here.

| Command | Exit | Verdict |
|---|---|---|
| `bash tests/agent-perms/surface.sh` | 1 | FAIL `A4[AC4]: .rulesync/skills/agents/role-test/SKILL.md write-surface line does not include top-level tests/ (red before C01 dev phase)` — A1–A3 ok; re-pinned to the C04 home |
| `bash tests/agent-narratives/surface.sh` | 1 | FAIL `N14[cf-254 C02 AC2]: .rulesync/skills/agents/role-plan/SKILL.md missing` — re-pinned to the C04 home |
| `bash tests/standalone-agents/surface.sh` | 0 | PASS (11 ok) |
| `bash tests/agent-board-coord/surface.sh` | 127 | **no such file** (see substitutes) |
| `bash tests/agent-board-coord/agents-md.sh` | 1 | FAIL `c7` only — scope census names the untracked plan file; c1–c6 ok |
| `bash tests/agent-board-coord/rulesync-surface.sh` | 1 | FAIL `c8` only — same scope census; c1–c7 ok |
| `bash tests/agent-board-coord/gate.sh` | 2 | harness refusal: `CHUNK_BASE is unset` (not a verdict) |
| `env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/gate.sh` | 1 | FAIL `t14` only — same scope census; t1–t13 ok |
| `bash tests/agent-deploy/surface.sh` | 0 | PASS (11 ok) |
| `bash tests/agent-dep-mgr/surface.sh` | 0 | PASS (7 ok) |
| `bash tests/agent-explore/surface.sh` | 1 | FAIL `t1[C02 AC5]` — `body must MUST-load /agents (AD-478 C03)`; t6 re-pinned to `agents/role-explore` |
| `bash tests/pipeline-models/surface.sh` | 1 | FAIL `M1[AC1]: .rulesync/skills/agents/models/SKILL.md missing` — re-pinned to the C03 home |
| `bash tests/pipeline-push-pr/surface.sh` | 1 | FAIL `P1[AC1]: .rulesync/skills/agents/push-pr/SKILL.md does not exist (red before C01 — the skill is the C02/C03 name to reference)` |
| `bash tests/pipeline-gates/validation-fix.sh` | 1 | FAIL `t1: .rulesync/skills/agents/role-coord/SKILL.md missing` — re-pinned to the C04 home |
| `bash tests/wekan-mcp/*.sh` (17 files) | mixed | 11 PASS; 6 FAIL — `board-context` (agent-board permission contract: `readonly*` allow present, `OQ7: dev-boards* ONLY`), `board-provisioning`, `create-card-position`, `create-list`, `rest-overview-v102`, `skill-surface` — the last five first-fail `skills/wekan/wekan-mcp/SKILL.md does not exist (C01 Task 1: ship the skill)`, i.e. the C07 mirror red |
| `bash tests/wekan-board-provision/*.sh` (6 files) | mixed | 4 PASS (`backfill`, `checklist-cutover`, `lane-inert`, `surface`); 2 FAIL — `ad-377-restructure` `R1[AC2]: retired field-name vocabulary survives in the swept surfaces`, `apply-readback` `a1[AD-376 C02 AC3]: the board's custom fields are not the ruled 16-field roster` — live-board reds, not rename-shaped |
| `bash tests/ad-478-audit/surface.sh` (chunk test) | 1 | FAIL `t1[C01 AC1]: AUDIT.md does not exist — C01 dev writes the audit artifact (designed red, not a harness fault)`; t2/t3 HOLD arms green on the untouched branch |
| `npm ci` then `npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json` | 0 | PASS (tsc gate; `npm ci` added 4 packages, `node_modules/` is gitignored) |
| `node --test tests/opencode/*.test.ts` | 1 | 574 tests: **564 pass, 10 fail** — `b11` board-context DELETED pin, `t8`/`h4` readConfig defaults arms, `f4` config-defaults arm, and the two C09-tagged arms (`an unset board.baseUrl degrades to null`, `a null forge default answers unknown`) |
| `rulesync generate --check` | 0 | PASS — `✓ All files are up to date.` |

Baseline-red list (the set later chunks must not be blamed for): the six
re-pinned-to-new-home reds (agent-perms A4, agent-narratives N14,
agent-explore t1, pipeline-models M1, pipeline-push-pr P1,
pipeline-gates t1), the six `wekan-mcp` reds (five C07-mirror + one
agent-board permission contract), the two `wekan-board-provision`
live-board reds, the three `agent-board-coord` scope-census arms on the
untracked plan folder, and the ten `node --test` failures (two C09,
rest readConfig/board-context arms). This chunk's own
`tests/ad-478-audit` flips green when this file lands; review re-runs
the same list and diffs the red set.
