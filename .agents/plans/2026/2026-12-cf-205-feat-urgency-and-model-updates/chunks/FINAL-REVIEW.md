# FINAL-REVIEW — whole-plan review, round 3 (post-C07 re-review)

reviewer: fresh agent-review session, 2026-12-12
scope: WHOLE plan vs the WHOLE diff `git diff 7dabf7a61...HEAD` (HEAD 61491ebd6, pushed;
PR #267 open, base main @ 7dabf7a61, head 61491ebd6, mergeable true — read back live via
readonly-forgejo). Trigger: C07 was a post-approval scope expansion (owner D-P32), so the
round-2 APPROVED (recorded in STATE `final_review`, whole-ticket base 7bf255875, pre-#264-merge
era) is re-earned against the merged main + C06 renames + C07 composed surface.

## VERDICT: **APPROVED**

The plan may be marked complete (`plan_status: complete`). No blockers, no majors.
Two minor bookkeeping items and two carried nits are listed below; none blocks.

---

## 1. Card ask served end-to-end (final state)

- **LiteLLM standardization (Task 1):** 18 role×difficulty alias rows per the re-spelled,
  owner-ruled matrix (D-P10 coord-hard `xhigh` typo ruling cited at the byte; D-P11 easy-cell
  re-spelling + omit-key defaults). Per-lane vocabularies guarded by the C01 arm. Base form
  wired as each role's DEFAULT doctrine-side (D-P5/D-P18; agent files stay model:-free —
  cf178-model-routes R1/R7 green, 13 ok). Latent `route:planning` 400 fixed (xhigh, verified
  in the render).
- **5-tier urgency (Task 2):** tier aliases complete for BOTH lanes (long-context
  {interactive,urgent,high,normal,low} reusing the frozen `route:urgent`/`route:low` bytes;
  the `-q435` five), rungs via `extra_body.priority`, defaults Normal / coord+`route:runner`
  High — all graded against the render.
- **Composed role×tier (D-P32):** 24 `route:<role>-<tier>` rows; minus-rows (`route:coord-high`,
  five `route:*-normal`) absent in all three surfaces; effort rides lane word (coord `high`,
  test/deploy/debug `xhigh`, dev/review OMIT); the accepted base-lane limit is stated in the
  plan, the chunk, the values.yaml block comment, and the doctrine grammar section.
- **Names per D-P29/D-P32 (graded live, 50/50 exact):** role rows `Coord`/`Coord easy`/`Coord hard`…,
  tier rows `Interactive`/`Urgent`/`High`/`Normal`/`Low` (the two same-tier lane rows share the
  picker name by ruling — lane told by the context column), composed rows `Coord [Urgent]` with
  the tier bracketed. Zero lane/model/effort/LiteLLM words in any name; zero variants on the
  10 legacy rows or any trio row.

## 2. Cross-surface consistency (independent graders, not suite re-runs)

- **values.yaml render vs chunks/C07.md SNAPSHOT:** 24/24 rows byte-exact (lane host, engine id,
  api_key/timeout/stream_timeout shape, `max_input_tokens` rung, `supports_reasoning`, effort
  present/OMIT, stamped priority incl. the explicit 0s). 18 role + 8 new tier + frozen
  `route:urgent`/`route:low`/`route:runner` all re-graded clean.
- **Catalog twins:** 50 cf-205 rows, `modelID==key` all, `limit.context` == rendered rung
  (524288 dev/review composed rows; 1048576 the 16 q435 composed rows), composed `variants`
  deep-equal to the role base per lane word set.
- **Doctrine (source + mirror):** all 50 cf-205 alias rows present EXACTLY ONCE each, all 24
  composed rows above the `route:dense-local` anchor (placement law, line 75), every row a RAW
  served id matching its rendered lane, `fail loud` + grammar-cell prose `tier N rung M`
  matching the rendered priority for all 24.
- **Census agreement everywhere:** render {69 rows = 9 lane-* + 60 route:*} == c5 arm truth
  {78 ids = 69 model_name + 9 compat} == plan §Role×tier era (45/36→69/60, 54→78).
- **D15 chain:** composed fallbacks are exactly the 8 dev×4 + review×4 long-context rows →
  `route:large-context`; no q435 composed row carries one; total 36 (17 pre-cf-205 + 8 + 3 + 8).

## 3. Grammar story coherence (`.rulesync/skills/pipeline-models/SKILL.md`)

The amendment is internally consistent post-C07: the urgency leg now carries BOTH spellings —
standalone tier rows (session model) and the composed `route:<role>-<tier>` rows (role+urgency
at base difficulty, D-P32) — with the minus-rows rationale, the NAMED accepted limit ("a client
variant changes effort, never lane", `dev-hard-urgent` walk-through), the `route:coord-urgent`
vs `route:urgent` collision sentence, and the 90-row rejection + `route:dev-hard-high` defect
class intact. C04 F-1's author-only reword and C05 F-2's explicit-0 parentheticals survived the
amendment (no contradiction with the chart's "0 is stamped, not omitted" comment); the ladder
table's `0 / 0` cells were correctly NOT touched (F-2 disposition: never the 0/0 cells).
M8-E205 five-tier + M8-NOTE design-note legs verified green (see §5 probe). boards/kickoff
carry none of it (M7 leak guard suites green).

## 4. Byte discipline of the whole diff

- 15 files: 4 ticket records + `.opencode/opencode.jsonc` + both pipeline-models SKILL surfaces +
  chart values/golden + 4 chart-test files + 3 suites. `services/`, `custom-values/`,
  `.agents/loops/`, `charts/radiance`, `charts/llama-swap`, `.forgejo/`, `Chart.yaml` versions:
  **zero bytes** (path list proves absence).
- Deletions audit: jsonc 32- == exactly the 26 admitted D-P29 legacy picker name lines + 6
  admitted C02/C03 header-comment lines (line-by-line read; no legacy-10 or trio name among
  them). SKILL.md 4- per surface == the grammar heading + intro + the two amended bullets, mirror
  deletions byte-identical. Test suites: only the documented era re-pins (c5 54/45/36→78/69/60,
  M8-A2/M9-B 26→50, `ROUTE_SUFFIXES` group + header, H6 T-3 admit + routed `{len(removed)}` print
  repair at surface.sh:620, TEST_SPEC era rows). values/golden/jsonc-composed: 0 deletions.
- **Golden matches values.yaml:** CAPTURE recipe re-run reproduces the committed golden byte-for-
  byte (sha256 `738b3e0d206bbf9d…`).
- `rulesync generate --check` no-op; commits carry the `Card: AD-205` trailer; `main` (7dabf7a61,
  local == origin) contains none of the ticket's commits.

## 5. Battery (all re-run fresh here, `PATH=$HOME/.local/bin:$PATH`)

| command | result |
|---|---|
| `helm lint charts/litellm` | PASS (icon INFO) |
| `helm template charts/litellm` | PASS (1282 lines) |
| canonical seat render | PASS (1895 lines) |
| `python3 -m pytest charts/litellm/tests -q` | **54 passed / 0 failed** (designed-red set empty) |
| `tests/litellm-catalog/surface.sh` | PASS 10 ok (c3 trio 27/9 untouched) |
| `tests/services/ai-router-contract.sh` | PASS 6 ok, c5 **{78,69,9,60,9}** + tooth |
| `tests/services/ai-router-trio.sh` | PASS 9 ok |
| `tests/pipeline-models/surface.sh` bare | PASS 9 ok |
| `… M9` | PASS (nine-trio ladder + 50-row era context intact) |
| `… M8` | red ONLY at M8-B (see below) |
| `tests/cf179-router-doctrine/surface.sh` | PASS 5 ok (c3 raw ids, c4 loops frozen) |
| `tests/cf178-model-routes/surface.sh` | PASS 13 ok |
| `tests/cf178-hop/surface.sh` | PASS 16 ok (H6: 26+6 admitted, 0 unadmitted) |
| `tests/standalone-agents/surface.sh` | PASS 12 ok |
| `tests/openchamber-project/surface.sh` | PASS 4 ok |
| `tests/kickoff-branch/surface.sh` | PASS 7 ok (m6 anchors) |
| scope trio @ `CHUNK_BASE=7dabf7a61` | agents-md **14 ok PASS** (c7 green); gate **t14 green**, red only **t17** (pre-existing, suite header self-declares); rulesync-surface **c7+c8 green**, red only **c26** (pre-existing) |
| stray `llama-swap.tar.gz` | sha `c9b3083552…036f` held aside before the trio, restored after, **sha re-verified identical both passes** |
| `npx rulesync generate --check` | "All files are up to date" |
| `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable** (171 files) |

**M8-B disposition (verified once, not graded, per launch):** reproduced the leg's own window
algorithm at four refs — the 3200-char needle window is byte-identical (sha `92158e24794a03c7`)
at `7dabf7a61`, `62c343a17` (pre-C07 tip), `1321fe95a`, `61491ebd6`, and it lacks `200000` already
at main's AD-197 base. The C07/C06 bytes moved nothing; the re-pin is the owner's recorded C04-era
follow-up named in the leg's own comment. To prove "fails ONLY at M8-B", a throwaway harness copy
in /tmp (repo files untouched) disabled just that one assert: every other M8 leg — A/A2 (50-row era),
C, C15, D, E, **E205 (five-tier class table)**, **NOTE (design note)** — passed (7 ok, PASS).
Pre-existing documented reds t17/c26/y1 unchanged in disposition (y1 per C05/C07 reviews; the
dispatcher files are absent from the whole-ticket path set).

## 6. STATE / DECISIONS honesty

Handoffs match the git ledger exactly: C07 dev `1321fe95a` numstat {341+/0-, 275+/0-, 320+/0-,
28+/4- ×2} == STATE claim; test wave + records == `61491ebd6`; origin == HEAD; PR #267 read back
open/mergeable at head `61491ebd6`. Rulings D-P29/D-P30/D-P32 each have their landed bytes.
No unresolved NEEDS_INFO anywhere (D-P20→closed by D-P23; STATE `blocked: []`; deferred rows are
all owner legs: T1 flip, loop runner row, clamp pin on the C07-12 receipt, probes P1–P6, tarball
cleanup).

## Findings

**minor (bookkeeping, coord's flip-to-complete leg — not a code defect):**
1. `chunks/C06.md` was never created — C06's spec/ACs/review record lives in STATE.json
   (`chunks.C06.spec`/`handoffs`) and DECISIONS D-P29/D-P30, but the folder convention is one
   chunk file per chunk and the plan's chunk table lists C06. Backfill a slim chunk file (spec +
   verdict, copied from STATE) in the flip-to-complete commit, or mark the STATE-home an explicit
   sanctioned exception in DECISIONS.
2. STATE `landing.pr_head` = `6a7fabf4c…` and the reopener row's "head 6a7fabf4c" are stale as
   live pointers (actual PR head `61491ebd6`, verified). Refresh them — together with the round-3
   entry under `final_review` — in the same commit that flips `plan_status: complete`.

**nit (carried, no action):**
- `tests/cf178-hop/surface.sh:599` T-3 comment says "Bounded to the legacy cf-205 picker grammar";
  the pattern's reach is that grammar repo-wide (26 cf-205 + the 10 legacy rows). This ticket fired
  exactly 26+6, 0 unadmitted (graded). Wording nit only — C07 review carried it.
- `charts/litellm/tests/TEST_SPEC.md:881,889` "26" — dated C02-era act record; current figures live
  in §5ter-C07. No action.

## Conventions / safety sweep

No secrets (api_key: none throughout; c5 secret-shape arm green). Nothing advanced or pushed main;
merge, ArgoCD sync, loop runner-row move, T1 and the live probes stay owner-owned (D-P16/D-P28/
D-P30). No hand version bumps (`charts/litellm/Chart.yaml` untouched — the build lane owns the
stamp). The alias surface remains provisioned-inert until T1 (baseURL still llama-swap) — the
doctrine says so where it matters (dated provision note + grammar section, mutually consistent).

**Bottom line:** the ticket delivers the card's ask in its final, owner-ruled shape — 6 roles ×
{base,easy,hard} + 5 tiers × 2 lanes + 24 composed role×tier rows, rungs via `extra_body.priority`,
effort via lane-word variants, picker names exactly per D-P29/D-P32 — with every surface consistent,
every shipped guard green, and the whole diff byte-disciplined. **APPROVED.**

---

# FINAL-REVIEW — whole-plan review, ROUND 4 (post-third-reopen re-review: waves C08–C11)

reviewer: fresh agent-review session, 2026-12-13 (round 4; the round-1–3 dossier above stands untouched)
scope: the WHOLE C08–C11 diff `git diff 2de6280fe...HEAD` (26 files, 4292+/1392−) against owner law
D-P34 + D-P35 (governing) with D-P36 for the one dashboards byte, and the history rows D-P29/D-P32 for
the survivors. Trigger: the 3rd reopen (D-P34) restructured the whole surface after round 3 approved
the pre-reopen plan (C01–C07, landed on main at `2de6280fe` via #264/#267). Base `2de6280fe` (main tip
at wave start, C01–C07 inside it), HEAD `122407190` (waves + all four chunk-close records; the launch
brief's `7549fcc95` + the uncommitted C11-close record committed as `122407190`). Working tree clean
bar the known stray `llama-swap.tar.gz` (held aside + restored bit-identical for the scope trio,
sha256 `c9b3083552ce9da8…46036f` verified at both ends). origin/`cf-205-…` == HEAD; branch 0 behind
main. Every byte below was re-derived by this reviewer from a fresh render / fresh parse, never from
suite trust.

## VERDICT: **APPROVED**

The plan may flip `plan_status: complete` and the successor PR may be minted. No blockers, no majors.
Five minors (three bookkeeping, two out-of-ticket prose) and four nits; none blocks. The owner owes the
PIPE BOOT PROBE before the sync of this chart build (§8).

---

## 1. The owner grammar end-state, three ways (D-P34/D-P35) — EXACT

**Render** (`helm template litellm charts/litellm` + the canonical `--set` sextet, parsed independently):
`model_list` = 79 rows, names unique = **9 pipe lanes + exactly 70 route rows**, zero other rows, zero
`lane-*`/`route:large-context` strings anywhere in the config JSON. The nine lane names byte-equal the
D-P35 table (`lane:flash`, `lane:flash|tp1`, `lane:flash|i4r`, `lane:27b`, `lane:27b|tp2`, `lane:27b|i4r`,
`lane:524k`, `lane:1m`, `lane:tp2-262k`); `model_group_alias` = 9 keys == the raw served ids byte-unchanged,
all nine values == the new names, every value resolving inside `model_list`.

**Grammar law, re-derived row by row (not suite-read):** route keys == the 10×7 cross of
{coord, explore, research, plan, test, code, dev, review, deploy, debug} × {"", -low, -high, -urgent,
-interactive, -hard, -easy} — set-equal, zero extras, zero missing; no `*-normal` substring anywhere;
no 3-segment (difficulty×urgency) name. Lane law: 40 long-context rows (all 524288) + 30 q435 rows (all
1048576); every `-easy` on q435, every `-hard` on long-context, every tier row on its role's BASE lane
(0 violations). Rung VALUE law: 0 violations (interactive/urgent/high = lane top 3 lc / 2 q435; low = 0).
**Stamps: 43 rows** = 40 tier rows + the coord lineage {base 2, easy 2, hard 3} — exactly the
`stamp_allowed()` rule (`airouter_testlib`-independent re-implementation agrees, 0 divergences);
`route:coord` = 2 (the D-P34 intake ruling) and no other base/difficulty row stamped (27 unstamped).
Per-lane effort words all legal ({low,medium,xhigh} lc / {low,high,xhigh} q435), the OMIT group exactly
the 16 code/dev/review base+tier legs + `review-easy` (D-P11 idiom preserved).
**Keep/ledger:** vs the parent blob the 44 kept route rows are `dict`-identical (44/44), including the
three folded bases `route:research`/`route:explore`/`route:code` (zero bytes for base status); 26 added;
the 16 retired keys absent from `model_list` AND from the fallback map in both positions (they survive in
values.yaml only inside five dated provenance comments — `values.yaml:787,1093,1275` etc.).
`route:plan` carries the retired `route:planning` bytes (lc/`xhigh`) with the key as the only delta;
`route:plan-hard` is byte-identical to its base except the key (D-P35's intentional addressable name);
`route:coord-high` = q435/`high`/2 mirroring `route:coord-urgent`.

**Catalog** (`.opencode/opencode.jsonc`, comment-stripped strict JSON): **exactly 70 route picks**, key
order == the owner law exactly (roles in owner order × base,[Low],[High],[Urgent],[Interactive],Hard,Easy),
block contiguous at the `gpu-ai` map head (keys 0–69), every `name` byte-equal
`"<Role>"`/`"<Role> [Tier]"`/`"<Role> Hard"`/`"<Role> Easy"`, `modelID == key` on all 70,
`limit.context` == that alias's rendered `max_input_tokens` on all 70 (524288/1048576 split 40/30),
`variants` == the lane word set + `off` with `body.reasoning_effort == id` on all 70 twins (folded bases
included); banned-word audit over all 70 names returns only the sanctioned bracket word `High`;
zero `variants` on any raw pick. **Raw 110 frozen:** the 110 non-route picks are key-order-identical and
value-identical to `2de6280fe` (deep-compare, 110/110), the 27-row `body.priority` trio census and 24
`:caption`/`:tags` rows inside it, `whisper-large-v3` present, and the runner served literal
`qwen3.8-flash-next-radiance-long-context` still a pick (D-P35 Q3 keep).
**Catalog byte discipline:** 254 removed lines = 200 route-block-shaped + 54 `//` comment-provenance,
ZERO unclassified; 394 added lines ZERO unclassified — nothing outside the cf-205 block moved.

**Doctrine** (`.rulesync/skills/pipeline-models/SKILL.md` + regen mirror): live alias table == **70 rows**,
opens `route:coord`, `(hosted)` row stays the ceiling with all 70 strictly above it, every target a RAW
served id equal to its rendered lane engine (0 mismatches), in the owner's role order; each row's
`grammar \`<key>\`` cell carries the lane word, the effort word (or the lane-default wording for the 16
OMIT rows) and the rung number — all 70 cells re-graded against the render with **zero problems**.
Retirement ledger == 16 dated `2026-12-13, D-P34` rows set-equal to `ROUTE_RETIRED_CF205_V3`, plus the
untouched `route:fn` (2026-12-07) precedent; the `route:runner` row keeps the D17 effective-at-transition
law + the recorded `route:coord` successor recommendation. Lane-law section: the 9-row pipe table's names
AND served windows byte-match the render 9/9, and its chain prose re-derives exactly onto the rendered
`context_window_fallbacks`. Class-lane table: the section diff vs base is ONE appended dated addendum
sentence — table rows, intervals, q27 ledger ids, polarity sentences byte-identical. Source/mirror: alias
table + lane-law section byte-equal; `npx rulesync generate --check` → "All files are up to date".
**Doctrine-vs-bytes verdict: no claim in the grammar/lane/retirement sections contradicts the bytes.**

## 2. D15 chain end state — EXACT

48 entries, independently re-derived from the rung VALUE law (not the SNAPSHOT): 7×262144 providers
(six 262k lane rows + `lane:tp2-262k`; `route:dense-local` gone with its entry) → `[lane:524k]`;
41×524288 providers (`lane:524k` + the 40 long-context route rows) → `[lane:1m]`; zero 1048576 sources
(`lane:1m` is terminal). Key set AND values equal my derivation (mismatches/missing/extra all empty);
every target names a live `model_list` entry; targets are only `lane:524k`/`lane:1m`;
`route:large-context` is absent from the whole render (retired last, zero references proven, C08→C09 order
honoured). Chain-era delta vs parent: 36 → 48 (+21 grammar sources, −9 retired sources), matching the
chunk's own arithmetic.

## 3. Owner-directive literal fidelity (the suites cannot grade this)

- **"capitalize the words and put the urgency in [Low|High|Urgent|Interactive]"** — graded against all 70
  landed names: role word capitalized, urgency words capitalized INSIDE square brackets for exactly the
  four urgency variants, difficulty spelled plain (`Coord Hard`/`Coord Easy`) per the D-P34 scheme, base
  plain (`Coord`). 70/70 exact. No lane/model/effort/LiteLLM word in any name.
- **The lane format string `lane:flash|27b|35b-tp1|tp2-262k|524k|1m`** — every token consumed except
  `35b-tp1`, which the owner's own Q1 answer killed (`lane:1m` names the q435-TP1 lane, D-P35: "the
  `35b-tp1` alternative is dead"); the `|` is used as the hop-qualifier separator for the parked siblings
  (`lane:flash|tp1`, `lane:27b|i4r`). Pipe-qualified form = the owner's "LANES = pipe form" ruling.
- **Owner order / variant order** — graded literally in the catalog key order (§1) and in the doctrine
  table order (§1); `stamp scope`, `coord base 2`, the four-tiers-per-role uniformity and the
  no-`-normal` rule all trace to D-P34's numbered directives, and the 26-add/16-retire/44-keep split
  traces to directive 3 exactly.

## 4. Cross-surface consistency (ledgers the eras share)

`airouter_testlib.ROUTE_RETIRED_CF205_V3` (16) == doctrine dated retirement rows (16, +`route:fn`)
== H6 `d34_era.V3_RETIRED` (16) — symmetric difference empty; no retired key survives as a catalog key,
a `model_list` row or a chain entry. `stamp_allowed()` rule == the 43 stamped render rows == the doctrine
rung cells (three-way agreement, 0 divergences). Census agreement re-derived by this reviewer: render
{79 rows = 9 lanes + 70 routes} + 9 compat aliases = **88 ids**, window census 7/41/31 == contract c5's
checked `{total 88, rows 79, lanes 9, routes 70, aliases 9}`. Golden == CAPTURE (fresh
`safe_dump(cfg, sort_keys=True)` byte-identical, sha256 `2dabfca8a1064866…`, matching the C09 record).

## 5. Battery — all run FRESH here (`PATH=$HOME/.local/bin:$PATH`)

| command | result |
|---|---|
| `helm lint charts/litellm` | PASS (icon INFO only) |
| `helm template charts/litellm` · canonical seat render | PASS (1436 / 1895 lines) |
| `python3 -m pytest charts/litellm/tests -q` | **59 passed / 0 failed** (designed-red set EMPTY) |
| `… -k trio_parity` (chart==catalog==doctrine) | PASS standalone |
| `tests/litellm-catalog/surface.sh` | PASS 9 ok, **`c1-ok 70 rows`**, c2 all-70 rung cross-check + tooth, c3 27/9 |
| `tests/services/ai-router-contract.sh` | PASS 6 ok, c5 **{88,79,9,70,9}** + stale-census tooth; `checklist` prints |
| `tests/services/ai-router-trio.sh` | PASS 9 ok |
| `tests/services/litellm-dashboards.sh` | PASS 5 ok |
| `tests/pipeline-models/surface.sh` bare | PASS 9 ok |
| `… m9` | PASS (nine-trio ladder + the C10 70-pick era) |
| `… m8` | red ONLY at **M8-B** (pre-existing, see below); E205 + **E205B** + NOTE verified through the shipped extract-run disposition (one assert neutralized in a /tmp copy): **12 ok PASS**, cf205 class-table 4/4 teeth + tier-address 5/5 teeth biting on source AND mirror |
| `tests/cf179-router-doctrine/surface.sh` | PASS 5 ok (c3 reads the dated runner retirement row; c4 loops frozen) |
| `tests/cf178-model-routes/surface.sh` | PASS 13 ok (R1/R7 model:-free agents; R2 `order-ok`) |
| `tests/cf178-vocabulary/surface.sh` · `tests/legacy-agent-routes/surface.sh` | PASS 12 ok · 7 ok |
| `tests/cf178-hop/surface.sh` bare AND `CHUNK_BASE=2de6280fe` | PASS 17 ok each; `d34-teeth-ok` always-run; ledger = 394+/254− with the named-16 removals admitted and raw 110 proven equal |
| `tests/kickoff-branch/surface.sh` · `tests/standalone-agents/surface.sh` · `tests/openchamber-project/surface.sh` | PASS 7 · 12 · 4 ok |
| scope trio `CHUNK_BASE=2de6280fe` (tarball held+restored) | agents-md **14 ok**, rulesync-surface **27 ok** (c8 dashboards admit exact-path, neighbours probed OUT), gate **t17-only** |
| `npx rulesync generate --check` | "All files are up to date" |
| `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable** (171 files) |

**Pre-existing reds, re-proven here, unchanged in disposition:** (a) M8-B — the `.opencode/opencode.jsonc`
3200-char radiance commentary window already lacked `200000` at `2de6280fe`, `30e21c432`, `95148f347` and
HEAD (this reviewer's own window replay at all four refs), the mover being main's AD-197; the ticket
touches zero `charts/radiance`/`charts/llama-swap`/gpu-seat bytes (path-scoped diff empty). (b) gate t17 —
`agent-coord-pr.md` empty diff vs base + the SHELL13 literal family (main-line drift); the wave touches
zero `.rulesync/subagents` bytes. (c) provider-loops t6 / coord-inwork i5 — NOT re-run by this reviewer;
carried on the C05/C07/C11 records' dispositions (t6 names `charts/okd/Chart.yaml`, main-line bytes with
zero commits in `2de6280fe..HEAD`; i5's verdict is base-carried, the template sha-identical at base and
HEAD). The `c2 teeth` planning-row skip is the pre-authored inert half — the shipped q435-rung tooth fired
in my run.

## 6. Byte discipline and scope

`git diff --name-only 2de6280fe..HEAD` = 26 files, all attributable to C08–C11 or the ticket's own records:
the chart (6: `values.yaml`, the golden, `airouter_testlib.py`, `test_alias_surface.py`,
`test_fallback_chain.py`, `charts/litellm/tests/TEST_SPEC.md`), the catalog (1), the two doctrine surfaces
(source + regen mirror), the D-P36 dashboards file (**one line, inside the `chain_view` panel
`description` only**, all 16 `expr`s untouched, the new text re-derived onto
`262k→lane:524k / 524k→lane:1m`), nine suite files (8 `surface.sh`/`sh` scripts +
`tests/pipeline-models/TEST_SPEC.md`) and the 7 ticket records (plan, STATE, DECISIONS, chunks C08–C11). **ZERO bytes** in `charts/litellm/Chart.yaml` (no hand version bump), `.agents/loops/`,
`services/gpu*/`, `custom-values/`, `containers/`, `.forgejo/`, `.rulesync/subagents/`, `charts/radiance`,
`charts/llama-swap`. Golden re-capture byte-identical (§4). No secret values (`api_key: none` throughout;
catalog c5 secret-shape arm green). Nothing advanced or pushed `main` (`origin/main` == `2de6280fe`, an
ancestor of HEAD). Trailer audit over `2de6280fe..HEAD` (16 commits): every commit carries
`Card: AD-205 cf-205-feat-urgency-and-model-updates` except `2e51652ba`, the `main`-sync merge commit,
which carries no ticket bytes of its own (the same disposition as the round-3 era's `749c4d8ac`).

## 7. Records honesty (STATE / DECISIONS / FRICTION)

All 11 chunk rows `done`, `plan_status: approved`, each wave's `handoffs` naming the dev/test/review
sessions + commits + verdicts; the shas quoted (C08 `7c8e94f6a`/`a0079563c`, C09 `cad821a1d`/`bf1287ab8`/
`a821d9d4b`, C10 `95148f347`/`8fa3a6a25`, C11 `c043b9043`/`7549fcc95`, closes `11291d8df`/`2d0b08dff`/
`c61f6b129`/`122407190`) all exist with the claimed stats (numstat spot-read: C08 62+/62− + 86+/63−,
C09 328+/174− + 415+/228− + 1/1, C10 394+/254−, C11 122+/73− ×2). DECISIONS carries every mid-wave
ruling: **D-P34** (six directives), **D-P35** (Q1/Q2/Q3 settled + the #267-merged/PR-consumed fact),
**D-P36** (the dashboards byte into C09 scope); the D15 chain, mirror-pattern and raw-keep rulings are
each cited where the bytes moved. `blocked: []`; no unresolved `NEEDS_INFO`; the deferred list is all
owner legs.

## 8. What the OWNER must do next

1. **PIPE BOOT PROBE gates the sync** (the waves' one LOUD, deliberate deferral, D-P34/Q1 + D-P35):
   sync the rendered config to `gpu-litellm`, confirm pod Ready + `GET /v1/models` lists the NINE pipe
   names + one synthetic request naming `lane:524k`. If LiteLLM refuses `|` in `model_name`, the ruled
   fallback is the **hyphen-qualifier form as a one-token sweep** (`lane:flash-tp1`, `lane:1m` unchanged)
   across `values.yaml` + the testlib SNAPSHOT + the doctrine lane table — no third style. Until that
   receipt, the alias surface stays **provisioned-inert** (D-P16): no client reaches `route:*` today, the
   gpu-ai endpoint still rides llama-swap.
2. **Merge + sync are owner-owned**, and the **successor PR** is owed: #267 is merged/consumed (D-P35),
   so mint a fresh PR for `cf-205-feat-urgency-and-model-updates` @ `122407190` (already pushed, 0 behind
   main). The chart lane bumps itself on the main fan — no hand bump.
3. **T1 legs UNCHANGED** (unchanged by these waves): endpoint flip to `ai-router`, clients to `route:*`,
   the 8 `body.priority` trios deleted LAST, the 110 raw picks removed only at T1 (the thrice-routed
   standing ask), the loop runner literal moved per D17 with `route:coord` recorded as the successor,
   scheduler toggle/fingerprint owner-owned. Still owed: `/server_info` vocabulary+default receipts
   (closes the `reasoning_effort_levels` clamp deferral, D-P19) and probes P1–P6.
4. **Option B ladder** stays declined-for-this-run (D-P12); strict 5-way ordering needs a fresh ruling.
5. Stray `llama-swap.tar.gz` at the repo root: owner cleanup (no agent `rm` grant).

## Findings

**Minor — bookkeeping, coord's flip-to-complete leg (no code bytes):**
1. `STATE.json:23` `current_wave: 8` is stale against waves 9–11 done, and `final_review` has no
   `round4` entry; refresh `round4` + `verdict: "APPROVED (round 4, post-third-reopen)"` + `plan_status:
   complete` + `updated_at`, and point `landing` at the new PR (§8.2) in the flip commit.
2. `STATE.json` chunks C08–C11 carry the session ids/commits only inside `handoffs` prose — C01–C07 rows
   also carry the structured `dev_session`/`dev_commit`(+`dev_commits`)/`review_session` keys (C07 started
   the drift, the reopen waves continued it). Restore the structured keys for the four wave rows so the
   machine ledger stays machine-readable.
3. `FRICTION.md` still ends at 2026-12-11. The reopen waves re-derived known workarounds that belong in
   the log so the next run does not: the scope trio needs the stray tarball held aside + restored (sha
   re-verified both ends), `M8` is only gradeable through the extract-run disposition (one assert
   neutralized in a /tmp copy), and a stale LOCAL `main` ref mis-briefed the C08 fork point — the truth is
   `origin/main` (`2de6280fe`), always resolve `CHUNK_BASE` against the remote ref.

**Minor — out-of-ticket prose drift, owner batch round (NOT a C08–C11 byte defect; both surfaces are
explicitly outside directive 6's scope and are pinned by shipped needles):**
4. `.rulesync/skills/pipeline-kickoff/SKILL.md:26` and `.rulesync/skills/boards/SKILL.md:401,403` (both
   mirrors included) still resolve the picker combinations through `route:flash-local` / `route:dense-local`
   — aliases D-P34 retired with dated dispositions ("Flash+Local IS the fleet-default long-context lane",
   "no route in the 70-row grammar — explicit raw-trio request only"). They cannot be re-pointed inside
   this ticket: `tests/pipeline-models/surface.sh:537` (M2) and `:759,761` (M5) window-needle those exact
   strings, and chunks/C11.md's own scope guard forbids editing the two skills (the NEEDS_INFO branch was
   correctly not fired). Required outcome: a follow-up ruling/chunk that re-points the two combination
   bullets to the D-P34 dispositions and re-pins those two needles in one commit.
5. `tests/services/ai-router-contract.sh:26` and `:380` (the printed T1 owner-legs list) still name
   `gpu-ai/route:runner` as the loop row's T1 target, while the doctrine's retirement row now records
   `route:coord` as the successor (the cf-179 transition-contract note `.agents/notes/2026-12-10-…:77,275`
   says the same). Each half is dated to D17 and the doctrine row owns the current law, so no surface
   lies — but at T1 the two answers differ. Required outcome: the owner settles the runner successor at
   the transition round and the checklist + contract note re-cite it in one dated edit (both are
   owner/test-lane prose, ungraded by any needle).

**Nits (no action requested):** (a) `charts/litellm/tests/TEST_SPEC.md:907,984` still print the
`69 rows = 9 lane + 60 route:*` figures inside dated act prose — correct as history, and §5ter carries
the current 79/70/88; (b) `tests/litellm-catalog/surface.sh:322`'s skip text names the retired `planning`
row as the plant source (the shipped q435 tooth is the live half); (c) the six-vs-seven 262k-lane
parenthetical carried since the C08 review — the governing rung-VALUE law (seven) is what landed and what
the chain grades; (d) the Favorited-models inventory (`SKILL.md:242-254`) carries no
`qwen4-35b-radiance` row even though 30 grammar rows and `lane:1m` ride that lane — the gap is
byte-pre-existing (0 q435 rows in the section at `2de6280fe` too, and C11 deleted none), directive 6 never
asked for the row, and the new lane-law section now documents the lane's pack/window/hop, so doctrine
describes the lane where a lane-seeker looks; recorded so a later inventory pass can add the row.

## Conventions / safety sweep

No secrets; no hand version bumps; no `kubectl`; nothing advanced `main`; loops byte-frozen; the
five-tier class-lane Priority cut survives intact with only the dated addressing addendum; the design note
untouched (M8-NOTE green); the board `Priority` semantics and the boards/kickoff skills untouched (M7 leak
guard). The alias surface remains author-only until T1, and doctrine, chunk records and the catalog header
comment all say so consistently.

**Bottom line (round 4):** the 3rd-reopen restructure is delivered exactly as the owner ruled it —
9 `lane:<name>` pipe rows with every hop kept and every backend byte-untouched, the 70-row route grammar
(44 kept byte-identical + 26 matrix-exact adds + 16 dated retirements), the D15 chain re-targeted by VALUE
onto `lane:524k`/`lane:1m` terminal, a 70-pick owner-ordered catalog with the raw 110 frozen, and doctrine
that matches the bytes it describes — with the whole battery green fresh, the pre-existing reds unchanged
in disposition, and the diff byte-disciplined. **APPROVED.**

---

# FINAL-REVIEW — whole-plan review, ROUND 5 (post-4th-reopen re-review: waves C12–C14 + the cf-255 main tail)

reviewer: fresh agent-review session, 2026-12-13 (round 5; rounds 1–4 above stand byte-untouched)
scope: the WHOLE 4th-reopen diff `git diff 2de6280fe...HEAD` — 68 files, 11118+/1874−, 64 commits —
HEAD `7a8142751`, fork point `origin/main fa69a2db9` (branch 60 ahead / 0 behind, verified), the
cf-255 Swift pair + the three release-lane bumps carried inside the tail as the **accepted foreign
side**. Governing law: owner rulings **D-P38..D-P45 read IN FULL** (the literal words are law), the
plan's §Lane grammar law + §Third-reopen restructure + §4th-reopen flags, `chunks/C12.md`/`C13.md`/
`C14.md` incl. all three round-1 approvals. Working tree clean bar the known stray `llama-swap.tar.gz`
(held aside + restored bit-identical for the scope trio — sha256 `c9b3083552ce9da8…46036f` verified at
BOTH ends). Every byte below was re-derived by this reviewer from a fresh `helm template` + a fresh
YAML/JSONC parse of my own; **no testlib anywhere in the grading.**

## VERDICT: **APPROVED**

`plan_status` may flip `complete` and PR #273 may be finalised (body → the C08–C14 full tail). No
blockers, no majors. Four minors (all prose/bookkeeping, none graded by any leg) + three nits.
The owner owes: the two FIRST-BOOT receipts + ArgoCD sync + the merge leg (§8). The C08-era PIPE BOOT
PROBE stays **mooted by supersession** (D-P38) — an optional receipt, never a gate.

## 1. Final render truth — own helm render + own parse, EXACT

Fresh `helm template litellm charts/litellm` with the canonical `--set` sextet, parsed by me:
`model_list` = **81 rows = exactly 11 `lane:*` + exactly 70 `route:*`, zero other rows**;
`router_settings.model_group_alias` = **11 entries**; total exposed ids = **92** — my own render
confirms the contract's **c5 {92, 81, 11, 70, 11}** independently.

- **The 11 lane names, byte-exact and in table order:** `lane:flash-tp2-262k`, `lane:flash-tp1-524k`,
  `lane:flash-i4r-tp2-262k`, `lane:27b-tp1-262k`, `lane:27b-tp2-262k`, `lane:27b-i4r-tp2-262k`,
  `lane:flash-tp2-524k`, `lane:35b-tp1-1m`, `lane:35b-tp2-1m`, `lane:swift-tp1-1m`, `lane:swift-tp2-1m`.
  A grammar regex `^lane:(flash|27b|35b|swift)(-i4r)?-(tp1|tp2)-(262k|524k|1m)$` passes 11/11. ZERO old
  spellings anywhere in `values.yaml` or the golden (grep counts: `lane:flash|` 0, `lane:27b|` 0,
  `lane:524k` 0, `lane:1m` 0, `lane:tp2-262k` 0, `lane-swift` 0 — even the comments spell only finals;
  the `model|tp|ctx` citation names the VOCABULARY, not a name, exactly as D-P38 re-read it).
- **Serving-data cross-grade (my own parse of `services/gpu/prod/values.yaml`, all 11 lane subtrees):**
  every lane row's engine == that release's `RADIANCE_SERVED_ID`, host == `gpu-<release>`, rung ==
  `RADIANCE_MAX_MODEL_LEN`, and the **name's tp/window slots == the authored `RADIANCE_TP` / LEN** on
  11/11. The four rulings' shapes verified at the byte: **flash-tp1** `TP=1 524288 yarn:2 i8
  W7900×1`; **q435-tp2** `TP=2 1048576, NO rope byte, i4r, r9700×2` (native, D-P39 both faces);
  **swift pair** both `1048576`, TP1 W7900 / TP2 r9700; **long-context** `TP=2 524288 yarn:2 i4r`.
  **Rope authors = exactly TWO** (the fleet's second rope byte landed, D-P41).
- **`-i4r` collision-breaker law:** the word appears on exactly the two lanes whose (model,tp,window)
  tuple collides (`lane:flash-i4r-tp2-262k`, `lane:27b-i4r-tp2-262k`). The i4r-KV lanes with a unique
  tuple — `lane:flash-tp2-524k`, `lane:35b-tp1-1m`, `lane:35b-tp2-1m`, both swift legs — carry no word.
  The owner's "collision-breaker, not a decoration" sentence reproduces byte-exactly.
- **Alias map:** 11 keys == the raw served ids byte-unchanged AND key-order-stable; **all 11 values
  moved to the finals**; values-set == the rendered lane set; every value resolves inside `model_list`.
- **Boot census (tree truth, C14):** replicas == 1 on EXACTLY `radiance-flash-tp1` + `radiance-swift-tp2`;
  the other NINE at 0, `radiance-q435` + `radiance-long-context` included (evicted). Non-radiance rows
  unmoved (forgejo-runner-gpu 10). D-P44's two "scaled to 1" sentences grade EXACT.
- **Route census:** **40 rows** @ `hosted_vllm/qwen3.8-flash-next-radiance-tp1` @
  `gpu-radiance-flash-tp1…:8000/v1` + **30 rows** @ `hosted_vllm/swift-qwen4-35b-radiance-tp2` @
  `gpu-radiance-swift-tp2…:8000/v1`, **ZERO elsewhere** — no route row on the q435 TP1, long-context TP2
  or plain-flash engines (the vacated legs survive only as lane rows + alias keys, D-P42 "not omission").
  Flash-40 = {code,dev,explore,plan,research,review}×6 + coord/test/deploy/debug `-hard`; Swift-30 =
  {coord,test,deploy,debug}×6 + the six long-context-family `-easy` cells — D-P40/D-P42's engine-ride
  law, set-equal. Rungs 524288×40 + 1048576×30; effort words legal per pack ({low,medium,xhigh}+off /
  {low,high,xhigh}+off); **43 stamped rows** = 40 tier + coord lineage {base 2, easy 2, hard 3}, zero
  other stamps; no `-normal`, no 3-segment name, 70-row key law set-equal.
- **Chain:** **47 entries**, targets `lane:flash-tp2-524k` ×5 (exactly the five 262144-rung lanes) +
  `lane:35b-tp1-1m` ×42 (both 524k lanes + the 40 route rows); 1M rung entry-free; every target a live
  row; single-target only. My independent rung-VALUE re-derivation reproduces the map with **zero
  mismatches, zero missing, zero extra**.

**Owner sentences, each graded against those bytes:** vocabulary-not-literals ✓ (six tokens decompose
into model×tp×window); "both context and tp in every lane name" ✓ 11/11; `lane:1m` dead + pipes out +
hyphenated hops ✓; "35b-tp2 … 1m not 262k" ✓ (both faces); "swift tag, 2 backends (1M), agents
targetting 35b target swift" ✓; "not the tp1 backend, the tp2" ✓ (30/30 on the `-tp2` engine+host);
"flash agents … tp1 524k" ✓ (40/40); "scaled to 1" ×2 ✓; D-P43 terminal + raw trios ✓.

- **Catalog** (own comment-stripped JSONC parse): **186 rows = 70 route picks + 116 raw**; route keys
  **contiguous at the map head and in the owner's order exactly** (roles coord…debug × base,[Low],[High],
  [Urgent],[Interactive],Hard,Easy); every `name` byte-exact; `modelID == key` on 70/70;
  **`limit.context` == that alias's rendered rung on ALL 70** (40×524288 + 30×1048576); `variants` ==
  the lane word-set + `off` with `body.reasoning_effort == id` on all 70; a banned-word audit over all
  70 names returns ZERO. **Zero lane-name dependencies:** no raw pick carries a `lane:` string, no raw
  pick carries `variants`, and the route twins resolve on `route:` keys only. **Raw freeze:** the 116
  raw picks are key-order-identical and **deep-equal to the fork point `fa69a2db9`** (116/116), so every
  trio sits at its pre-ticket ruled figure — the C12-reconfigured lanes' trios stay at their **D-P43
  262144** (`qwen3.8-flash-next-radiance-tp1{,-urgent,-low}`, `qwen4-35b-radiance-tp2{,-urgent,-low}`),
  the cf-255 Swift trios at their native 1048576, the depth trio at 524288; the trio census reads
  11 trios / 33 live rows (36 `body.priority` row-lines with cf-255's three commented vLLM lines).
  `git diff fa69a2db9..HEAD -- .opencode/opencode.jsonc` = **ZERO** (the 394+/254− is the approved C10
  era inside the whole-ticket tail).

## 2. Doctrine == render, and the mirror is honest

`.rulesync/skills/pipeline-models/SKILL.md`: the lane-law table is **11 rows, names + rung cells
byte-matching my render 11/11**, count claims ("40 ride it" / "30 ride it" / "zero route rows")
matching my census; the alias table is **70 live rows in the owner's exact order**, every served-id cell
equal to its route row's rendered engine — **40 × `qwen3.8-flash-next-radiance-tp1` + 30 ×
`swift-qwen4-35b-radiance-tp2`, zero cells left naming the q435/long-context backends**; the rope
sentence names exactly the two authors, dated D-P41; the D-P43 sentence names the hop
`lane:flash-tp2-524k`, the terminal that **STAYS** `lane:35b-tp1-1m`, 47 = 5+42, multi-target refused
— all matching the bytes. Retirement ledger: **16 `2026-12-13, D-P34`-dated rows == the lib
`ROUTE_RETIRED_CF205_V3` (16) == H6 `d34_era.V3_RETIRED` (16)**, symmetric difference empty, plus the
untouched `route:fn` (2026-12-07) precedent; zero retired key survives in `model_list`, the chain, or
the catalog. **Source and mirror bodies are byte-equal** (263 lines each, modulo the rulesync
frontmatter fold) and `npx rulesync generate --check` → "All files are up to date".

## 3. Cross-era consistency — one truth across the shared ledgers (pairs I spot-crossed myself)

1. **roster note ⇄ tree:** all 11 claim-table rows' Claim/Replicas/Served-id cells re-derived against
   my own values parse — **zero mismatches** (flash-tp1 `1/1/…-tp1`, swift-tp2 `2/1/swift-…-tp2`,
   long-context `2/0`, q435 `1/0`), and both "the fleet boots TWO releases by default" sentences carry
   the dated D-P44 rider naming the NEW pair.
2. **relocation `p4` TABLE ⇄ tree:** 11 rows' tp/claim/replicas/ctx cells re-derived — **zero mismatches**;
   the two out-of-table pins (error string + ok-line) name the new pair with the D35/D46 chain as record.
3. **radiance test-era ⇄ tree:** `D29_DEFAULT_REPLICAS` (11 cells) and `LANES[*].resting` (9 entries)
   agree with the tree's replicas on every lane, booted set `{radiance-flash-tp1, radiance-swift-tp2}`
   identical both sides; `LANE_CONTEXT` in `receipt_gate.py` and `radiance_testlib.py` == each lane's
   authored `RADIANCE_MAX_MODEL_LEN` on 11/11 (524288 for flash-tp1, 1048576 for q435-tp2);
   `Q435_REPLICAS=0`, `SWIFT_TP2_REPLICAS=1`.
4. **lane ledgers ⇄ render:** `LANE_RENAME`'s 11 pairs (name, engine, host) resolve exactly onto my
   render; `LANE_BY_ENGINE` and `ROUTE_LEGS_CF205_C13` (flash-tp1 → 524288, swift-tp2 → 1048576) match
   the bytes; `LANE_NAME_HISTORY`'s 20 retired spellings contain no live name.
5. **`RAW_PICK_CENSUS = 116`** (H6 d34 ledger) == my own raw-pick count and == the fork-point truth
   (cf-255's six picks), the 110→116 era move documented rather than papered over.

## 4. Byte discipline of the three waves (own dict-diffs)

- **C12 dev `6e4d166d8`** — `services/gpu/prod/values.yaml` non-comment delta is **exactly** flash-tp1
  LEN `262144→524288` + the new `RADIANCE_ROPE_SCALING "yarn:2"` pair beside it (the :4138 shape) +
  q435-tp2 LEN `262144→1048576`; every other deleted line is a dated comment ADD; replicas untouched
  (D-P44 not peeked). Chart delta = the two lane rungs + the chain re-value only. Golden sha `05ca484d3e…`.
- **C13 dev `140a42480`** — 4 files; route rows: my per-row parent→head dict-diff says the changed-cell
  set is **`{model, api_base}` on 70/70** and nothing else (effort/stamp/rung/timeout/api_key/model_info
  byte-kept); lane rows: **only `model_name`** moved, engines/hosts/rungs dict-equal; alias keys +
  order unchanged with all 11 values moved; the parent's chain map with `LANE_RENAME` applied is
  **LIST- and CONTENT-identical** to the head map (47 → 47, literal move only); **catalog + services
  ZERO bytes**. Golden sha `6fb9cdc0126e…`.
- **C14 dev `e5495a004`** — 3 files; `services/gpu/prod/values.yaml` value delta is **exactly 4 replica
  bytes** (0→1, 1→0, 1→0, 0→1); all lane/hop subtrees otherwise dict-equal; dashboards delta = 1 JSON
  path (`panels[11].description`), re-graded by me against the rendered chain (5 named 262k sources ==
  the five real 262k lanes; 524k pair → terminal; 1M entry-free; the D-P44 rider's "both chain targets'
  pods resting" matches the tree).
- **Golden:** I re-ran the CAPTURE recipe twice into /tmp from my own helm invocation + own ConfigMap
  extraction — both reproductions sha `6fb9cdc0126e4ac9…` == the committed golden == the sha C13
  records. Never hand-edited; `git log -- golden` shows the bump only in C12-dev/C13-dev.
- **Scope:** branch-side `fa69a2db9..HEAD` = **49 files, 100 % ticket-shaped** (chart/golden/chart-tests,
  doctrine source+mirror, catalog, `services/gpu/prod`, the one dashboards file, nine suites, the roster
  note, the ticket's own records) — **zero** files outside it; `charts/*/Chart.yaml`, `.agents/loops/`,
  `custom-values/`, `containers/`, `.forgejo/`, `services/gpu-ai/` = **ZERO bytes branch-side**. The 19
  main-side-only files (the cf-255 plan folder ×10, the three release bumps, the two Swift peer
  evidence files, the llama-swap golden + testlib, `ai-router-trio.sh`, radiance `Chart.yaml` +
  `test_i4r_acceptance.py`) are the **accepted foreign side**, attributed exactly. DECISIONS/plan/STATE
  deltas are add-only where the law demands it (DECISIONS 0 deletions across the whole tail).
- **Trailers:** all 11 C12/C13/C14 commits (test + dev + close records) carry
  `Card: AD-205 cf-205-feat-urgency-and-model-updates`. The only trailer-less commits in
  `2de6280fe..HEAD` are the 3 release-lane bumps + `8a8a846b7` (cf-255's own merge) + the two `main`
  sync merges — no ticket bytes of their own (the same disposition as `749c4d8ac`/`2e51652ba` in
  rounds 3/4).

## 5. Battery — all run FRESH here (`export PATH=$HOME/.local/bin:$PATH`)

| command | result |
|---|---|
| `helm lint`/`helm template` × {litellm, radiance, llama-swap} · `helm template gpu services/gpu/prod --set …` | PASS (1456 / 1895-line renders) |
| `python3 -m pytest charts/litellm/tests -q` | **64 passed / 0 failed** (designed-red set EMPTY) |
| `python3 -m pytest charts/radiance/tests -q` | **15 failed / 482 passed** = the documented baseline exactly (12× retired-`.github` FileNotFoundError, 2× curl 8.23-vs-8.24 pin drift, 1× ServiceMonitor drift); ZERO wave-named |
| `python3 -m pytest charts/llama-swap/tests -q` | **3 failed / 527 passed / 9 skipped** = baseline |
| `tests/services/ai-router-contract.sh` (+ `checklist`) | PASS 6 ok, c5 **{92,81,11,70,11}** + BOTH plants live, c2 trio census 11 trios / 36 row-lines; checklist rc=0 |
| `tests/litellm-catalog/surface.sh` · `tests/services/ai-router-trio.sh` · `tests/services/litellm-dashboards.sh` | PASS 9 · 9 · 5 ok |
| `tests/pipeline-models/surface.sh` bare · `m9` | PASS 9 ok · PASS (eleven-trio ladder, ctx per row, D-P43/D-P44 posture legs) |
| `… m8` | red ONLY at **M8-B**; shipped extract-run disposition (one assert neutralised in a /tmp copy; repo script verified byte-identical after) → **12 ok PASS** |
| `tests/cf179-router-doctrine/surface.sh` · `tests/cf178-model-routes/surface.sh` · `tests/cf178-vocabulary/surface.sh` | PASS 5 · 13 · 12 ok |
| `tests/cf178-hop/surface.sh` (H6) | **PASS 17 ok at the DEFAULT base** (fork point `origin/main`) — healed state holds three eras on |
| `tests/legacy-agent-routes/surface.sh` · `tests/services/radiance-relocation.sh` · `tests/notes/radiance-roster.sh` | PASS 7 · 8 · 5 ok |
| `tests/standalone-agents/…` · `tests/openchamber-project/…` · `tests/kickoff-branch/…` | PASS 12 · 4 · 7 ok |
| agent-board-coord trio @ `CHUNK_BASE=fa69a2db9` (tarball held + restored) | agents-md **14 ok**, rulesync-surface **27 ok**, gate **t17-only** |
| `npx rulesync generate --check` | "All files are up to date" |
| `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable** (171 files) |

**Pre-existing reds re-proven here, dispositions unchanged:** (a) **M8-B** — I replayed the leg's own
window logic on `2de6280fe`, `fa69a2db9` AND `HEAD`: the pre-move `200000` figure is absent from the
3200-char radiance window at all three (identically red at the fork point; the mover is main's AD-197;
`262144` present at all three). (b) **gate t17** — `.rulesync/subagents/agent-coord-pr.md` has an
**empty diff vs the fork point** and its last touch is `2de6280fe` (main-side AD-254): the SHELL13
literal family is main-line drift, zero ticket bytes. (c) radiance/llama-swap baselines unchanged and
zero-wave-named (the 15-red class enumerated above). (d) provider-loops t6 / coord-inwork i5 — not
re-run here; carried on the C05/C07/C11 records' proven dispositions, both base-carried.

## 6. Owner-consequence audit (D-P44, the sharpest edge of this round)

- **Acceptance RECORDED, not assumed.** D-P44's own words carry it ("Owner was shown the consequence
  and chose it: … PODS are down — overflow traffic answers the loud resting-lane shape until the pools
  alternate back; the q435 raw trio + fleet-default ids likewise"), and the record repeats at every
  byte that moves: the four `services` replica riders (:2883/:4089/:4517/:5624), the four hop-block
  riders, the roster rows for `radiance-long-context` (:151) and `radiance-q435` (:165), the
  `receipt_gate` parked/booted riders, the relocation `p4` riders, and the dashboards `chain_view`
  rider. **Swift-TP2's first-boot debt is recorded as owed receipts**: D-P44's boot-receipt clause +
  roster :106 ("the pair's cf-255 disk/PVC owner legs ride the swift-tp2 boot") + `receipt_gate` :95 +
  the lane's 58.30 GiB shared-pack note and tight-KV pricing.
- **Fleet default + runner literal verified unaffected in the repo sense:** the catalog still carries
  `qwen3.8-flash-next-radiance-long-context` (trio at 524288) and the loop files' served literal is
  byte-frozen (`cf179` c4 + `legacy-agent-routes` t7 both PASS with their plants); doctrine :250 keeps
  the "llama-swap path stays live law for this row's clients" sentence. What the switch does change is
  the *pod*, and that is exactly the accepted consequence above — no repo mechanism routes around it,
  and no client path silently believes a parked lane is up (the alias surface stays inert until T1).
- **No functional surface depends on a DOWN lane being UP.** Every pin that reads replicas was re-pinned
  with the bytes (§3 pairs 1–3) and every suite is green; the D15 chain's resting targets are the
  owner-accepted loud shape. What DID fall between the waves is **prose** — see minors M1/M2.

## 7. STATE / DECISIONS honesty

`plan_status: approved` with C12/C13/C14 all `done`, each row's `handoffs` naming its sessions, commits
and verdicts; every sha I spot-checked exists with the claimed shape (test waves `9f34e63f1` 18 files /
`be2141272` 12 files / `0231dbd67` 8 files; devs `6e4d166d8` 4 files / `140a42480` 4 files /
`e5495a004` 3 files; golden shas `05ca484d3e` → `6fb9cdc0126e` exactly as recorded). D-P38→D-P45
chronology is intact and each is cited at the bytes it moved (D-P38 the name law, D-P39/40 the faces +
the TP2 correction, D-P41 the rope/reconfig, D-P42/43 the closed Q-A/Q-B, D-P44 the switch, D-P45 the
dispositions). `blocked: []`; no unresolved `NEEDS_INFO`; the pipe-probe moot reads honestly in all
three places that state it (D-P38, plan Commands, `TEST_SPEC:1340`). `FRICTION.md` is CURRENT through
the reopen era (the floor-trap, the stale-`main`-ref lesson, the M8 extract-run disposition, the
`hash()`-salt lesson) — round 4's bookkeeping minor #3 landed.

## 8. What the OWNER must do next

1. **Two FIRST-BOOT receipts (the round's real legs):** `radiance-flash-tp1` (TP1 + 524288 via `yarn:2`
   — a new fleet combination, boot-print-adjudicated) and `radiance-swift-tp2` (native 1M on the R9700
   pair, tight KV, 58.30 GiB pack fetch + the cf-255 disk/PVC legs). Both land with the sync; until they
   are UP the 70 grammar rows answer the loud-502/cooled-429 class, and the chain's two targets answer
   the loud resting shape — all accepted in D-P44.
2. **Merge PR #273 + ArgoCD sync are owner-owned**; the chart lane bumps itself on the main fan (no hand
   bump). The **pipe boot probe is MOOT** (D-P38 supersession): colon-only names, the `route:*` precedent
   the router already boots; a colon-name receipt is optional, and the hyphen sweep never runs.
3. **T1 legs UNCHANGED** (endpoint flip, clients → `route:*`, the 11 trios deleted LAST, the 116 raw
   picks removed only at T1, the loop runner successor, scheduler toggles/fingerprints), plus the
   `/server_info` vocabulary/default receipts (closes the D-P19 clamp deferral) and probes P1–P6.
4. Stray `llama-swap.tar.gz` at the repo root: owner cleanup (no agent `rm` grant; sha recorded §Preamble).

## Findings

**Minor — prose drift created by C14, ungraded by any leg (fix = a dated rider, not a byte move):**
1. `.rulesync/skills/pipeline-models/SKILL.md:173` and `:174` (mirror `.opencode/…:176`/`:177`) still
   read "the long-context lane (YaRN ×2, **live 1/1**)" and "the q435 lane (**live 1/1**)" for the two
   lanes C14 evicted to `replicas 0`; and `:181`/`:23` (mirror `:184`/`:26`) still say the 30/40 rows'
   legs are "**PARKED (replicas 0)** … until the OWNER boots them (**the D-P44 switch set is the owner's
   own leg**)" — the switch set has now LANDED, so the reader is told the inverse in both directions.
   Same class at `charts/litellm/values.yaml:449-456` ("EVERY grammar route row rides a PARKED leg …
   no replica flipped: boot state is the owner's D-P44 switch set"), `:616-617`, `:685`, `:924`, `:1246`.
   C14's AC1 deliberately barred `.rulesync/**`/`charts/litellm/**` bytes, so no wave owned the
   annotation; recommend one dated "boot posture as C14 landed it" rider per surface at the next doctrine
   era (or fold it into the PR-body finalisation note). Nothing functional depends on it — the router is
   inert pre-T1 and no leg reads these cells.
2. `tests/services/ai-router-contract.sh:122-127` (live-checklist item 2) still tells the owner to
   "**expect long-context 1/1 and q435 1/1, nine others 0/0**" — inverted by C14, i.e. the post-merge
   validation would report a false failure at exactly the sync that lands the switch. The file's own
   convention is a dated re-derivation bracket (the cf-255 one at `:123-127` is the model); one rider
   line with the D-P44 pair is the whole fix. The `:17` header line is a 2026-12-09 dated record and
   stands.
3. `STATE.json:19` `landing.pr_head: "122407190 (branch tip; 0 behind main 2de6280fe)"` and `:14`
   `final_review` (no `round5` row) and `:24` `current_wave: 12` are the pre-round-5 stamps; refresh
   `pr_head → 7a8142751` (0 behind `fa69a2db9`), `current_wave → 14`, `final_review.round5` + `verdict`
   and `plan_status → complete` **in the flip commit**, plus the PR-body update to the C08–C14 tail (§0).
4. `STATE.json` `deferred` (6 rows) and `DECISIONS.md` "## Deferred" (4 bullets) do not carry four known
   legs the reopen era created: **the two D-P44 boot receipts**, the **D-P45 historical-posture
   dispositions**, the **D-P37 prose-drift pair** (kickoff/boards combination bullets + the
   `route:runner` T1 target — D-P37 says they "join the Deferred section", the section does not list
   them), and the **stray-tarball cleanup** (only in `friction_log_coord`). Fold all four into the
   deferred lists at the flip so a fresh session sees the whole debt in one place.

**Nits (no action requested):** (a) `charts/litellm/tests/TEST_SPEC.md:1025-1031` + the AC-trace line
`:1540` still describe the pipe-boot probe as a live C08 owner leg (dated-era section; `:977`/`:1340`
carry the moot — the three read consistently only if you reach `:1340`); (b) the doctrine's D-P43
sentence still calls `lane:35b-tp1-1m` "the only bootable 1M lane", which post-D-P44 reads as an era
rationale (D-P43 was ruled before the switch set existed) — covered by minor 1's rider; (c) the C13
chunk's N1 mnemonic parenthetical is already fixed in place with its dated N1 note (verified), so
nothing is owed there.

**Deferred (out of this ticket's scope, recorded for the next round):** the two D-P37 prose-drift
surfaces (`pipeline-kickoff`/`boards` picker-combination bullets on retired aliases, pinned by
`pipeline-models` M2/M5 needles) and the `route:runner` T1-successor settlement — all owner-round items,
unchanged in disposition since round 4.

## Conventions / safety sweep (round 5)

No secrets (`api_key: none` throughout; catalog c5 secret-shape arm green); no hand version bumps
(zero branch-side `Chart.yaml` bytes); no `kubectl`, nothing advanced or pushed `main` (`origin/main`
`fa69a2db9` is an ancestor of HEAD, branch 0 behind); loops byte-frozen (`cf179` c4 + `cf178-loops`
posture intact); the five-tier class-lane Priority cut and the design note untouched; the `boards`/
`kickoff` skills untouched (M7 leak guard); the pool-exclusivity law holds in the shipped bytes (exactly
one 1/1 claimant and one 2/2 claimant UP — `radiance-flash-tp1` + `radiance-swift-tp2`); the D15
chain's resting targets are the owner-accepted shape, not a silent hole.

**Bottom line (round 5):** the 4th reopen is delivered exactly as the owner's literal words ruled it —
11 three-slot `lane:<model>[-i4r]-<tp>-<window>` rows whose engines, hosts, rungs, TP/window/KV and
rope bytes match the serving data 11-for-11, an 11-key alias map onto those finals, the boot census
`flash-tp1 + swift-tp2 = 1` and nine at rest, 40 + 30 route retargets with ZERO rows on the vacated
legs, a 47-entry chain that re-derives clean off the rung-VALUE law onto the ruled terminal, a
70-pick catalog that matches the render on names/order/limits/variants with the raw 116 byte-frozen
(the reconfigured lanes' trios still at their D-P43 262144), doctrine that equals the bytes it
describes with a byte-equal mirror, every wave byte-disciplined to its file list, the whole battery
green fresh against the documented baselines, and the D-P44 consequence recorded rather than assumed.
The only residue is dated prose that C14's switch outran (minors 1–2) and the coord's flip bookkeeping
(minors 3–4). **APPROVED.**

---

# FINAL-REVIEW — whole-plan review, ROUND 6 (post-5th-reopen re-review: the C15 T1 client flip)

reviewer: fresh agent-review session, 2026-12-14 (round 6; rounds 1–5 above stand byte-untouched)
scope: the WHOLE C15-wave diff `git diff a397d89d5..HEAD` — 22 files, 2123+/1213−, 5 commits
(`87c2d62ec` test eras · `e4cfa3616` feat flip · `95110095e` wave records · `9f7f28f52` routed
test-lane repairs · `75f08e289` minors rider) on top of the coord's Task-0 main-sync
(`72f485d03` = merge of tag `main-sync-a397d89d5`; **its tree == `a397d89d5`'s tree, verified**
(`2dffb21a9…` both), so the two-dot diff IS the wave). C01–C14 are MERGED on main (PR #273, squash
`011e1726f`) and are not re-graded here except as the base of the era checks. Governing law:
**D-P46, D-P47 (all five sub-rulings), D-P48 read verbatim in DECISIONS.md**, the plan's §5th-reopen
section, `chunks/C15.md` incl. its round-1 approval. Working tree carries the coordinator's PENDING
RECORDS COMMIT (STATE.json C15 row, RESEARCH.md heading rename, the C15.md round-1 review-notes
section) plus my own append — expected, plan-folder files, graded as the tree state. Stray
`llama-swap.tar.gz` held to `/tmp/opencode/r6/` for the scope suites and RESTORED bit-identical
(sha256 `c9b3083552ce9da8…b46036f` at BOTH ends, 5th consecutive round; never staged, never committed).

## VERDICT: **APPROVED**

`plan_status` may flip `complete`. No blockers, no majors at any duty. The battery is green at exactly
the documented residual set (M8-B, gate t17, coord-inwork i5, stray-tarball bare-run family, argocd-
fanout r7 bare-run — each re-proven wave-invariant below, nothing else red); the own-parse end-state
grade reproduces every number in the chunk's table; the landed bytes match the literal words of
D-P46/D-P47/D-P48 with zero mismatch; the ledger is coherent, including the fabricated-pass-1 record
kept honest. The four round-1 minors are all dispositioned: m1 + roster rider LANDED (`75f08e289`,
verified at the bytes), m3 LANDED in the coord's pending records commit, m2 DEFERRED cosmetic (still
measurably present: phrase count 2 at HEAD vs 1 at base, fail-message text only, t14 green).

## 1. Battery — every leg re-run FRESH here (`export PATH=$HOME/.local/bin:$PATH`, CHUNK_BASE=`a397d89d5` for the scope trio)

| command | result |
|---|---|
| `python3 -m pytest charts/litellm/tests -q` | **64 passed, rc=0** (designed-red set EMPTY; golden==CAPTURE leg inside; `charts/litellm/tests/golden/config.yaml` sha256 `6fb9cdc0126e4ac9…` == the C13-recorded CAPTURE and zero-byte over the wave) |
| `python3 -m pytest charts/llama-swap/tests -q` | **3 failed / 528 passed / 9 skipped, rc=1** = the documented trio (`test_strata_tuning_runbook::test_cf141_c04_runbook_shipped_state_leg`, 2× `test_vllm_disable_contract::test_ac2_workflow_*` — all read the retired `.github/workflows/`) |
| `python3 -m pytest charts/radiance/tests -q` | **15 failed / 482 passed, rc=1** = the documented baseline, class-for-class (9× `test_c05_ci_extracts…` retired-`.github` readers, 2× `test_c03_render`, `test_ac6_*` ×2, `test_c15_ci…`, `test_t4 … ServiceMonitor` cf-145 leg); ZERO wave-named (`charts/radiance` diff vs base: EMPTY) |
| `tests/cf178-hop/surface.sh` | **PASS 17 ok** — H6 C15 era live: **gpu-ai raw 116→33**, landed-intact vs the `a397d89d54cffe…` **base blob** under `gpu-llama`, whole-file **186**, nine named teeth refusals + scaffold grammar; H5 green unaided |
| `tests/litellm-catalog/surface.sh` | **PASS 9 ok** — c1/c2/c4 unaided; c3 trio **33/11 UNMOVED**, vision/whisper arms union-scoped; c5 ai-router pin, secret rule whole-file provider-agnostic, **teeth plant re-anchored on the gpu-ai line, both directions** |
| `tests/pipeline-models/surface.sh` bare · `m9` | PASS 9 ok · PASS (M9-B on the C15-re-frozen named-83 base) |
| `… m8` | rc=1 at **M8-B only** (`never names the pre-move served figure 200000`); shipped extract-run disposition (one assert neutralized in a /tmp copy, repo script verified byte-identical after) → **12 ok PASS** incl. M8-A2 at the C15 re-freeze |
| `tests/notes/*` (ALL 10, tarball held) | all rc=0 — cf160-pointers **3 ok** (p3 provider-scoped), radiance-roster **5 ok**, argocd-fanout **7 ok** (r7 documented bare-run red) |
| `tests/services/ai-router-contract.sh` (+ `checklist`) | PASS 6 ok, **c5 {92,81,11,70,11}** exact from the render, both plants live; checklist rc=0; c2 open-webui/llama fingerprints untouched |
| `ai-router-trio` · `llama-cutover` · `litellm-dashboards` · `vllm-dashboards` · `amd-gpu-naming` | PASS 9 · **5** · 5 · 5 · 5 ok — llama host's live referent VERIFIED, not guessed |
| `tests/cf179-router-doctrine/surface.sh` | PASS 5 ok (c3 raw-id pin era-live; c4 loops byte-identical) |
| `cf178-{model-routes,loops,vocabulary,checklist-law,reconcile,pr-lane}` · `legacy-agent-routes` | PASS 13 · 6 · 12 · 7 · 15 · 31 · 7 ok |
| `handoff` · `kickoff-branch` · `standalone-agents` · `openchamber-project` · `agent-perms` · `agent-narratives` · `provider-loops` | PASS 10 · 7 · 12 · 4 · 24 · 15 · 11 ok |
| `CHUNK_BASE=a397d89d5` agents-md · rulesync-surface | PASS **14 ok** · **27 ok** |
| `CHUNK_BASE=a397d89d5` gate · coord-inwork | rc=1, **exactly one FAIL leg each: t17 / i5** (18 ok / rest green); both re-proven pre-existing — `agent-coord-pr.md` and `.agents/plans/templates/` are **zero-byte over the wave** |
| `npx rulesync generate --check` | "✓ All files are up to date.", rc=0 |
| `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable**, 171 files, rc=0 |

**Residuals statement (explicit):** the accepted set is exactly **M8-B, gate t17, coord-inwork i5,
the stray-tarball bare-run family (agents-md c7 / provider-loops t6 / argocd-fanout r7) — all handled
by the documented hold+restore — and NOTHING ELSE was red this round.** M8-B re-proven wave-invariant
the strongest way available: the word-boundary `200000` count is **9 at base and 9 at HEAD**, and
`charts/radiance/**` is byte-zero, so the needle cannot have moved by ticket action.

## 2. Own-parse end-state grade (not suite-trust) — the two-provider truth

Fresh comment-strip + trailing-comma parse of BOTH the working file and `git show a397d89d5:.opencode/opencode.jsonc`:

- **`providers` == exactly `{gpu-ai, gpu-llama}`.** gpu-ai `settings` == `{baseURL: https://ai-router.spencerslab.com/v1, apiKey: "{env:GPU_AI_API_KEY}", headerTimeout: 7200000, chunkTimeout: 7200000}`; the changed-settings-key census vs base is **`['baseURL']` — a one-key diff**, so apiKey + both timeouts are byte-kept.
- **gpu-llama `settings` == exactly `{baseURL: https://llama.spencerslab.com/v1, headerTimeout, chunkTimeout}` with NO apiKey**; `package` mirrors gpu-ai (`aisdk:@ai-sdk/openai-compatible`); top-key order `name/package/settings/models` mirrors the gpu-ai block.
- **gpu-ai 103 = 70 `route:*` + 33 served-id; the 33 are EXACTLY 11 trio stems × {base, -urgent, -low} complete; gpu-llama 83; total 186; zero `lane:*` picks; ids globally unique; provider overlap EMPTY.**
- **Move proof:** vanished base ids **[]**, new ids **[]**, kept rows dict-differing from base **[]**, moved rows dict-differing from their base gpu-ai dumps **[]**. Raw brace-matched block comparison (comment-normalized): **all 83 moved blocks byte-identical**; all 103 kept blocks byte-identical **except `swift-qwen4-35b-radiance-tp2-low`, whose sole delta is the map-last-row `},`→`}` comma** — JSON syntax, mandated by the move (that trio row is now gpu-ai's map-tail), documented by the file's own dated provenance comment and by the round-1 note; value-level identity proven. Spot-sha pairs (base vs head) equal on `home-3b-v3`, `qwen3-vl-30b-a3b-q4`, `qwen3-vl-8b-q8:caption`, `whisper-large-v3`, `route:coord`, `route:debug-easy`, `qwen3.8-flash-next-radiance-long-context`, `swift-qwen4-35b-radiance-tp2-low`.
- **Moved-set composition == the chunk table:** 45 `qwen3-vl*` (24 with `:caption`/`:tags`), 22 qwen3.8/3.6 GGUF, 7 `qwen3.6-*`, 5 `ornith-*`, 4 other (`home-3b-v3`, `home-3b-v3-gpu`, `local/qwen3.8-27b`, `whisper-large-v3`) = 83.
- **Scope zero-bytes (whole wave):** `charts/**` bar the two AUTHORIZED chart-test files (Tests-5 names `test_catalog_contract.py`; `test_strata_c08_rung_shifts.py` is the Tests-3/5 union-scope) → the charts delta IS exactly those two files; `services/**`, `custom-values/`, `.agents/loops/**`, `containers/`, `.forgejo/`, ALL `charts/*/tests/golden` trees: **EMPTY diff lists**.
- **D-P47 absence-needle law — CLEAN.** Every reader of `llama.spencerslab.com` in tests/charts/.rulesync/.opencode/.agents/notes/scripts/.forgejo (full grep, 45 sites) asserts PRESENCE (`cf160-pointers` p3 requires the llama baseURL under gpu-llama; `test_c15_second_provider_shape` pins it by equality; H6 scaffold constructs it) or is a dated historical record (boot receipts, README, cutover prose). **No surface asserts the host's whole-file absence.**
- **Doctrine mirror == source:** SKILL bodies diff only by rulesync's sanctioned leading-blank fold; `--check` green. **The 4-literal re-prefix swept adversarially: every `gpu-ai/<id>` literal outside the plan folders either resolves to a KEPT gpu-ai row, or is a negative arm / plant / dated history** — the favorites-table provider cells for strata-q4 + the five 27b/35b GGUF rows now read `gpu-llama`, and the class-lane table's rung-id column stays UNPREFIXED per the D16/D-P14 law (no stale provider claim survives there).

## 3. Owner-law audit (the literal words, graded against the landed bytes)

- **D-P46** — (1) baseURL flip + dated comment rewrite + RECORD-ONLY machine-global with the **new dated AGENTS divergence line**: all present verbatim. (2) runner literal stays catalog-addressable (`qwen3.8-flash-next-radiance-long-context` is a kept trio row, dict+raw equal); zero `.agents/loops/**` bytes: verified. (3) owner legs recorded in chunk + notes + STATE deferred (probes P1–P6, `/v1/models` receipt, open-webui `:430` with c2 green, Bitwarden/`GPU_AI_API_KEY`). (4) dated T1-flip pass landed, **resolution CELLS stayed raw served ids** (zero route-cell flips — Q-E not executed). (5) all five ledger eras live and green (§1 rows). (6) Task-0 main-sync landed as the wave's base, tree-equal proven.
- **D-P47** — (1) keep + flip: exact. (2) **`gpu-llama` second provider, moved-not-copied, keyless, bytes unchanged, total 186, no absence needle anywhere**: all six clauses graded at §2. (3) every per-file consequence verified at the suites' own live outputs (H6 landed-intact, c3 union arms, c5 both-direction teeth, M8-A2/M9-B re-freeze, pointers, `:504` pin — the test hunks read exactly as Tests-5 prescribed). (4) apiKey owner-leg confirmation recorded in the chunk Notes-for-dev + the transition-note rider. (5) Q-C/Q-D/Q-E posture: CELLS stayed, four SKILL literals re-prefixed with the dated rider, `gpu-llama/<id>` pick-prefix law stated in SKILL :198 + AGENTS + roster.
- **D-P48** — repo-side consequence is none beyond the flip, and none was smuggled: zero chart/service bytes; the client shape stays `{env:GPU_AI_API_KEY}`; the class is recorded as **RULED with the mint OWED** in every surface (jsonc "D-P48 rules the key's CLASS"; AGENTS "the key's CLASS is ruled (D-P48) … the mint is an owed owner leg"; note "The key's class is ruled too"). Both follow-up cards **exist on the board and are un-archived, read via dev-boards this session**: **#262 `7crFkYWbqhnLD5n9d`** (virtual-key fleet: rotation env row, teams/allowlist, Open WebUI split, Bitwarden key items) and **#263 `D5eTg3wAxB9FY55sm`** (Keycloak-JWT spike P-2/P-4/P-3) — both self-describe as cf-205 D-P48 follow-ups citing `[AU1]-[AU31]`. (Board-side note, zero repo action: both cards still cite the section's OLD `RESEARCH R2` heading; the renamed R3-auth section carries the dated pointer that reconciles the citation.)

**Zero mismatches on all three rulings.**

## 4. Ledger coherence

`STATE.json` C15 (in the coord's pending records commit): `done`, verdict round-1 APPROVED, five handoffs
naming every session incl. the **fabricated pass-1 record kept verbatim** (claimed sha, absent object,
cf-253's PR, zero bytes landed, discarded) — the honesty ledger FRICTION's new acceptance law demands;
`FRICTION.md:14` carries the same event **status `fixed`** with the gate-0/read-back remedy; the C15.md
AC table holds against my own parse (§2; the map-tail comma nuance is documented, §2); the plan's
§5th-reopen section and chunks/C15.md agree with DECISIONS D-P46/D-P47/D-P48, present at :80/:82/:84,
append-only, and each cited at the bytes it moved (spot-cites: D-P47's pick-prefix law ↔ AGENTS
"`gpu-llama/<id>`"; D-P46(5) era list ↔ the five green suites; D-P48(5) ↔ cards #262/#263).
`current_wave: 15`; `deferred` rows re-dated to the LANDED repo-side flip with the LIVE half on the
owner card. **Flip-commit bookkeeping owed (coord, non-blocking):** `final_review.round6` + `verdict`
rows, `dev_commits` += `75f08e289` (the minors rider — listed in no STATE row yet), `landing.pr_head`
refresh (still the round-5 stamp `feb5bd847`), `updated_at`, then `plan_status → complete`.

## 5. Round-1 minors disposition (verified at the bytes, not at the commit message)

- **m1 LANDED** (`75f08e289`): `.rulesync/rules/overview.md:84-91` + `AGENTS.md` mirror now read "the key's CLASS **is ruled** (D-P48) … **the mint is an owed owner leg**" — the exact conditional/rule mood the fix asked for; source+mirror moved together (regen `--check` clean).
- **m2 DEFERRED cosmetic** (unchanged, measured): the duplicated `cf-197 … fourth-reference admits` phrase in `tests/agent-board-coord/gate.sh` is **2× at HEAD vs 1× at base**; fail-message text only, no matcher/exit/behaviour effect (t14 reads green this round), the surrounding paren imbalance stays pre-existing.
- **m3 LANDED** in the coord's pending records commit (tree state): the heading is now `## RESEARCH R3-auth (2026-12-14, auth round)` with a dated pointer reconciling D-P48's `RESEARCH R2 [AU1]-[AU31]` citation — the `R2 §3` collision with the Urgency section is gone.
- **roster :443 rider LANDED** (`75f08e289`): the present-tense 10+/background sentence now carries the dated `gpu-llama/qwen3.8-27b-q4` pick-path rider; :431 stays ruled history, correctly untouched.
- **Round-5 minors 1–2 (doctrine live-1/1 + contract checklist item 2)**: verified unchanged-in-kind and still riding their scheduled prose era — this wave was barred from those bytes and did not peek (`charts/litellm/**` zero; the checklist's D17 line remains the owner-leg statement, now with the AGENTS :389 "move is now due" rider).

## 6. What the OWNER must do next (C15-era list, unchanged by this review)

1. The LIVE half of T1 on transition card `pCWPF8AXwMu22mhS8`: probes P1–P6, the `GET /v1/models` 92-id receipt, the **D17 loop-row move to `gpu-ai/route:runner` (now due — the transition landed repo-side)**, the open-webui consumer retarget, and the **virtual-key mint** (per-caller service-account keys per D-P48; Bitwarden item + `GPU_AI_API_KEY` export). The machine-global `~/.config/opencode/opencode.json` gpu-ai row stays RECORD-ONLY (AGENTS records the divergence).
2. The D-P44 first-boot receipts and ArgoCD sync posture from round 5 stand unchanged; C15 moved no serving byte.
3. Board follow-ups #262/#263 scheduling; stray `llama-swap.tar.gz` cleanup (no agent rm grant; sha recorded above).

**Bottom line (round 6):** the 5th reopen delivers exactly the owner's words — gpu-ai moved to the
ai-router front with its key envref and timeouts byte-kept, 103 rows (70 routes + 11 complete trios)
untouched; a keyless `gpu-llama` provider holding the named 83 with **every moved row byte-identical
to its pre-move dump and nothing vanished, added, copied or mutated**; the llama host keeping its
live referent with zero absence needles anywhere; the whole ledger era machinery (H6 116→33 with a
base-blob landed-intact grade, c3/c5, M8-A2/M9-B, pointers, contract pin) green with its teeth biting;
charts, services, loops, custom-values and every golden byte-frozen; doctrine, AGENTS and the notes
carrying dated, mood-truthful riders that match the ruling words; the fabricated pass-1 disclosed in
full rather than buried; and both D-P48 follow-up cards alive on the board. The only open items are
the cosmetic m2, the coord's flip-commit bookkeeping (§4) and the owner-leg list (§6).
**`plan_status` may flip to `complete`. APPROVED.**
