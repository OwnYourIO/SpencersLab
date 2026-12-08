# PLAN: Fix agent context — never hand-create card checklists, and reconcile/coord tuning
feature: 2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Make the agent context structurally unable to repeat the AD-177 incident (never hand-create the five standard checklists, never tick an item the human did not ask for); land the owner-ruled checklist vocabulary — the live merged kickoff stage **plus** reinstated `Pre Plan Research`/`Post Plan Research` **and** the two dropped meta items — with a new rules artifact and runbook; fix model routing on **both** halves (the GitOps hop that makes the id dead, and the prose that hardcodes it); and give the reconciler a dynamic concurrency cap with stickiness plus an authoritative current-model read.

Agent-context machinery **plus** the one GitOps file the owner pulled into scope (`services/gpu/prod/values.yaml`, ruling 4) and the two scheduled-loop files the owner pulled in with ruling 5+6.

## Out of scope

- **Executing the push/PR.** This run is `-local` (`Deployment` unchecked). C05 unlocks the permission rows and hands the owner the exact commands — the **push + first PR leg is USER-OWNED** and no agent of this run fires it.
- **Re-approving the scheduler fingerprint** (ruling 5+6, D11): C07 lands the loop-file edits; the owner re-approves `loopFingerprint` and owns every scheduler toggle. Nothing here enables or disables a live task.
- **Live-board mutation** — checklist renames and the rule-extras import stay a human UI act (D7 + R1 Q4: extras have no REST write path). The deliverable is the artifact + runbook; the scripted apply is follow-up card **F-A** (R3 Route A).
- **`containers/wekan-mcp` code** — the `delete_checklist` verb (**F-B**, load-bearing after ruling 19) and the DDP write leg (**F-A**) are cards, not chunks here.
- **Any merge/push to `main`,** and moving pipeline logic beyond the cap/model/spawn duties (ruling 16: move nothing else coord→reconcile).

## Global constraints

- **Never hand-edit generated surfaces.** Edit `.rulesync/**` (and hand-managed `skills/**`, `scripts/**`), then `npx --yes rulesync@37.0.0 generate`; `.opencode/{agents,commands,skills}/**` and `AGENTS.md` change only via the generator. Commit sources + generated together. **Never** `rulesync gitignore`.
- **Twin law.** `agent-coord`/`-local`/`-pr` and `agent-board-coord`/`-local`/`-pr` bodies are byte-pinned pairs — an edit lands on every twin in the same commit. The `-deploy` pair is pinned as a **parsed-diff** of the dev pair (`tests/agent-dev-deploy/surface.sh` t2), so C05 changes only `agent-dev-deploy-pr` and proves the plain variant stays push-free and commit-free.
- **Evidence-file-first (llama-swap).** `charts/llama-swap/tests/evidence/radiance-peers-expected.yaml` is the SINGLE source for the radiance peer shape; "dev edits the values file to MATCH it, never the reverse", and `models_states` is **append-only history**. A hop change therefore appends a sanctioned state + a dated RE-PIN bracket, then conforms `services/gpu/prod/values.yaml`, then re-captures the paired golden byte (TEST_SPEC §1).
- **Honest-id law (restored, not invented).** A peer's `models:` lists the id its engine actually serves — the law already written in the evidence file's own provenance block; the D28/D35 repoints broke it, and R2's live logs are the proof.
- **Pin suites stop at first red** (cf-140 method law): run re-pin candidates one suite at a time. `PATH=$HOME/.local/bin:$PATH` before any helm-guarded leg, and **`helm dependency update charts/llama-swap` before the chart suite** (without the vendored dep the suite reports 134 false failures; with it, 521 pass).
- **Parity law:** source text, generated mirror, `scripts/provision-board.py` spec, the rules artifact and the pin suite for the same literal move in **one** commit.
- **Model route ids are owner-ruled values** (cf-143 D27). C03 changes one **because the owner ruled it** (ruling 4); C04 only relocates where ids are written and deletes dead overrides (ruling 17).
- No `admin-*` MCP use; no board writes outside this run's own card and the cards ruling 1 authorises; **no new secrets, no mint, and no new script** (OQ-22: *"They already have access, they just need the agent privs fixed to be usable"* — C05 repairs rows, it does not build a tool). The only new shell rows in this plan are C05's two narrow allows — `curl` pinned to `https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*` and `git credential fill` — on the five push-capable files: no blanket `curl *`, no second host, no admin route, no token in any resource string. Model discovery still needs no grant (DECISIONS P5). The Forgejo credential is the **existing** git credential helper's (D10) — never printed, never stored, never a tool argument.

## Commands

"Tests" = pinned validation; there is no unit suite and no docker daemon here (AGENTS.md). Helm appears **once**, for C03.

```bash
export PATH=$HOME/.local/bin:$PATH                                    # house recipe (helm-guarded legs)

# --- rulesync (every .rulesync edit; run twice, the second must be a no-op)
npx --yes rulesync@37.0.0 generate
npx --yes rulesync@37.0.0 generate
npx --yes rulesync@37.0.0 generate --check

# --- Helm validation (C03 only — the ticket's single Helm-shaped validation)
# Vendoring preflight = FOUR paths, not one (D33 corrects D30): a missing gitignored umbrella
# dependency reads as MASS FAILURE, never as a missing dependency, so a one-path preflight
# leaves three suites reading as shape reds. charts/base is what tests/services/radiance-
# relocation.sh p8 renders; services/proxy-local/prod is the umbrella tests/services/llama-
# cutover.sh c4 renders; charts/radiance is what charts/radiance/tests needs. Run as a loop:
# `helm dependency update` takes ONE chart argument (verified on helm v3.16.4 — the four-path
# form D33 writes as one line errors with "accepts at most 1 argument"). Vendored charts/ is
# gitignored checkout state, so this touches no tracked file.
for c in charts/llama-swap charts/base charts/radiance services/proxy-local/prod; do helm dependency update "$c"; done   # MANDATORY: without the vendored deps the suites mass-fail (charts/llama-swap alone = 134 false reds)
helm lint charts/llama-swap
helm template llama-swap charts/llama-swap --set domain=spencerslab.com --set clusterName=gpu | head -20
python3 -c "import yaml; d=yaml.safe_load(open('services/gpu/prod/values.yaml'))['llama-swap']; yaml.safe_dump(d, open('/tmp/gpu-vals.yaml','w'))"
helm template llama-swap charts/llama-swap -f /tmp/gpu-vals.yaml --set domain=spencerslab.com \
  --set clusterName=gpu --show-only templates/configmap-llama-swap.yaml   # the golden-capture render (TEST_SPEC §1)
(cd charts/llama-swap/tests && python3 -m pytest -q)                   # baseline 521 passed / 9 skipped / 0 failed
(cd charts/llama-swap/tests && python3 -m pytest -q test_radiance_peer.py test_config_parity.py \
   test_flashnext_blast_radius.py test_coexistence_wiring.py test_cf143_naming_flip.py test_catalog_contract.py)

# --- provision engine (C02)
python3 -m py_compile scripts/provision-board.py
python3 scripts/provision-board.py --fixture tests/wekan-board-provision/fixtures/ai-dev-schema2-matching.json --dry-run
python3 scripts/provision-board.py --fixture tests/wekan-board-provision/fixtures/ai-dev-schema2-labelcase.json --format text

# --- scope gates (C01 lands the admits; later chunks run these with CHUNK_BASE)
CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/gate.sh
CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/agents-md.sh
bash tests/agent-board-coord/rulesync-surface.sh
bash tests/cf140-drift/surface.sh                     # d5 guards the per-ticket admit lines

# --- vocabulary + boards + provision pin families (C02)
bash tests/cf96-lifecycle/surface.sh
bash tests/wekan-board-provision/surface.sh
bash tests/wekan-board-provision/checklist-cutover.sh
bash tests/wekan-board-provision/backfill.sh
bash tests/wekan-mcp/board-provisioning.sh
bash tests/boards-deps/surface.sh
bash tests/cf90-ledger/surface.sh                     # t8 never-add_checklist needle (C01)
bash tests/wekan-mcp/tools.sh && bash tests/wekan-mcp/skill-surface.sh
bash tests/wekan-mcp/board-context.sh                 # nests gate.sh t14

# --- routing (C03 + C04)
bash tests/pipeline-models/surface.sh
bash tests/legacy-agent-routes/surface.sh
bash tests/notes/radiance-roster.sh
bash tests/notes/radiance-runbook.sh
bash tests/services/*.sh                              # only if a services render test exists for gpu

# --- -pr lanes + Forgejo (C05)
bash tests/agent-perms/surface.sh                     # A11: pre-existing red, C05 re-pins it green
bash tests/standalone-agents/surface.sh                # S3: pre-existing red, C05 re-pins it green
bash tests/agent-dev-deploy/surface.sh                 # t2: pre-existing red, C05 flips green BY LANDING the ruling
bash tests/pipeline-push-pr/surface.sh
bash tests/kickoff-branch/script.sh                    # the scoped-script grant style C05 deliberately does NOT add (regression guard)

# --- reconcile + scheduler (C06, C07)
bash tests/card-reconcile/surface.sh
bash tests/dispatcher/surface.sh                       # 31 arms of reconcile doctrine
bash tests/noop-marker/surface.sh                      # N8 pins the loop-file model row
bash tests/provider-loops/surface.sh                   # t1/t3 pin the loop frontmatter; t6 nests gate.sh
bash tests/multi-repo/hourly-board-check.sh
bash tests/cf140-{intake,handoff,retire,ad73}/surface.sh
bash tests/agent-narratives/surface.sh && bash tests/coord-inwork/surface.sh

# --- new suites (written by agent-test before any dev)
bash tests/cf178-checklist-law/surface.sh              # C01 arms L1-L6
bash tests/cf178-vocabulary/surface.sh                 # C02 arms V1-V10
bash tests/cf178-hop/surface.sh                        # C03 arms H1-H5
bash tests/cf178-model-routes/surface.sh               # C04 arms R1-R8
bash tests/cf178-pr-lane/surface.sh                    # C05 arms P1-P7; C08 adds docs arms P8-P9
bash tests/cf178-reconcile/surface.sh                  # C06 arms K1-K8
bash tests/cf178-loops/surface.sh                      # C07 arms S1-S5

# --- quality gate on every touched file
npx --yes aislop@0.24.0 ci --changes
```

**Baseline at plan time** (branch `cf-178-…` @ `c34c5e88d`; plan folder present but unadmitted; `helm dependency update` run once):

- **Green:** `pipeline-models 9`, `cf96-lifecycle 7`, `cf96-{siblings 4, coord 6}`, `wekan-board-provision/{surface 16, checklist-cutover 11, backfill 8}`, `cf90-ledger 8`, `card-reconcile 6`, `legacy-agent-routes 7`, `cf140-drift 5`, `cf140-{forge 4, handoff 3, intake 7}`, `boards-deps 14`, `dispatcher 31`, `coord-inwork 9`, `agent-explore 6`, `agent-narratives 12`, `kickoff-branch/{script 8, surface 7}`, `notes/{radiance-roster 5, …}`, `wekan-mcp/{tools 10, skill-surface 8, board-provisioning 9, card-details 5, card-activities 9, create-list 6, dependencies 11, preload-folds 7, rest-overview-v102 8, slug-stack 5}`, `charts/llama-swap/tests` **521 passed / 9 skipped**.
- **Red from this ticket's unadmitted plan folder** — C01's three admit lines flip all of them: `agent-board-coord/{gate.sh t14, agents-md.sh c7, rulesync-surface.sh c8}` and, through t14, `provider-loops t6`, `wekan-mcp/board-context t6`, `wekan-mcp/create-card-position t18`.
- **Red that C05 turns green (owner rulings, not this ticket's defects):** `agent-dev-deploy t2` demands `agent-dev-deploy-pr` carry `git add *`/`git commit *` **allow** (it reports the deny as the delta); `agent-perms A11` and `standalone-agents S3` still encode cf-76 D7's deny posture for `agent-dev-pr`, which the **2026-12-04** owner ruling already flipped. All three are un-shipped pin work that rulings 9/10 complete.
- **Pre-existing reds that stay red** (each names a file this plan never edits): `noop-marker N3` + `cf140-retire j9` (the `pipelineNoop` seam in `card-runner/{reconcile,registry}.ts`), `pipeline-push-pr P3` (a `ci-on-push` needle), `cf140-ad73 a2`, `cf96-deploy t3`, `cf96-tz t3`, `handoff H9`, `notes/{cf160-pointers, radiance-q27-boot, radiance-runbook}`, `multi-repo/{ha-overlay-agents, mosquitto-chart, port-*}` (external-HEAD pins), `pipeline-gates t4`, `templates/coder-*`. A chunk may not "fix" one outside its Files in scope.
  **Corrected 2026-12-07 (D29(2), confirmed by experiment in D30/D38): this whole list was captured on an *un-vendored* working tree, so it is partly a snapshot of that checkout's state, not a set of intentional reds — the final whole-plan review must RE-DERIVE it on a fully vendored tree (four-path preflight above) rather than inherit it.** An inherited red risks being read as a real defect; worse, a real defect risks being waved through as "pre-existing". D29(2) already identified `notes/radiance-runbook` and `notes/radiance-q27-boot` in the list above as the same vendored-dependency class — they stay listed pending that re-derivation, which is exactly why it is a review leg and not a plan-time edit.
- **False red to avoid:** `charts/llama-swap/tests` reports **134 failures** unless `helm dependency update charts/llama-swap` has run in that checkout. Never read that as drift. **Corrected 2026-12-07 (D33):** the same trap is not chart-specific — it fires on any un-vendored umbrella, including `charts/base`, `charts/radiance` and the `services/proxy-local/prod` umbrella, so the preflight is four paths (see Commands).
- **Never-real reds, retired 2026-12-07 (D30 + D33; class named by D29(2)):** `services/radiance-relocation` **p8** and `services/llama-cutover` **c4** — recorded as pre-existing reds at plan time in `DECISIONS.md` P22 and repeated in `chunks/C03.md` AC6 — were **never shape reds**. Both render legs stand up `services/proxy-local/prod` as a standalone chart whose `charts/` is empty (`found in Chart.yaml, but missing in charts/ directory: external-dns, app-template ×6`); the four-path preflight turns both fully green (**8 ok** and **5 ok**, exit 0) with **no suite edited and no tracked file changed** — vendoring is gitignored checkout state. Proven twice: once by the dev lane, once independently by the reviewer in a separate base worktree. The entries are kept as a dated record rather than deleted: the plan is the record of what was believed at `c34c5e88d`, and a silent erasure would hide the trap from the next reader.

## Chunks

| id | title | size | wave | depends_on | why the dependency |
|----|-------|------|------|------------|--------------------|
| C01 | Never hand-create card checklists, never tick un-requested (+ the ticket's scope admits) | M | 1 | [] | nothing precedes it; it unblocks every later chunk's scope gate by admitting the plan folder |
| C02 | Checklist vocabulary: merged kickoff + reinstated Pre/Post Plan Research + the two drops + artifact + runbook + consumer sweep | L | 2 | [C01] | edits the same `boards` passages C01 rewrites, and the Model(s) row C01 clears is the row whose spec/artifact twin C02 moves; parity pins force one commit |
| C03 | GitOps: make the radiance hop honest (`peers.radiance.models` ↔ `.proxy` atomic, evidence-file-first, Helm-validated) — **corrected 2026-12-07 (D35): what actually landed is a DELETE, not a repoint. `peers.radiance` is RETIRED by owner ruling; `peers.radiance-long-context` is the sole provider of the honest id, so no hop remains to repoint and rank 5 is empty (D39). The wording in this row is the plan-time frame.** | M | 2 | [C01] | needs only C01's admits; touches `services/` + `charts/llama-swap/tests/` and zero `.rulesync/**`, so it is independent of C02 |
| C04 | Prose routing durability: alias→id routes, discovery-first, inherit-on-blank, `resolved_models` + live `limit.context`, dead `model:` rows deleted | M | 3 | [C01, C02, C03] | the alias table's winner and the runner/context figures must be the ids C03 actually makes serve, and must agree with the Model(s)/blank-default rows C01/C02 reshaped |
| C05 | `-pr` lanes unlocked: cf-76 D7 changed (deploy-pr commits), the permission rows that make the existing Forgejo credential usable, `pipeline-push-pr` re-pointed; push/PR leg stays USER-OWNED | L | 3 | [C01, C02] | edits the `-pr`/`-deploy` subagent permission blocks C02's name sweep touches (twin churn), and nothing in C03/C04 |
| C06 | Reconcile tuning: dynamic WeKan concurrency cap (default 1) + the `Pipelines` pickup filter, stickiness, current-model duty, board-read clarity, coord→reconcile verdict | M | 4 | [C01, C02, C04] | the cap/stickiness/filter text and the model duty land in the `boards` Reconcile + pickup sections C01/C02 reshaped, and the duty cites C04's resolution rule |
| C07 | Scheduled-loop lane: retire `pipeline-worker.md` in-repo, fix both runner rows, sync `AGENTS.md`; one fingerprint rotation (owner re-approves) | M | 4 | [C03, C04] | writes the served id C03 restores into both loop files and into the rules prose C04 just re-cut; kept separate from C06 so all `.agents/loops/**` edits — and therefore exactly one fingerprint rotation — sit in one commit |
| C08 | Follow-up cards (R3 Route A, `delete_checklist`, two upstream filings, drift job) + owner-owned legs dossier + ask-coverage | M | 5 | [C01, C02, C03, C04, C05, C06, C07] | it records the verdicts every other chunk produced and carries the ids/paths they landed |

## Wave order

1. **C01** — the law + the three scope admits (every later chunk's gate reads through it).
2. **C02**, then **C03** — independent (disjoint files); run in id order.
3. **C04**, then **C05** — C05 does not read C04's output; run in id order.
4. **C06**, then **C07** — disjoint surfaces (`boards` Reconcile + reconciler body vs the two loop files + rules prose); C07 is the only chunk that touches `.agents/loops/**`.
5. **C08** — cards, dossier, coverage.

## In-scope vs follow-up-card split

**In scope:** the never-`add_checklist`/never-tick law (C01); the owner-ruled vocabulary + artifact + runbook (C02); the `peers.radiance` honest-id fix with Helm validation (C03); alias routes + inherit + `resolved_models` + `limit.context` + dead-row deletion (C04); the `-pr` permission repair with cf-76 D7 changed and the Forgejo contract re-pointed (C05); the dynamic cap + stickiness + model duty + clarity (C06); the loop-file retirement + runner rows (C07); card payloads + dossier (C08).

**Follow-up cards — ruling 1 says CREATE them (owner directive overrides the unchecked stage bit, which C02 deletes anyway):**

| card | content anchor | why a card and not a chunk |
|---|---|---|
| **F-A** DDP write leg in `wekan-mcp` (`apply_rules`, `update_rule_actions`) | R3 Route A: `wekan_mcp/ddp.py` ~250–350 lines + ~120–150 lines of two `@_write_tool`s, one dep `websocket-client`, resume with the already-minted token; **extras become writable, auto-TICK stays impossible** (the typo is in the execution path) | `containers/` code + image rebuild + ToolHive redeploy; the tier table moves 41→43 and six doc/pin sites follow |
| **F-B** `delete_checklist` verb on `wekan-mcp` | **Load-bearing** after ruling 19: the owner will not hand-run REST, so AD-177's four ghosts stay until this ships | same container surface; C01's text already documents the limit honestly meanwhile |
| **F-C** Upstream filings ×2 | the 3-token `checkListId` fix and the extras-over-REST request — **both proven never filed** (R1 [S15], R3 Q4(c)) | filed against wekan/wekan, not this repo |
| **F-D** Read-only rules-drift alert job | R1 implication 5: `GET` the rules, diff vs git, alert; never apply | needs a `wkp_` read PAT mint (ruling 11) + `.forgejo` surface this card's Services list did not check |

Also named, **not** carded (they are owner acts, listed in C08's dossier): the `loopFingerprint` re-approval + scheduler hygiene (D11), scaling a parked radiance lane if the owner ever wants `qwen3.8-27b-radiance` (ruling 7), and the D28/D35 "public id rides a repointed hop" practice that R2 proved unsound — now corrected for `radiance` by C03, and worth a standing note if the owner wants it as policy.

## Risks / assumptions

- **Two owner reversals are implemented, not argued.** Reinstating `Pre Plan Research`/`Post Plan Research` **reverses cf-124's retirement** of the research-round names, and dropping `Human in the Loop` + `Follow-up cards created` from Lifecycle **reverses the 13-name mirror's Lifecycle half** (the HITL *checklist* stays — it supplies stop points). Both are recorded in DECISIONS as owner-authorised with the cf-124 and mirror citations, so a later reader finds the authority instead of rediscovering a contradiction.
- **`Follow-up cards created` stops being a stage bit** (ruling 3). The `boards` follow-up protocol must be re-anchored to description/directive-driven creation in C02, and the run's own cards (C08) are created on the owner's directive — that is the ruling's live proof, so the text must not still say "unchecked → create none".
- **The Helm suite lies without the vendored dependency** (134 false reds). The recipe is in Commands and in C03; a reviewer who skips it will report a broken chart lane.
- **The cap is dynamic by owner demand (ruling 14) and defaults to `1`.** A human-owned `Pipeline Control` card in **Inbox** carries `pipeline_cap: <int>` (default **1**, clamp `1–10`, never `0`, `cap_source` reported) plus a **`Pipelines` checklist** enumerated from the board's live `Pipeline:` labels, and **one `get_card_details`** answers both — read only on a tick that could spawn. A cap of 1 is a **deliberate tightening** of today's unbounded walk, so the tick report must make "one pipeline at a time, by owner choice" readable and a quiet board must never read as a stall. The filter **fails open**: an unreadable control card or checklist means every pipeline is active (`pipeline_filter=all-active`), and a card with no `Pipeline:` label is never gated — a broken read that froze intake would be worse than no filter. Context keeps only the named fallback, and says so.
- **`Pipeline:` labels gain exactly one engine-facing role, and it is a gate, not an identity.** Ruling round 2 makes the control card's checklist a **pickup filter** in the same family as the `Repo:` filter: it decides whether a card may *start*, nothing else. It is **not** a claim, registration, grouping or track identity — `pipeline_claim` stays keyed on the card alone, and cf-140 C17 plus the "No tracks" law stand untouched. C02 owns the doctrine sentence in `boards` Board facts and C06 owns the pickup step, so neither chunk may claim both "no meaning anywhere" and "gates pickup"; the two suites check the pairing.
- **C03 changes the id that everything else must name.** After the hop is honest, the only served radiance id is `qwen3.8-flash-next-radiance-long-context`; C04's alias table and C07's runner rows follow it. Landing C03 without C04/C07 leaves prose naming a now-unroutable public id — the same shape as today, strictly no worse, which is why the split is safe.
- **D10 correction is load-bearing for C05's honesty.** A Forgejo PAT exists and authenticates (`/api/v1/user`, `/version`, `/pulls` → 200, via `git-credential-openchamber` + `credential.usehttppath=true`); what was missing is an HTTP grant, a PR CLI (`gh` **and** `tea` are both uninstalled here) and a ruled contract. Per OQ-22 the fix is therefore **row repair, not a tool**: no `scripts/forgejo-pr.sh`, no wrapper, no mint — two narrow allows after the blocking baselines (the coord-pr `action:'*'` deny; the `shell '*' → ask` rows at `agent-dev-pr.md:137`, `agent-dev-deploy-pr.md:120`, `code-pr.md:66`), with **git push options** probed first because they may need no new row at all. Whether the instance accepts push options is **not yet verified** (the probe is user-owned), so the skill ships both routes and labels the create path "documented, not verified" until a human runs it. cf-140 **O4**'s "no Forgejo PAT exists or is used" premise is contradicted by that evidence and is flagged for re-wording, not silently inherited.
- **R3's caveat must ride every artifact of F-A**: DDP makes extras *writable*; a `checkItem` extra still fires as a silent no-op, so auto-tick stays impossible on any released WeKan. Card scope is checklist creation/vocabulary automation, never ticking.

## Open questions

**No question is open.** All 19 original OQs were answered in ruling round 1, and OQ-20/21/22 were answered in ruling round 2 (`DECISIONS.md` → "Owner ruling round 2", D13): the cap lives on the WeKan `Pipeline Control` card with default **1** and a `Pipelines` **pickup filter**; the served id is `gpu-ai/qwen3.8-flash-next-radiance-long-context` everywhere; and the Forgejo work is a **permission repair**, not a script. What follows are the residual best guesses this plan made while implementing those answers — recorded so a reviewer can overturn one without re-opening a ruling.

| # | Residual guess | Best guess taken | Impact if wrong |
|---|---|---|---|
| G-1 | **Unlabelled cards under the new pickup filter.** The ruling says a card may start only while *its* `Pipeline:` label is checked; it does not say what happens to a card with no `Pipeline:` label at all. | **Ungated** — a card with no `Pipeline:` label is always pickable (gating it would silently starve most of the board, including several cards this pipeline still owes). A label that exists on a card but is **missing from the checklist** counts active and is named in the tick report so the owner adds the item. | If the owner wants unlabelled cards held instead, that is one sentence in C06's pickup step plus one test arm; the filter's fail-open rule for *unreadable* state stays either way. |
| G-2 | **Agents toggling the `Pipelines` checklist** vs C01's never-tick law. | The checklist is an owner-requested operational switch, so an agent may toggle it **only on explicit owner direction**; C01's law keeps governing a *card's* five answer checklists. Both chunks state the two halves in one breath so they read as one rule. | If the owner wants it human-toggled only, delete the agent half of the sentence in C06 and C01; nothing else moves. |
| G-3 | **Push options vs the API row.** Forgejo/Gitea normally accept `git push -o title=… -o base=main`, but this instance's setting is unverified and this run may not probe it. | Ship **both** routes in `pipeline-push-pr`, push options first, and label the create path **"documented, not verified"** until a human runs the probe (the command is in C05's USER-OWNED block). | If options are disabled server-side, the API row is the only route and the skill drops route 3a — a text deletion, no new work. |
| G-4 | **Shell matcher and piped commands.** Grants match a command **string**, and `git *` is allowed on the coord-pr twins, so a string beginning with an allowed verb may or may not reach a denied verb behind a pipe. | C05 runs one **network-free** probe, records the answer in `VERIFY-pr-lane.md`, and if a smuggle exists reports it to the owner as a grant-design finding — it never builds a mechanism on it. | If a smuggle is real, the owner may want narrower git rows later; this plan does not change git rows beyond ruling 9. |
| G-5 | **Where `Pipelines` lives in the vocabulary texts.** It is not one of the five standard sets and is not provisioned by the createCard rule. | C02 adds it to **no** engine/artifact/backfill surface, mentions it once in `boards` Board facts as the named exception, and C06/C08 own its mechanics; the plan's five-checklists law keeps saying "five". | If the owner wants the control card's checklist governed by the repo spec, that is a deliberate second spec surface and a new pin family — a fresh ruling, not this plan. |

## Commands coverage per chunk (for `agent-test` and review)

| chunk | its own suite | must-also-run families |
|---|---|---|
| C01 | `cf178-checklist-law` (L1–L6) | `cf90-ledger`, `wekan-mcp/{tools,skill-surface}`, `boards-deps`, the three scope gates, `cf140-drift` |
| C02 | `cf178-vocabulary` (V1–V10) | `cf96-lifecycle`, `wekan-board-provision/{surface,checklist-cutover,backfill}`, `wekan-mcp/board-provisioning`, `agent-board-coord/{rulesync-surface,agents-md,gate}`, `dispatcher`, `agent-narratives`, `noop-marker`, `coord-inwork` |
| C03 | `cf178-hop` (H1–H5) | `charts/llama-swap/tests` (pytest, dep vendored), `helm lint`/`template`, `notes/radiance-*`, `services` renders if present |
| C04 | `cf178-model-routes` (R1–R8) | `pipeline-models`, `legacy-agent-routes`, `agent-board-coord/rulesync-surface`, `provider-loops`, `card-reconcile`, `noop-marker` |
| C05 | `cf178-pr-lane` (P1–P7) | `agent-perms`, `standalone-agents`, `agent-dev-deploy`, `pipeline-push-pr`, `kickoff-branch/script`, `agent-board-coord/{gate,agents-md,rulesync-surface}` |
| C06 | `cf178-reconcile` (K1–K8) | `card-reconcile`, `dispatcher`, `boards-deps`, `cf140/{intake,handoff,retire}`, `wekan-mcp/{skill-surface,board-context}`, `cf96-siblings` |
| C07 | `cf178-loops` (S1–S5) | `provider-loops`, `noop-marker`, `cf140-drift`, `legacy-agent-routes`, `agent-board-coord/agents-md` (AGENTS.md parity), `multi-repo/hourly-board-check` |
| C08 | `cf178-pr-lane` docs arms (P8–P9) | `cf140-ad73`, the three scope gates; `aislop ci --changes` |
