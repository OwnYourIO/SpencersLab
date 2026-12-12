# EXPLORE.md — cf-196-feat-board-rules-write-access (AD-196 + fused AD-192)

Scout ground-pass for the `Exploration` stage. Everything below was read off disk
(worktree `/home/coder/SpencersLab/.agents/worktrees/cf-196-feat-board-rules-write-access`,
branch `cf-196-feat-board-rules-write-access`, HEAD `5b968ceb7`) plus two read-only
`dev-boards` rule reads against the live AI-Dev board (`TNQJ2BrXenZovngTS`) on
2026-12-09. No file outside this folder was touched. Plan/coord: read this before
writing the plan; every claim carries its `file:line` evidence.

## 0. Headline facts the plan must not inherit wrong

1. **The AD-192 in-tree fix has NOT landed.** `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/board-rules-v12.78-kickoff-merge.json:22`
   still ends `…,brother-ptouch-automation,CurateForest.com` (missing `d`). The card
   text's claim that "its Services row is already owner-corrected to `CuratedForest.com`"
   is **true of the live board rule and false of the tracked file** — see §0.2.
2. **The live board is already one generation ahead of the tracked artifact.** Live read
   2026-12-09: the ENABLED createCard rule is `KXjnRdcYeYMyrHa6q`
   "Std checklists + defaults (v12.78 · kickoff merged)" whose Services extra already
   ends `CuratedForest.com` (correct), Lifecycle = the 12 merged names, HITL = the 9
   stop-point names, one `checkItem` `Model(s)`→`Qwen Dense`. The rule AD-192's card
   named (`yQphoJdQWap3iWWRp`, same title) still exists but is **`enabled: false`** and
   still carries `CurateForest.com`. So the owner re-imported a corrected v12.78 as a
   NEW rule; the repo has four disabled `Std checklists + defaults` rules as history
   (Flash-era `iacQY5QxQbPfzjgjR`, Dense 11-item `Wt2CRjuikgde6eFb7`, v12.77
   `sJTNhD7s5HrrPpkTB`, v12.78-typo `yQphoJdQWap3iWWRp`) + the enabled corrected
   `KXjnRdcYeYMyrHa6q`. Board now reports **24 rules** (older EXPLORE said 19).
   Consequence: a schema-2 capture must read the **enabled** rule — the provision skill's
   step-1 capture text says "the createCard rule" without saying which of the two
   same-titled ones (`skills/wekan-board-provision/SKILL.md:99-105`); a capture of the
   disabled twin would report phantom Services drift.
3. **Nothing in the fused AD-192 scope has landed on this branch either.** `scripts/provision-board.py`
   is still the v12.77 13-item generation and `RULES_ARTIFACT` still points at cf-124's
   file (§2). The pointer is therefore still pinned exactly once — the fusion note in
   `STATE.json` ("RULES_ARTIFACT pointer pinned exactly once across both cards") holds,
   and the move + the realign are one coupled change: pointing at the v12.78 file without
   moving `CHECKLIST_SPEC` + the boards enumeration reddens `checklist-cutover` t7/t8 by
   construction (artifact Lifecycle is 12 names, HITL is 9, engine/boards say 13/13).
4. **AD-194's permission work is NOT in-tree** (§10): `agent-card-reconcile` still ends
   with `edit: '*' deny`, and no `action: bash` row exists anywhere in `.rulesync/`
   (`shell` is this config's verb).
5. This folder has **no `FRICTION.md`, no `DECISIONS.md`, no plan file yet** — only
   `CARD.yaml`, `CARD-AD-192.yaml`, `STATE.json`. §11 therefore carries the relevant
   prior-ticket friction instead of a local log.

## 1. The current-generation rules artifact (AD-196 scope 1 — the file to move)

Path: `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/board-rules-v12.78-kickoff-merge.json`
— exists, tracked in git (`git ls-files` lists it), **1672 bytes / 42 lines**, one commit
of history: `2a21e4e92 feat(cf-140): owner card tweaks -- kickoff merged to one item,
HITL trimmed to stop points`.

Structure (verbatim shape, single-rule envelope):

- `rules[0].title`: `"Std checklists + defaults (v12.78 · kickoff merged)"` (line 4)
- `rules[0].trigger.activityType`: `"createCard"` (line 6)
- `rules[0].action`: `addChecklistWithItems` on `Model(s)` =
  `"Qwen Large,Qwen Dense,Qwen Flash,Local (gpu-ai)"` (lines 8-12)
- `rules[0].extraActions` (lines 13-39):
  - `checkItem` `Model(s)` → `Qwen Dense` (15-18) — exactly one checkItem
  - `addChecklistWithItems` **Services**, 19 items (line 22), last token verbatim:
    `"backups,…,brother-ptouch-automation,CurateForest.com"` ← **the AD-192 typo, unfixed**
  - `addChecklistWithItems` **Type**, 7 items (line 27)
  - `addChecklistWithItems` **Lifecycle**, 12 items (line 32):
    `"Kickoff (rename + worktree),Exploration,Agent Decides Research,Planning,Test Writing,Chunk Development,Chunk Review,Final Review,Deployment,Single Session,Follow-up cards created,Human in the Loop"`
  - `addChecklistWithItems` **Human in the Loop**, 9 items (line 37):
    `"Exploration,Agent Decides Research,Planning,Test Writing,Chunk Development,Chunk Review,Final Review,Deployment,Single Session"`

Cosmetic defect to fix while the file is open: the Services `extraAction` closes with
`six`-space indentation at line 23 (`      },`) where every sibling uses eight — valid
JSON, inconsistent formatting.

Sizes/paths of the older generations (applied history — stay put): §9.

## 2. `scripts/provision-board.py` (434 lines)

| What | Where | Verbatim current value |
|---|---|---|
| `RULES_ARTIFACT` | **:159** | `".agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json"` |
| `LIFECYCLE_ITEMS` | :93-107 | 13 names, `Session Rename`, `Worktree Creation` first … `Follow-up cards created`, `Human in the Loop` last |
| `CHECKLIST_SPEC["Services"]` | :109-132 | 19 items, :129 `"CuratedForest.com"` (engine side is spelled **correct**) |
| `CHECKLIST_SPEC["Type"]` | :133-136 | 7 |
| `CHECKLIST_SPEC["Model(s)"]` | :143-146 | 4, `"checked": ["Qwen Dense"]` |
| `CHECKLIST_SPEC["Lifecycle"]` | **:147** | `{"items": LIFECYCLE_ITEMS, "checked": []}` |
| `CHECKLIST_SPEC["Human in the Loop"]` | **:148** | `{"items": LIFECYCLE_ITEMS, "checked": []}` — HITL **aliases the same constant**; AD-192's "no longer aliases LIFECYCLE_ITEMS" is a structural change here, not a text edit |
| cf-124 pointer comments | :78 `(genuine gates — cf-124 D15)`, :81 `checklist mirrors the same thirteen`, :85 `Services is the SPLIT law (cf-124 D22)`, :150-152 `(cf-124's 13-item generation, named for the real v12.77 pin, D11)`, :154-156 names the cf-106/cf-96 history files | count claims live in the comment block :74-92, not in the module docstring (:2-39 — the docstring describes the schema-2 diff, the runbook note and the never-applies law, no counts) |
| `RULES_ARTIFACT` consumers | :312 (`print_checklist_note` stderr runbook line), :372 (`update_createcard_checklists` action `artifact` field), :387 (`render_text` prints it) | single constant — one edit moves all three |

Other consumer, no second literal to move: `scripts/board-checklist-backfill.py:68-76`
imports `module.CHECKLIST_SPEC` **and** `module.RULES_ARTIFACT` from the sibling script and
prints it at :239-241 ("the provision dry-run keeps reporting createCard rule drift until
the owner imports {rules_artifact}").

## 3. `tests/wekan-board-provision/` — the pins that must move

### `checklist-cutover.sh` (830 lines)

Identity/pin block:

```
109: ARTIFACT=".agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json"
110: V1=".agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/board-rules-v12.65.json"
116: ARTIFACT_DIR=".agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency"
```

t2 pointer checker (`artifact_ptr.py` heredoc, :197-219) — the two arms AD-196 moves:

```
212: if not re.search(r"board-rules-v12\.77[\w.-]*\.json", path):
213:     print(f"the artifact path must name the current-generation rules file (board-rules-v12.77*), got {path}"); sys.exit(1)
214: if not path.startswith(sys.argv[2] + "/"):
```

plus its controls: the positive control rewrites the artifact field to
`".agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77.json"`
(:246) and the negatives hardcode the stale/prev-gen/old-name pointers at :268, :270, :272.
Header/comment restatements of the same pin live at :23, :71-77, :114-115, :199-200, :288.

t3 (:306-332) pins the applied state on the *list* dimension only (exactly the two
In-Process `create_list` ensures, `len(got) != 2`) and its `ok` line at :332 says
`matching extras (Services 19 + Lifecycle/HITL 13, Dense Model(s))` — the count text moves,
the arithmetic (2 actions) does not.

t5 (:363-416): `extract_skill_stages` (:150-163) parses the **boards skill's `**Lifecycle**`
bullet** for a ≥3-backtick run and compares it against engine list constants; failure text
at :379 names `13 names in the cf-124 generation`, :380 `equal the 13-name spec (HITL may
alias the same constant…)` — that parenthetical stops being true once HITL splits out — and
:415/:416 restate `13+6=19` / `landed 13-item text`. The Services split leg (:387-413) pins
`folders` from live `ls services/` (13 today) + `fixed = ["home-assistant", "agent context",
"HomeAssistant", "Home-Assistant-Label-based-Features", "brother-ptouch-automation",
"CuratedForest.com"]` (:402-404) — **note: engine side already correct-spelled**.

t6 (:420-469) — the hand-managed provision-skill pins:

```
431:   grep -qE 'board-rules-v12\.77' "$SKILL" \
438:   grep -qE 'Services \(19' "$SKILL" \
440:   grep -qE '13 stage names|13-item' "$SKILL" \
442:   if grep -qE '11 stage names|11-item|Services \(15' "$SKILL"; then   # stale-count negative
445-457: v12.65-dense CURRENT-pointer negative (260-char window, history-clause whitelist)
459-467: negative: the skill must never say the AGENT applies checklist changes
```

t7 (:479-626) — the artifact pins:

```
480:   [ -f "$ARTIFACT" ] || fail …
508: FIXED4 = ["HomeAssistant", "Home-Assistant-Label-based-Features",
509:           "brother-ptouch-automation", "CuratedForest.com"]
510: assert adds["Services"][:15] == v1adds["Services"]      # COPIED-from-v1 leg (v1 = cf-96 file)
512: assert adds["Services"][15:] == FIXED4
514: assert len(adds["Services"]) == 19
524: assert run and run[-1] == "Human in the Loop" and len(run) == 13
525: assert adds["Lifecycle"] == run
526: assert adds["Human in the Loop"] == run                 # ← the mirror equality (breaks at 9≠12)
527-530: run == ["Session Rename","Worktree Creation", … ,"Human in the Loop"]
532-537: exactly one checkItem, Model(s) → Qwen Dense
```
plus ten fabricated-defect controls (:611 list, including `services_no_cf` at :593-595 which
drops the token `CuratedForest.com`) and the bare-list envelope control (:619-625).
`t7` also proves its copy-source (`$V1`) is the pre-Dense generation (:546-562).

t8 (:629-694) — engine↔artifact equality:

```
640:         if len(vals) == 13:            # engine 13-item constant finder
643:     print("t8: the engine carries no 13-item spec constant — …")
676-678: artifact Lifecycle/HITL lists must each equal SOME engine 13-item constant
681: if services_spec != adds["Services"]   # engine CuratedForest.com vs artifact CurateForest.com
```

:681 is the leg that fails **today** if `ARTIFACT` is re-pointed at the un-fixed v12.78 file —
independent evidence that the spelling fix and the pointer move are one commit.

t1 (:167-188), t4 (:335-360), t9 (:697-719), t10 (:722+) are vocabulary/generation-neutral
except t10's drift-alarm coherence (:761 mentions the retired label only).

### `surface.sh` (703 lines)

Pins the **structure** dimension only; no checklist-count legs. t2 (:180-245) pins the live
schema-1 fixture's exact plan: `4 create_list + 8 Bucket + 2 Provider + 1 Research: Parallel
+ 16 rules = 31 actions` (:244-245); p3 (:575-639) pins the 31 = 29 + 2 byte-stability and the
fixture-pair diff; p5 (:698) pins the retired Timeout wording. The schema-1 fixtures carry no
`checklist_extras`, so **surface.sh needs no count change from this ticket** — grounded, not
assumed: `ai-dev-live-2026-10-31.json`, `ai-dev-full-provisioned.json`,
`ai-dev-awaiting-answers-provisioned.json`, `ai-dev-no-awaiting-answers.json`,
`ai-dev-no-inbox.json` are all `schema: wekan-board-snapshot/1`.

### `backfill.sh`

```
163: if "Lifecycle" not in spec or len(spec["Lifecycle"]) != 13:
164:     print("harness: CHECKLIST_SPEC not readable or not the 13-item generation — …")
```

A third suite in this folder the cards never named — moves with the 12-name realign.

### fixtures

| Fixture | schema | Extras it carries |
|---|---|---|
| `ai-dev-schema2-matching.json` | 2 | Services **19** (`CuratedForest.com`), Lifecycle **13**, HITL **13** (identical mirror), Model(s) 4 checked `Qwen Dense`, Type 7 |
| `ai-dev-schema2-labelcase.json` | 2 | same 19/13/13 |
| `ai-dev-schema2-no-parallel-label.json` | 2 | same 19/13/13 |
| `ai-dev-schema2-drift.json` | 2 | deliberately stale: Lifecycle 10 (`Pre/Post Research` era), HITL 4 (`Research,Plan,PR,Deployment`), Services 15, Model(s) checked `Qwen Flash` |
| `ai-dev-live-2026-10-31.json`, `ai-dev-full-provisioned.json`, `ai-dev-awaiting-answers-provisioned.json`, `ai-dev-no-awaiting-answers.json`, `ai-dev-no-inbox.json` | 1 | none |
| `board-backfill-sample.json` | `wekan-board-export/1` | none (backfill input) |

The three 19/13 fixtures + `backfill.sh:163` are the AD-192 pin families in this folder; the
drift fixture stays stale by design (its job is "drift exists"), but its Lifecycle/HITL/Services
generation text should be re-checked if the realign re-cuts t2's expectation.

## 4. `skills/wekan-board-provision/SKILL.md` (186 lines, hand-managed — never regenerates)

Citations/bullets that move (verbatim):

```
3:  description: "… and diff the createCard rule's checklist extras (13-item Lifecycle + Human in the Loop mirror, Model(s) → Qwen Dense default-checked) against the spec via a schema-2 snapshot. …"
60:   the multi-action createCard rule carries five extras — Services (19
61:   items: the derived `ls services/` folder half plus the six fixed
62:   non-folder work targets), Type (7), Model(s) (4, arriving with `Qwen Dense`
63:   checked), Lifecycle (the 13 stage names in card order, `Session Rename`
64:   first and `Human in the Loop` last, unchecked so the blank nine-stage
65:   Lifecycle default governs), and Human in the Loop (the same 13 names,
66:   unchecked; the OQ6/OQ13 rulings). Against a
70:   `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json`
71:   (the artifact is re-issued by whichever ticket moved the checklist
72:   vocabulary; the cf-106 `board-rules-v12.65-dense.json` is applied history,
73:   and so is the cf-96 `board-rules-v12.65.json` it re-issued). A board still
156:  WeKan UI → Rules → Import JSON of the artifact the plan names
157:  (`.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json`,
158:  the 13-item vocabulary generation), which replaces the createCard rule's
```

The t6 negative arms (§3) pin the *absence* of `11 stage names|11-item|Services (15` and of a
CURRENT-pointer `v12.65-dense` citation, and :459-467 pins that the skill never says the agent
applies — those invariants survive this ticket. Capture text at :99-105 is where an
"enabled rule wins" clause would go (see §0.2).

## 5. `.rulesync/skills/boards/SKILL.md` (632 lines) + generated mirror

- **Board facts enumerations** (AD-192 scope 3): `:18` Services (derived folders ∪ fixed six,
  ends `CuratedForest.com` — canonical), `:21` Lifecycle (13 backticked names,
  `Session Rename` first), `:22` Human in the Loop (`: the SAME thirteen names as the Lifecycle row …`).
- **Transition subsection** (`:56` heading, `:58` body) carries both the v12.78 citation and the
  retirement note — verbatim fragments of :58:
  "…and future cards arrive merged per the `board-rules-v12.78-kickoff-merge.json` artifact."
  and "The same ruling trims the Human in the Loop mirror to the nine stop-point stage names
  (kickoff plumbing and the meta item are not human stops); the Board-facts enumeration and the
  pin families citing the thirteen-name mirror realign on the owner's follow-up ticket."
  ⚠ the citation there is a **bare filename**, not a path — AD-196's "four surfaces cite the
  path" is three paths + this one name.
- **Board-side cutover section** (`:60` heading, `:62` body): "Aligning the live AI-Dev board with
  the 13-item design is runbook work, in this order: (1) … (4) update the multi-action createCard
  rule's checklist extras via the current-generation rules-import artifact
  `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json`
  — cf-124 C01 produces it modify-only … (the cf-106 `board-rules-v12.65-dense.json` and the cf-96
  `board-rules-v12.65.json` it re-issues stay as the applied history) …"
- **Mirror**: `.opencode/skills/boards/SKILL.md` exists (663 lines) and carries the same two
  citations at **:89** (Transition) and **:93** (cutover). Generated — never hand-edit;
  `rulesync generate --check` is green today (§8), so the mirror is current.
- `:52` also states the two members that never enter the default stage list, and `:180` cites the
  Stage map's Transition subsection — wording to check for count drift.

## 6. `services/home/prod/` — grounds the A-vs-B placement decision

Full listing:

```
services/home/prod/Chart.lock      1603 B
services/home/prod/Chart.yaml      2071 B
services/home/prod/values.yaml    39155 B
services/home/prod/templates/      19 files (appset.yaml, generic-ingress.yaml, pg-paperless*.yaml,
                                 pvc-*.yaml, secret-*.yaml — incl. secret-wekan-sso.yaml)
```

- **`.helmignore` does NOT exist here** (nor anywhere under `services/` —
  `find services -name .helmignore` is empty). Repo precedents live only in `charts/`:
  `charts/amd-gpu`, `charts/coder`, `charts/llama-swap`, `charts/radiance`. The `charts/coder`
  one is the on-point precedent: it excludes `coder-templates/` because that directory is
  consumed from the source checkout and "NOT part of the packaged Helm chart".
- **`files/` does NOT exist here** (no `files/` dir anywhere under `services/`). In `charts/` the
  convention exists twice: `charts/pictaria/files/tags.json` consumed via
  `.Files.Get "files/tags.json"` (`charts/pictaria/templates/configmap-pictaria-tags.yaml:7`) and
  `charts/llama-swap/templates/configmap-tools.yaml:23-25` (`.Files.Get "scripts/…"` with the
  `.helmignore`-documented posture).
- `Chart.yaml` (`:39-48`) pins the upstream wekan chart twice — `wekan 12.99.0` plain and
  `wekan 12.99.0` aliased `boards` ("Have to split wekan into 2 pods to handle 2 urls"),
  repository `https://wekan.github.io/charts/`. 16 dependencies total; `Chart.lock` matches
  (digest `sha256:6b05dea6…`, generated 2026-11-21). No `charts/wekan/` exists (75 charts, none
  named wekan) — the card's opening fact is confirmed.
- How ArgoCD consumes the umbrella: `services/home/prod/templates/appset.yaml` emits an
  Application whose chart source is a **git path** (`repoURL … services.repo`,
  `targetRevision: main`, `path: '{{ $servicePath }}'` built as
  `<services.repo.path>/<serviceName>/<stage>` = `services/home/prod`), plus a second
  `chart: "base"` OCI source pinned by `baseChartVersion: 1.0.202` and
  `manifest-generate-paths: ".;.."`. Values come from `valueFiles` + `custom-values/**` URLs.
  **Nothing packages `services/*` charts.**

Mechanics that discriminate A vs B (all in-repo evidence):

1. `.forgejo/workflows/build-charts.yaml` is path-limited to `charts/`: detection diffs
   `git diff --name-only … -- charts/` (:184), selects `charts/$n/Chart.yaml` (:197-198, :221),
   and `helm package "charts/${{ matrix.chart }}"` runs only on matrix charts (:336). A new dir
   under `services/` therefore triggers no build and rides no published tarball. → A's tarball
   caveat is theoretical in this repo's lanes.
2. `helm lint services/home/prod` **passes** (exit 0; `[INFO] icon is recommended` +
   `[WARNING] chart directory is missing these dependencies: mosquitto,…,wekan,wekan,app-template×6`).
   `helm template services/home/prod` **fails today** (exit 1: "found in Chart.yaml, but missing in
   charts/ directory: mosquitto, …" — deps are not vendored; ArgoCD resolves them at render time).
   The card's Commands pair `helm lint … && helm template …` is therefore half-red in a fresh
   worktree **before any change**: verify the lint leg, and treat the template leg as
   needs-`helm dependency build` (network) or report it as pre-broken.
3. `.Files.Get` reachability (§6 `charts/pictaria`) is the only functional difference: option B's
   file is addressable from a future ConfigMap template; option A's is not, and `helm package` of
   the umbrella (never done in this repo) would bundle both equally unless a `.helmignore` line
   excludes it. `files/` additionally survives `helm lint` without warning; a non-standard top-level
   dir like `rules/` likewise does (lint only inspects `templates/`, `values.yaml`, `charts/`).
4. Renovate: no manager reads JSON here; `tests/renovate/services-values-pins.sh:212-215` globs
   `services/*/*/values.yaml` and pins 13 files — unaffected by a `rules/` dir or a `files/` dir.
   `tests/renovate/chart-lock-consistency.sh:163-166` pins the wekan `Chart.yaml`/`Chart.lock`
   pair — untouched by either placement.
5. aislop gate (`.aislop/config.yml`) excludes only vendored paths; `services/**` is in scope, but
   JSON/Markdown are not scoreable code (prior runs report "nothing scoreable (markdown)").

Repo conventions that bind the choice either way: AGENTS.md's service-trio rule (a new *service*
needs chart + ApplicationSet + proxy entries — neither A nor B adds a service), and the
"never bump versions by hand" law (do not touch `services/home/prod/Chart.yaml` version or the
wekan pins).

## 7. Board-family agent permission sources (AD-196 scope 3)

Sources in `.rulesync/subagents/`, generated mirrors in `.opencode/agents/`
(mirror = source minus the YAML comments; `rulesync generate --check` green ⇒ in sync:
`agent-board-coord*` 489/510-line sources → 429/448-line mirrors, `agent-card-reconcile` 125→112,
`agent-board` 75→70).

Current `edit`/`shell` shape per file:

- **`agent-board-coord.md` (489) / `agent-board-coord-local.md` (489)** — byte-identical
  except `name:` + `description:` (diff verified): `'*'/'*' deny` (:10) → `read '*' allow` (:17)
  → env denies → `skill '*' allow` + 6 `pipeline-role-* deny` → `question '*' allow` →
  six `global-*`/`readonly-global-*` allows (:55-70) → `opencode '*' allow` → session-API shell
  allows → kickoff shell allows → **`shell '*'`-class git floor (:146-350: the deny ladder, then
  the sanctioned allows, then `shell git push* deny` (:347) + `shell git *push* deny` (:350))** →
  `subagent` roster (:353-385) → `execute '*' allow` (:388) → `opencode_worktree_*` /
  `opencode_session_*` (:398-410) → `dev-boards*` (:413) → `pipeline_claim/release/status`
  (:422-428) → then the four write rows:
  ```
  431: - action: edit / resource: .agents/plans/**/STATE.json / allow
  434: - action: edit / resource: .agents/plans/**/DECISIONS.md / allow
  437: - action: edit / resource: .agents/plans/**/FRICTION.md / allow
  443: - action: edit / resource: .agents/plans/**/CARD*.yaml / allow     ← block-closer
  ```
  No `.agents/plans/**` blanket, no `services/**`/`charts/**` write row anywhere.
- **`agent-board-coord-pr.md` (510)** — same block, shifted: push rows at :347-365 are the
  narrower `git push*main*` / `git push -f*` family under `pipeline-push-pr`; write rows at
  **:449/452/455/461** (`STATE.json`, `DECISIONS.md`, `FRICTION.md`, `CARD*.yaml` closer).
- **`agent-card-reconcile.md` (125)** — deny-all (:10), `read '*'` (:17), env denies,
  `skill/question/execute allow`, `dev-boards*` (:41), **`shell '*' deny` (:44)** with the
  session-API allows (:49-70) + `date *`/`ls`/`ls *`/`pwd`/`pwd *` after it, then
  **:88-90 `edit '*' deny`** and `subagent '*' deny`. It has **no file-write path at all** and no
  `bash` verb.
- **`agent-board.md` (75)** — deny-all (:10), four *enumerated* read allows (`.agents/plans/**`,
  `.opencode/skills/**`, `.agents/skills/**`, `skills/**` — the pre-D12 shape, not `read '*'`),
  env denies, `skill/question/execute`, `dev-boards*` (:44), `shell '*' deny` (:47) + `ls *` allow,
  **:55-57 `edit '*' deny`**, `subagent '*' deny`.

Twin/pairing laws that bind an edit:

- `agent-board-coord` ↔ `agent-board-coord-local` are commit-only aliases → one edit lands on both
  in the same commit (AGENTS.md; also `tests/agent-perms/surface.sh:1473` "agent-board-coord alias
  and agent-board-coord-local drifted apart (sources)"). Same law for `agent-coord` ↔
  `agent-coord-local` if that family is touched.
- Every edited source **and** its `.opencode/agents/` mirror must be regenerated together
  (`tests/agent-perms/surface.sh:953`, `:1503` byte/parsed-identity legs).
- **Row-position law** (`tests/agent-perms/surface.sh:2544-2582`, arm A21, runs over the six coord
  sources + six mirrors): `read '*'` must stay at index 1; the six legacy enumerated read rows must
  stay absent; the six fleet rows verbatim; no `admin-global-*` allow; and
  `perms[-1] == {"edit", ".agents/plans/**/CARD*.yaml", allow}` with `perms[-2]` == the base tail —
  i.e. **a new `edit` row must be inserted BEFORE the `CARD*.yaml` closer, not appended after it**
  ("new rows land before the tail, never after it … the push floor/exception ladder is
  load-bearing").
- Row-shape pins for the two non-coord agents: `tests/card-reconcile/surface.sh:190-222` (r1)
  requires `shell '*' deny` before its exceptions and both `edit '*' deny` and `subagent '*' deny`
  present, and computes the **effective** env verdict — a real write grant for the reconciler
  reddens r1 until re-pinned. `tests/agent-perms/surface.sh:2122` and
  `tests/agent-board-coord/rulesync-surface.sh:1968-1976` hold the `agent-board` shape/twin legs.
- `tests/services/dev-mcp-fleet.sh:1139` pins `action: dev*` rows (exactly 1) across the roster.
- The role × permission matrix prose lives in
  `.rulesync/skills/agents-sync/references/permissions.md` (+ `pipeline-overview.md`), mirrored to
  `.opencode/skills/…`; several suites cite `permissions.md`, so a grant row is a source+mirror+
  matrix change in one commit.
- Repo-wide config `.opencode/opencode.jsonc` carries `"edit","*" → "ask"` (so per-agent allow rows
  are the only way a run edits anything) and `"shell","*" → allow` with `">*"` ask; it is
  hand-managed and is **not** the place for a per-agent path grant.

## 8. rulesync in this repo

- Binary: `/home/coder/.nvm/versions/node/v26.5.0/bin/rulesync` (**on PATH, not `npx`**, not a
  `package.json` script — `package.json` holds only `@types/node` + `typescript`).
  `rulesync --version` → **37.0.0**.
- Baseline: `rulesync generate --check` → `✓ All files are up to date.` (exit 0). Any source edit
  under `.rulesync/` reddens this until `rulesync generate` runs; the repo law is
  "commit sources and generated files together".
- `rulesync.jsonc`: `targets: ["opencode"]`, `features: ["rules","subagents","commands","skills"]`,
  `delete: true`, `gitignoreTargetsOnly: true`; MCP/permissions/hooks features deliberately OFF.
- What a boards-skill + subagent edit regenerates: `.opencode/skills/boards/SKILL.md`,
  `.opencode/agents/agent-*.md` (each edited source), and — only if `.rulesync/rules/overview.md`
  changes — the root `AGENTS.md`. Wave discipline: one regen per chunk (cf-124 lesson recorded in
  its plan: wave-1 chunks edit different sections of the same boards source, never parallelized).

## 9. Older generations (AD-196 scope 1 — applied history, stay put)

```
.agents/plans/2026/2026-10-dep-wekan-v12-upgrade/board-rules-v12.64.json            1199 B
.agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/board-rules-v12.65.json 1242 B   ← $V1 copy-source in t7
.agents/plans/2026/2026-11-cf-106-feat-coord-fixes/board-rules-v12.65-dense.json     1383 B
.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json 1749 B  ← current RULES_ARTIFACT pointer
.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/board-rules-v12.78-kickoff-merge.json 1672 B  ← the file AD-196 moves
```

All four named generations exist exactly where the card says (v12.64 has no `files/` sibling).
`v12.77-13item.json:22` carries `CuratedForest.com` **correct**; its Lifecycle/HITL are the
13-name mirror (lines 32, 37) — so once AD-192's realign lands, that file must remain readable as
history: `checklist-cutover` t7's `$V1` copy-source and the `V1` pre-Dense guard (:546-562) never
read it, but `cf96-lifecycle` and the docs cite it as a path (§11).

## 10. AD-194 relation

`grep -rn 'AD-194|cf-194'` over the tree hits **only this ticket's `STATE.json`** (:42 model-routing
ruling note, :51 zombie-row note). No permission change from AD-194 exists on this branch:
`agent-card-reconcile.md` still ends `edit '*' deny` / `subagent '*' deny` (:88-93) and
`action: bash` appears nowhere in `.rulesync/` — this config's verb is `shell` (every row in all
five files). So AD-196 scope 3 touches a surface AD-194 has **not** moved here; if AD-194 lands
first on `main`, rebase and re-read before implementing.

## 11. Gotchas and laws that bind

From prior tickets' friction/decision records (this folder has no `FRICTION.md` yet):

- `2026-10-dep-wekan-v12-upgrade`/`cf-96` law: **rule checklist extras are UI /
  Rules-Import-JSON only, never REST or MCP** — hence the engine's HUMAN-EXECUTED action shape
  (`provision-board.py:24-32, 302-315, 385-389`). AD-196 scope 4 must keep the file-vs-board
  boundary explicit, and `checklist-cutover` t6 (:459-467) actively reddens a provision-skill
  sentence that says an agent applies checklist changes.
- `cf-106` FRICTION :27-29 (both still open): non-vacuity controls must mutate the **engine's own
  payload**, never a hand-written dict; and t6's exact-string artifact pin means *every future
  generation must keep a history mention of the previous generation's filename* — so when the
  pointer moves, keep `board-rules-v12.77-13item.json` mentioned as applied history in the
  hand-managed provision skill and the boards cutover text, or the history-clause negatives
  (:445-457) and the readers lose their anchor.
- `cf-124` FRICTION :19: doc-era "v12.6x" names were stale against the real pin — the artifact
  name's version token is WeKan **chart** pin (12.77), while the live chart pin is now
  **wekan 12.99.0** (`services/home/prod/Chart.yaml:40`). A re-titled artifact should not inherit
  a version token that misrepresents the pin; say so in DECISIONS if the name is kept
  (`v12.78` is already historically load-bearing in the boards skill + 4 suites).
- **Suites outside the cards' Commands lines that this work reddens by design** — plan the test
  re-pins onto these, do not relax them:
  - `tests/cf96-lifecycle/surface.sh` t1 (:108-142 13-in-card-order), t3 (:188-204 HITL mirror),
    t6 (:266-377): tokens `("13","Lifecycle","Human in the Loop","board-rules-v12.77","backup",
    "createCard")` (:289), path regex `([.\w/-]*board-rules-v12\.77[\w.-]*\.json)` (:294) **and the
    folder assertion `if "/2026-11-cf-124-feat-checklist-locks-dependency/" not in m.group(1)`
    (:298)** — the strongest single blocker on the path move — plus its compliant-control fabricate
    at :346-364 and the artifact it follows on disk (:332-335).
  - `tests/agent-board-coord/rulesync-surface.sh` c11: :989-990 Lifecycle thirteen-in-one-passage
    window on the generated mirror, :991-992 the nothing-checked nine-stage default window,
    :995-996 the HITL thirteen mirror regex, and :1243-1244 `if len(rows) < 14: # 13 stage rows +
    header` on the Stage map table — a merged `Kickoff (rename + worktree)` stage row makes that
    12+1 and reddens it.
  - `tests/agent-board-coord/agents-md.sh` c9: :647-648 requires the 700-char `lifecycle` window in
    `AGENTS.md` and `.rulesync/rules/overview.md` to name `13-item` — i.e. `.rulesync/rules/overview.md:309-310`
    ("the 13-item checklist leads with the two gated stages `Session Rename` and `Worktree
    Creation`") moves and `AGENTS.md` regenerates from it.
  - `tests/wekan-board-provision/backfill.sh:163-164` (§3).
  - `tests/agent-perms/surface.sh` A21 + `tests/card-reconcile/surface.sh` r1 (§7).
- `helm` is at `~/.local/bin` — export `PATH=$HOME/.local/bin:$PATH` or the helm legs misreport
  (AGENTS.md tooling recipe). `helm lint services/home/prod` green / `helm template
  services/home/prod` red-without-deps is the pre-existing state (§6.2) — report it honestly in
  `commands_run`, do not "fix" it by vendoring dependencies or touching `Chart.lock`.
- Moving a tracked artifact = `git mv` (history matters here: the v12.78 file's single owner commit
  `2a21e4e92` is the provenance the boards Transition text cites).
- `.pipeline/` files and the run registry belong to the `card-runner` plugin; the scout saw none.
- The card's own Lifecycle checklist shows `Single Session, Pre Research, Post Research` while the
  live enabled rule sends `Single Session, Follow-up cards created, Human in the Loop` — i.e. the
  owner hand-edits card checklists; card content is not evidence of the rule generation
  (`CARD.yaml:132-158`, live rule read above). Consume the card's checks per the Stage map's
  Transition subsection, and never read a card's checklist as the spec.

## 12. Live read-only probes (evidence for §0.2)

- `dev-boards.get_rule(TNQJ2BrXenZovngTS, yQphoJdQWap3iWWRp)` → title
  "Std checklists + defaults (v12.78 · kickoff merged)", `enabled: false`, Services extras end
  `CurateForest.com`, Lifecycle 12, HITL 9.
- `dev-boards.get_rule(TNQJ2BrXenZovngTS, KXjnRdcYeYMyrHa6q)` → same title, `enabled: true`,
  Services extras end `CuratedForest.com`, Lifecycle 12, HITL 9, one checkItem
  `Model(s)`→`Qwen Dense`.
- `dev-boards.list_rules(TNQJ2BrXenZovngTS)` → 24 rules: 5 `Std checklists + defaults` createCard
  rules (4 disabled + the enabled `KXjnRdcYeYMyrHa6q`), 18 `Bucket: … — createCard/moveCard` label
  rules (all enabled), 1 enabled `Auto-label: cards moved into Research get the Research label`
  moveCard rule.

## 13. Measured validation baseline (this worktree, HEAD `5b968ceb7`, 2026-12-09)

Every suite was RUN read-only (`PATH=$HOME/.local/bin:$PATH` exported first). The suites this
ticket moves are **all green today** — so the pointer move and the vocabulary realign are
"re-pin without relaxing", never "flip a red to green":

| Command | Result |
|---|---|
| `bash tests/wekan-board-provision/surface.sh` | **PASS** (16 ok) |
| `bash tests/wekan-board-provision/checklist-cutover.sh` | **PASS** (11 ok) |
| `bash tests/wekan-board-provision/backfill.sh` | **PASS** (8 ok) |
| `bash tests/cf96-lifecycle/surface.sh` | **PASS** (7 ok) |
| `bash tests/card-reconcile/surface.sh` | **PASS** (r1-r6, 6 checks) |
| `bash tests/agent-board-coord/rulesync-surface.sh` | **FAIL c8** — `path outside the ticket's in-scope files: .agents/plans/2026/2026-12-cf-196-…/CARD-AD-192.yaml (base: HEAD)` |
| `bash tests/agent-board-coord/agents-md.sh` | **FAIL c7** — `path outside C04's in-scope set: …CARD-AD-192.yaml` (the admit-union does not yet name this ticket folder) |
| `bash tests/agent-perms/surface.sh` | **FAIL A11** — `.rulesync/subagents/agent-dev-pr.md violates the declared devpr git rows` |
| `helm lint services/home/prod` | **PASS** (exit 0, 1 INFO + the missing-dependencies WARNING) |
| `helm template services/home/prod` | **FAIL** (exit 1) — pre-existing: deps not vendored (`helm dependency build` needed, network); red BEFORE any change here |
| `rulesync generate --check` | **PASS** — `✓ All files are up to date.` |

Reading of those three reds:

- `rulesync-surface` c8 and `agents-md` c7 are **scope checkers against `HEAD`**: they reject any
  path outside their ticket's admitted set, and this ticket's untracked plan folder trips them. They
  are environmental for a worktree carrying a fresh ticket folder, not content drift — but the
  practical consequence for this ticket is real: **an agent-board-coord-family test visit must add
  this folder to those admit lists** (they enumerate admitted plan folders) if the ticket's files
  are to stop tripping them, or the reds stay and must be reported as pre-existing-scope reds, not
  caused by the change.
- `agent-perms` A11's `agent-dev-pr` git-row red is **pre-existing on this branch's HEAD** and
  unrelated to this ticket's five files; leave it alone (one-branch-one-concern) and carry it in the
  hand-back as a known red.
- The `docker build` gate is n/a (no container work in this ticket).
