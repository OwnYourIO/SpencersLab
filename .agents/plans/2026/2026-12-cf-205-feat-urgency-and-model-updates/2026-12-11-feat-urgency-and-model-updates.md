# PLAN: Urgency and Model Updates
feature: 2026/2026-12-cf-205-feat-urgency-and-model-updates
card: `CARD.yaml` — BOARD RUN (AD-205, `nyFm6H49zSiwW3s6y`). The card this run holds; snapshot, never a freeze (schema home: the wekan-mcp skill's CARD.yaml section). Board-run read order position 2.

## Goal
Standardize model routing onto the grammar `<role>[-<hard|easy>][-<urgency>]` by authoring LiteLLM role×difficulty alias rows (lane + effort per the confirmed per-lane vocabulary) plus five urgency-tier aliases, wired into the `gpu-ai` catalog and the `pipeline-models` doctrine as config-driven defaults. Urgency is expressed as the radiance engine-queue `priority` integer stamped by alias properties — tiers collapse onto the two rungs each live lane owns today (RESEARCH R2 Option A); zero ladder bytes move.

**Architecture:** LiteLLM aliases (charts/litellm) carry lane + effort (role rows) or lane + `extra_body.priority` (tier rows); OpenCode catalog rows are additive `route:*` twins with per-lane effort `variants` (client-side composition of the two axes — aliases never concatenate); agent definitions stay model-free (cf-178 D35 law, R1/R7 test-pinned): the "default model" of a role is its `route:<role>` row in the pipeline-models alias table.

**Out of scope**
- Transition card T1 itself (endpoint flip `llama.spencerslab.com` → `ai-router`), T2/T3; trio-row deletion (T1 scope, D16).
- The 5-rung ladder re-ruling (Option B — owner-decision alternative, written in §Urgency, NOT implemented); any ladder/floor/`max-num-seqs`/trio byte; `charts/llama-swap` + `charts/radiance` + `services/gpu/prod/values.yaml` edits.
- `.agents/loops/*` (byte-frozen + owner fingerprint — the reconcile row move is the owner's T1 leg), `~/.config/opencode/opencode.json` (owner-owned, record-only), the board `Priority` custom field's semantics and the boards/kickoff skills (M7 leak guard — all class-tier doctrine stays single-authority in pipeline-models; the class-lane TABLE re-rule is in scope, C05), llama.cpp GGUF lanes, cf-207 (sibling card, catalog churn — note, do not touch), a dedicated interactive lane (ruled NO), `--sched-policy`/`--prefill-room-gate` per-lane flags (owner ruling pending D-P20 — baseline untouched), kubectl of any kind, chart version bumps (the build lane owns them).

## Confirmed effort matrix (deliverable 1 — RESEARCH R1 §1, two-sourced; C07-12 boot receipt owed, probes below)
| lane | settable levels | thinking OFF | default (client sends nothing) | refused words |
|---|---|---|---|---|
| flash `qwen3.8-flash-next-radiance-long-context` | `low`, `medium`, `xhigh` | `none`/`minimal`/`off` (engine-side) | **`xhigh`** | `high`, `max` → loud 400 `unsupported_value` + supported set |
| 35b `qwen4-35b-radiance` | `low`, `high`, `xhigh` | same trio + template's own `off` | **`high`** | `medium`, `max` → loud 400, same shape |

The vocabularies are DISJOINT (`medium` only on flash, `high` only on 35b) — the card's matrix cannot spell the same word on both lanes, hence the re-spelling:

| card word | → valid word | rationale |
|---|---|---|
| `35b medium` (coord/dev/test/deploy/debug easy cells) | `35b high` | q435 has no `medium`; `high` is the vendor default and the next rung above `low`, whose agentic use the vendor card cautions against (ruled Q2) |
| `35b default` (review easy) | *omit key* | lane default = `high`; the D21 no-override idiom (ruled Q2) |
| `flash default` (dev/test/review cells) | *omit key* | lane default = `xhigh` (ruled Q2) |
| `35b high`, `35b xhigh`, `flash xhigh` | unchanged | valid lane words |
| `flash medium` (coord HARD cell) | **`flash xhigh`** | **OWNER RULING 2026-12-11 (Q1): the card byte was a TYPO** — coord hard = flash `xhigh`, explicitly overriding the card's `flash medium`. The ruling wins over the card; `medium` itself remains a valid flash word, it is just no longer any role's hardest rung |

Already-live bug this plan ships first: `route:planning` carries `reasoning_effort: high` at the flash lane — a loud 400 at T1 (RESEARCH R1 §3). Fix = re-word `xhigh` (C01, **ruled Q8: ships inside cf-205**); the `reasoning_effort_levels`+rounding pin stays deferred until the C07-12 boot receipt (**ruled Q10**, transition contract M1).

## Grammar + default wiring (deliverables 2+4)
`<role>[-<hard|easy>][-<urgency>]` over roles coord/dev/test/review/deploy/debug. Realization (DECISIONS D-P1/D-P5):
- **role+difficulty** → 18 LiteLLM alias rows `route:<role>[-easy|-hard]` (matrix in chunks/C02.md) + 18 additive catalog rows. The **base (plain) form is the role's default** and is wired as the `pipeline-models` alias-table entry for that role — the doctrine-compliant "defined model" (**RULED Q9**): callers keep naming routes, never ids; blank Model(s) keeps INHERITING (cf-178 D35; agent-file model rows are pinned absent by `tests/cf178-model-routes/surface.sh` R1/R7 — literal frontmatter rows ruled out with the ruling).
- **urgency** → tier aliases (below), and — since the owner's 2026-12-12 second-round ruling (D-P32, C07) — ALSO as composed `route:<role>-<tier>` rows so every agent route carries the urgency leg at the role's BASE difficulty; the two axes compose CLIENT-side for the rest: a request's variant `body.reasoning_effort` (R1 Hop E, wire shape one-capture-pending) overrides the alias's effort default; priority rides the alias (client-sent top-level `priority` is consumed by the proxy, S9). The FULL 90-row role×difficulty×tier enumeration stays rejected — LiteLLM aliases do not compose; the ruled shape is the 24-row role×tier set (base difficulties only), with difficulty×tier combinations riding the role's base lane (accepted limit, §Role×tier composed rows).

## Urgency tiers (deliverable 3 — RESEARCH R2 Option A, **RULED Q3**; Option B stays the documented owner-decision alternative only)
Five tiers (1 Interactive, 2 Urgent, 3 High, 4 Normal, 5 Low) collapse onto each live lane's two owned rungs (long-context ladder 3/0/0, q435 2/0/0 — named no-cheap-queue pairs, so top-tier ties and default==low ties are ledger-legal): **{1,2,3} → lane top rung (3 / 2); {4,5} → 0**.
- Aliases per lane (C03, **naming RULED Q4**): long-context set = new `route:interactive`(3), existing `route:urgent`(3, byte-untouched), new `route:high`(3), new `route:normal`(0), existing `route:low`(0, byte-untouched); q435 set = `route:{interactive,urgent,high,normal,low}-q435` (2/2/2/0/0). Tier rows carry no effort key.
- Defaults: everything Normal (no stamp); **coord** = its role rows carry the top rung (2 on q435 / 3 on long-context); **reconcile** = `route:runner` gains `extra_body.priority: 3` — the loop file stays byte-frozen (owner leg at T1, D17), so the stamp lands when clients reach the router. The board-facing spelling of these defaults lands in the class-lane table re-rule (C05, ruling Q5).
- Honest limit (design note, C05): tiers 1/2/3 are the SAME engine class on one lane today; urgency buys wait-order + preemption-victim order, never a `max-num-seqs` slot (8/12 — the owner's session cap) and never the priority-blind 429 admission gate; bottom-tier starvation is by design. **Option B** (strict 5-way ordering) = an owner ladder re-ruling per lane + trio-census era change + evidence/golden re-pins — **declined for this run (Q3)**; stays documented.
- Interactive outside OpenChamber: zero-config today (direct client sends `priority: 3` + short-output discipline; RESEARCH R2 §6). **No dedicated interactive lane (RULED Q6)** — the isolation-at-parked-capacity alternative is recorded in the design note only.

## Class-lane table re-rule (owner ruling Q5 — C05, in-run)
The `pipeline-models` Class-lane model table is RE-RULED, not annotated (owner answered stronger than the plan's best guess): tier names + per-lane Option-A engine rungs + board `Priority` 1–10 intervals mapped onto the five tiers — `1`=Interactive, `2`=Urgent, `3`=High, unset/`4–7`=Normal (default class), `8–9`=Low, `10+`=background leg kept — the dated D16 router-path note preserved as dated history, the polarity landmine restated (engine higher-wins; board field lower-numbered = more urgent, INVERTED; the LiteLLM beta queue's lower-wins stays unused). The Model-row column keeps the q27 ladder rung ids BYTE-UNCHANGED (D16 — catalog trios untouched, doctrine table moves only). Pin-aware re-pin folded into C05's Tests: `tests/pipeline-models/surface.sh` M8-E's `1–3`-interval needle is the one byte that must re-pin on a 5-tier cut (the ledger-rung cells `8`/`4`/`0`, the `8–9` interval row, the `10+` marker, the stale-bars and the polarity sentences are designed to SURVIVE); `tests/kickoff-branch/surface.sh` m6 stays green by keeping the `## Class-lane model table` heading and all three tables content-anchored; `tests/cf179-router-doctrine/surface.sh` c3 pins every parseable `| \`route:*\` |` row in the file to a RAW served id — new alias rows follow that shape and the `route:planning` row byte stays untouched for the teeth-sed. Boards/kickoff skills carry none of it (M7 `10+`-leak guard).

## Role×tier composed rows (OWNER RULING 2026-12-12, second reopen — C07, D-P32)
The agent routes must carry the URGENCY portion of the grammar: **Role × tier, +24 alias rows** `route:<role>-<tier>` — roles {coord,dev,test,review,deploy,debug} × tiers {interactive,urgent,high,normal,low} MINUS each role's default tier already carried by its base rows (coord base = High rung on its lane; the others = Normal/unstamped) → coord gets interactive/urgent/normal/low, the other five interactive/urgent/high/low. Catalog names bracket the tier (`Coord [Urgent]` per the D-P29 capitalization convention; the owner example `coord [urgent]` gives the bracket shape). The full 24-row matrix (lane / effort copied EXACTLY from the role base / Option-A rung / D15 fallback duty) is the SNAPSHOT in `chunks/C07.md` — coord/test/deploy/debug rows ride the q435 lane (rung 2 / 0, terminal), dev/review rows ride long-context (rung 3 / 0, each needing its `context_window_fallbacks → route:large-context` entry: 8 total). Tier aliases, trios, ladders, loops all byte-untouched; the surface stays author-only until T1. **KNOWN ACCEPTED LIMIT (owner-accepted):** a composed DIFFICULTY+tier request rides the role's BASE lane — the client effort-variant override works through LiteLLM, a lane-switch does not (e.g. `coord-hard` is long-context but `coord-urgent` is the q435 base lane). Test era moves with the ruling: `test_c03_no_composed_alias_names` re-scopes (its suffix leg today rejects all 24 names — the ruling amends the law it guards; the 3-segment difficulty×tier leg stays), `STAMPED_SUFFIXES` +24, census 45/36→69/60 and catalog 54→78, M8-A2/M9-B cf-205 era re-freeze 26→50.

## Global constraints (hard)
- ArgoCD applies everything — never `kubectl apply`; no chart version bumps by hand; never touch `main`; commits stay on the ticket branch (coord-managed, `-pr` lane).
- `~/.config/opencode/opencode.json` is OWNER-OWNED — record, never edit. Loop files + scheduler: propose only.
- Config-driven over hardcoded (the card's word); do NOT change the parallel-session limit values (`max-num-seqs`) without an owner answer; ladder/floor bytes and the 27/9 trio census stay byte-untouched; H6: catalog edits are ADDITIVE-ONLY.
- Every alias+catalog+route trio moves in lockstep (c1/c2 parity arbiter); golden re-captured by the CAPTURE recipe only; aislop findings resolved in-turn.

## Commands
- env: `export PATH=$HOME/.local/bin:$PATH` (helm lives there — AGENTS.md recipe)
- test: `python3 -m pytest charts/litellm/tests -q` (per-directory) · `bash tests/litellm-catalog/surface.sh` (c1 parity / c2 rungs / c3 trios 27/9) · `bash tests/services/ai-router-contract.sh` (+ `checklist`) · `bash tests/services/ai-router-trio.sh` · `bash tests/pipeline-models/surface.sh` · `bash tests/cf178-model-routes/surface.sh` · `bash tests/cf178-hop/surface.sh` · `bash tests/cf179-router-doctrine/surface.sh` · `bash tests/standalone-agents/surface.sh` · `bash tests/openchamber-project/surface.sh` · `bash tests/kickoff-branch/surface.sh` (m6 content anchors on the pipeline-models tables — C04/C05)
- lint/render: `helm lint charts/litellm` · `helm template charts/litellm` · canonical seat render feeding the golden: `helm template gpu services/gpu/prod --set domain=spencerslab.com --set clusterName=gpu --set bitwardenIds.litellm=test-uuid`
- regen (C04 only): `npx rulesync generate && npx rulesync generate --check` (source+mirror one commit)
- quality: `npx aislop ci --changes` parity locally on every chunk's touched files
- **Owner-gated live probes (USER-owned lines, never agent-run):** per-lane `GET /server_info` `capabilities.reasoning_efforts` + `defaults.reasoning_effort` receipts (closes C07-12 — exact commands RESEARCH R1 §5.1); refusal-shape probe (R1 §5.2); default-effort render pair (R1 §5.3); LiteLLM effort-arrival + rounding INFO (C07-11, R1 §5.4); OpenCode variant wire-shape capture (R1 §5.5); P1 tier-ordering on the live lane, P2 any-int receipt, P3 429 overflow shape, P4 `extra_body` collision, P5 retry re-stamp, P6 OpenChamber tier flip (R2 §11); post-T1 `GET /v1/models` census expectation **54 ids** (45 model_name + 9 compat).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | planning-route effort-word fix + per-lane vocabulary guard | S | 1 | [] | latent 400 ships first (ruled Q8); the vocabulary arm grades every later row |
| C02 | role×difficulty alias matrix (18 rows) + additive catalog wiring | L | 2 | [C01] | same `charts/litellm/values.yaml` + `test_alias_surface.py`/golden serialization; the C01 arm must be live |
| C03 | five-tier urgency aliases (8 rows) + reconcile-High default | M | 3 | [C02] | same chart file, `ROUTE_SUFFIXES`, golden; tier names reuse C02's census re-pin |
| C04 | doctrine alias/grammar rows + per-lane variants on new rows | M | 4 | [C03] | documents the final alias set; variants ride rows C02/C03 create |
| C05 | class-lane table re-rule + surface-suite re-pin + design note | M | 5 | [C04] | same `.rulesync` skill file as C04 (twin + regen serialize); the note cites the final doctrine |
| C06 | picker-name standardization of the 26 cf-205 catalog rows (DONE — D-P29 reopen) | S | 6 | [C04] | names-only tail, replayed post-merge; recorded 2026-12-12 |
| C07 | role×tier composed alias rows (24) — urgency leg of the grammar | M | 7 | [C04] | owner ruling 2026-12-12 (D-P32): rides base-row lane/effort; doctrine + test-era files serialize behind C04's shapes; lands on the PR #267 tail |

## Wave order
1. C01
2. C02
3. C03
4. C04
5. C05
6. C06 (done, 2026-12-12)
7. C07 (open — the 2026-12-12 second-reopen ruling; C01–C06 stay closed)
(Fully sequential by file-serialization choice: one config file + one golden + one test lib + one rulesync skill file across the ticket; per RESEARCH, chunks are reviewable units and the run's validation loop is shared.)

## Risks / assumptions
- The alias surface is **provisioned-inert until T1** (baseURL still llama-swap): cf-205 authors + unit-validates; end-to-end receipts (P4/P5, arrival probes, `/v1/models` census) close at/after T1 or against `gpu-litellm` with the master key (owner legs). Same stance as cf-179 C04.
- Per-lane vocabularies are doubly-confirmed (vendor cards + v2.9.0 source) but the boot receipt is owed; if a receipt contradicts, the vocabulary SNAPSHOT tables in C01's arm + C04's doctrine move together.
- LiteLLM boot landmines (EXPLORE §10.10-11): any `model_list`/router edit runs `charts/litellm/tests` + golden re-capture; `default_priority`/`dynamic_queue` stay unauthored (never wake the beta queue).
- cf-207 (35b catalog churn, sibling, Executing) can churn served ids; plan re-pins nothing from it — rebase often; ids in this plan are read from the landed tree (EXPLORE §1).
- The class-lane re-cut (C05) moves needles inside a SHIPPED suite (`tests/pipeline-models/surface.sh` M8-E interval regex); the re-pin is a test-session edit with its teeth controls re-anchored — a careless prose edit without it reddens the run, a careless needle loosening reddens the guard's purpose. Same file also feeds `tests/kickoff-branch/surface.sh` m6 (content anchors: heading + three tables) — keep them.
- The OpenAI `variants` wire key is AI-SDK-inferred (R1 §3, INFERRED row) — one-capture probe owns the residual risk; the fallback is `chat_template_kwargs`, which the engine reads identically (R1 §1).

## Owner rulings (batched round 2026-12-11 — ALL 13 ANSWERED; DECISIONS.md D-P10..D-P22 carries the record; nothing remains open except the flagged pending)
1. **coord HARD cell — RULED TYPO:** coord hard = flash `xhigh`, explicitly overriding the card's `flash medium` byte (D-P10; matrix table + C02 updated).
2. **Matrix re-spelling — APPROVED** (`35b medium`→`high` easy cells; "default" cells omit the key; D-P11).
3. **Tier ladder — Option A RULED** (rung collapse, zero ladder bytes; Option B stays documented-only; D-P12).
4. **Tier naming — APPROVED as proposed** (reuse `route:urgent`/`route:low` + mint `route:interactive|high|normal` + the `-q435` five; D-P13).
5. **Board Priority ↔ tiers — RULED STRONGER THAN BEST GUESS:** the class-lane table itself is RE-RULED in-run (C05), pin-checked with the re-pin folded into its Tests (§Class-lane table re-rule; D-P14).
6. **Interactive lane — RULED: no dedicated lane** (Option-A-on-long-context + short-output discipline; the isolation-at-parked-capacity alternative is recorded in the design note only; D-P15).
7. **T1 ordering — AUTHOR ONLY approved** (aliases inert until T1; no endpoint flip; no dependency edge; D-P16).
8. **route:planning fix — RULED: ships inside cf-205 as C01 first** (D-P17).
9. **Base-form wiring — RULED: routes + aliases** (no literal `model:` frontmatter rows; the grammar is documented route/alias-addressable; D-P18).
10. **`reasoning_effort_levels` clamp — RULED DEFERRED** until the C07-12 `/server_info` boot receipts (D-P19).
11. **`--sched-policy`/`--prefill-room-gate` — PENDING; owner asked for the flag explanation first** (facts relayed; a ruling may arrive any time up to Final Review). Baseline stays UNTOUCHED (engine defaults bind); the design note keeps the levers section; any late ruling is a small follow-on edit by design (D-P20).
12. **Split — RULED: SINGLE RUN**, chunks C01–C05 all under cf-205; no follow-up cards, no lineage edges (D-P21).
13. **Effort variants — RULED: NEW ROWS ONLY** (trios untouched; H6 additive-only, c3 census 27/9 unperturbed; D-P22).

(Live-probe legs stay USER-owned per Commands: per-lane `/server_info` vocabulary+default receipts closing C07-12, refusal-shape 400, default-effort render pair, LiteLLM arrival + rounding INFO, variant wire-shape capture, P1–P6, 54-id `/v1/models` census at T1 — the last re-pins to **78 ids** by C07.)

**Second-round addendum (2026-12-12, DECISIONS D-P28..D-P32):** after #264's squash-merge + the PR #267 tail (D-P28/D-P30), two change-requests landed as chunks: C06 picker names (D-P29, done) and the role×tier composition (D-P32, C07, this round) — the agent routes now carry the urgency leg (`route:<role>-<tier>`, 24 rows, base-lane accepted limit owner-accepted). No further questions are open; `plan_status` is `approved` for C07's run and the coord loop restores `complete` after its final review.
