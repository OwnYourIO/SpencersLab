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
