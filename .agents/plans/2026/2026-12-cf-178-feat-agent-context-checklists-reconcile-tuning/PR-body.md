# feat(agent-context): never hand-create card checklists; reconcile/coord tuning (AD-178)

Board card **AD-178** (`cf-178-feat-agent-context-checklists-reconcile-tuning`). Eight
chunks, waves 1–5, run board-driven with the coordinator as sole committer.

## Summary

The run was triggered by a real board mistake: a session created a card and then
hand-added the five standard checklists, not knowing the board's `createCard` rule already
provisions them — producing four duplicates that the MCP surface could not delete, only
empty. Four things changed:

1. **The prevention law.** One authority sentence in the `boards` skill's Board facts
   bullet: an agent **never** hand-creates one of the standard five checklists, and
   **never** ticks a checklist item the human did not ask for (the `default_checked`
   convenience default is removed from the kickoff path — a blank `Model(s)` already routes
   without mutating the card). Every other home cites it. C01.
2. **The vocabulary is realigned to the live 12/9 generation**, carrying two
   **owner-authorised reversals** (below), and the board-rules artifact was regenerated to
   match. C02, C04.
3. **Reconcile tuning.** The concurrency cap is a **WeKan read**, not a context constant:
   one human-owned `Pipeline Control` card in Inbox, machine line `pipeline_cap: <int>`,
   clamp `1–10`, `PIPELINE_CAP_DEFAULT = 1`, **fail-open** pickup filter, read once and only
   on a spawn decision; plus the `Pipelines` pickup filter, running-set-first stickiness, and
   the model duty (blank `Model(s)` = pass no model, so inheritance cannot drift). C06, C07.
4. **The model route is made honest and the PR contract is built, then measured.**
   `peers.radiance` is retired per owner ruling D35 rather than left advertising an id it
   does not serve; the Forgejo push/PR contract exists, narrowly — and both probes it
   deferred have since run, so the contract now says what this build does: **it accepts a
   push option and ignores it** (D87), while the pinned API prefix **works in a single
   call** — PR #192 was opened that way by an `agent-dev-pr` lane on the owner's
   instruction (D88). Route 2 therefore stays closed to runs as an
   **owner policy, not a technical limit**, and whether to narrow the grant that makes it
   reachable is an owner decision (rulings 10 + 19). C03, C05, corrected by D87 and D88.

Four follow-up card payloads plus the control-card payload — **five in all** — are authored
here (`FOLLOW-UP-CARD-A…D`, `CONTROL-CARD-pipeline-cap.md`). **No chunk wrote to the board**;
the coordinator created all five after C08 was gated (2026-12-08) and records the read-back in
`STATE.json` → `chunks.C08.cards_created_on_board`.

## Merge status (2026-12-08)

**`main` was merged into this branch at merge commit `cca1f4ed0` (parents `b7de32467` +
`5b968ceb7`) — a merge, not a rebase, by owner ruling.** The branch was already published at that
point with **128** commits (`git rev-list --count c34c5e88d..b7de32467`; `c34c5e88d` is the kickoff
fork), and a rebase rewrites all of them and then needs a forced update of the ticket branch. The
merge leaves every published commit byte-identical and moves the tip with one new commit, so no
force and no history rewrite is in play anywhere on this PR.

**6 files / 9 hunks conflicted, and each resolved as a genuine union, not a choice.** The branch
retired the `peers.radiance` hop (owner ruling D35) while `main` added the `radiance-q435` lane, so
the merged tree carries both intents: `services/gpu/prod/values.yaml` and
`charts/llama-swap/tests/golden/gpu.config.yaml` — the two files that hold the topology —
auto-merged and carry the same **8 peers** (`strata`, `radiance-q27`, `radiance-flash-tp1`,
`radiance-q27-tp2`, `radiance-q27-i4r`, `radiance-i4r`, `radiance-long-context`, `radiance-q435`,
with `peers.radiance` absent, as D35 requires). All nine conflicts sit in the test and prose layers
that hard-code that key set, and every one reduced to the same rule: adopt `main`'s structure (the
derived lane-ladder machinery plus the q435 addition) and drop the literal `"radiance"` key —
9 − 1 = 8 = the merged bytes.

**Verified outcome, re-read for this body:** `mergeable: true`, `state: open`, `merged: false`,
head `5a6133532`, base `main` at `5b968ceb7`, **136** changed files — read back anonymously from
`GET …/api/v1/repos/CuratedForest/SpencersLab/pulls/192` and matched against local objects:
`git diff --name-only main...HEAD | wc -l` → **136**, `git rev-list --count main..HEAD` → **131**
(the merge commit plus the two docs commits that followed it are included),
`git merge-base main HEAD` → `5b968ceb7`, `git rev-list --count HEAD..main` → **0** — and that zero
is what flipped `mergeable` from `false` to `true`. `git rev-parse HEAD` and
`git rev-parse origin/cf-178-feat-agent-context-checklists-reconcile-tuning` both read
`5a6133532`, so the server's head is the local tip; the commit that lands this body sits one past
it and the read-back will name that sha once it is published. On the merged tree
`python3 -m pytest charts/llama-swap/tests -q` is **530 passed / 9 skipped** — zero delta from the
pre-merge baseline — and `bash tests/pipeline-models/surface.sh` is **9 ok** with `main`'s eighth
lane inside its floors table.

**Inherited reds, so a reviewer comparing suite counts does not blame the merge:**
`tests/services/forgejo-renovate.sh` t8 is green-to-red across the merge but is red on pure `main`
at `5b968ceb7` itself (that ref's coder-template-pins round, `d787fdbce`, took `customManagers`
from 13 legs to 14 without re-pinning t8's expected 13), and the same class covers `tests/renovate/services-values-pins.sh`
v5 (17 image lines vs the pinned 16), `tests/services/dev-mcp-fleet.sh` t7
(`playwright/mcp:v0.0.83` vs the pinned `v0.0.78`) and
`tests/renovate/kubernetes-mcp-version-floor.sh` k2 (12 `packageRules` vs the pinned 8) — this
branch moves no `image:` ref in `services/` and no rule in `renovate.json`, which is byte-identical
to `main` here, so this PR does not fix main-side pin drift.

## Chunks

| chunk | scope | verdict |
|---|---|---|
| **C01** | the card-creation + ticking law (single authority + cites), per-ticket scope admits | **APPROVED**, 1 dev round / 1 review round — AC1–AC6 met, 3 minors routed, none gating |
| **C02** | vocabulary at the live 12/9 generation, six consumer homes, rules artifact, consumer name sweep | **done** — round 1 was CHANGES_REQUESTED for one validation-at-fault item (routed to the test lane, implementation passed on all 7 judged points); closed with `m7` re-pinned, `kickoff-branch/surface` 7 ok, `cf178-vocabulary` 12 ok |
| **C03** | `services/gpu/prod/values.yaml`: make the `radiance` hop honest → `peers.radiance` retired under D35 | **APPROVED (round 2)** — round 1's blocker B1 ruled by the owner as D35; survivor set verified mechanically (7 peers / 11 ids / 0 duplicates, every surviving peer dict byte-equal to its pre-C03 self) |
| **C04** | routing prose (routes not ids), git-as-record for the rules artifact, dead-control repair family | **APPROVED (round 2)** + hardening landed and coord-verified line-by-line; reviewer independently blinded all seven controls (7/7 reddened, each naming its own needle) |
| **C05** | the Forgejo PR lane: grants, `pipeline-push-pr` re-point, `VERIFY-pr-lane.md` | **APPROVED (round 6)** — the last clause fixed in `0045aa0d7`, rows byte-identical at three revisions, matcher table unchanged |
| **C06** | the cap (WeKan read) + `Pipelines` pickup filter + stickiness + model duty + board-read clarity | **APPROVED (round 1)** — all 8 ACs confirmed by direct reading of the shipped text, nothing held |
| **C07** | loop-file retirement + runner rows + fingerprint hazard stated out loud | **DONE — gated** — implementation approved round 1; its three validation faults fixed in `c91ee1ab6`, each with plant evidence |
| **C08** | the four follow-up + one control card payloads (five in all), the owner-legs dossier, ask coverage, the PR artefacts | this PR |

## Two owner-authorised vocabulary reversals

Both are **reversals of recorded decisions, made by the owner in-session**, not drift —
they are listed here so a reviewer does not "fix" them back.

- **Ruling 2 — `Pre Plan Research` + `Post Plan Research` reinstated**, reversing cf-124's
  retirement of that pair. The `boards` Transition section keeps cf-124's reasoning beside
  the reinstatement, and every consumer that gates on the stage names was re-pinned in the
  same chunk.
- **Ruling 3 — `Human in the Loop` and `Follow-up cards created` dropped as Lifecycle stage
  names** (12 → 10, then back to 12 with ruling 2's pair re-added). The **HITL mirror
  checklist stays** — it supplies stop points — and `Follow-up cards created` as a stage
  *bit* dies, which is why this ticket created its follow-up cards from the description and
  the owner's directive rather than from a checked box.

Two further reversals live outside the vocabulary: **ruling 9** (cf-76 D7's commit deny for
`agent-dev-deploy-pr` — flipped in place, `push main` and every force spelling still denied)
and **ruling 14** (the plan's own cap-in-context constant, rejected outright in favour of a
WeKan read).

## Validation evidence

Suite counts below are the counts **recorded by the lanes that ran them**, at the revisions
named; the Helm commands are the ones actually executed in this worktree (no docker daemon
exists in agent sessions, so anything requiring one is CI-deferred by design).

**Shell suites.** Run as `bash tests/<suite>/surface.sh`, or as `bash tests/<dir>/<file>.sh`
where the entry already carries its `.sh` path. `PATH=$HOME/.local/bin:$PATH` throughout.

**Figures are point-in-time as of `b8285ce6b`**, re-measured for this body (the commit that
lands it is one past). Both counts move with every later commit, so anyone re-running this
table refreshes them first, with the commands, at the revision they are reading:
`git rev-list --count main..HEAD` → **120**, identical to `git rev-list --count
c34c5e88d..HEAD` (`c34c5e88d` = `git merge-base main HEAD`); `git diff --name-only
main...HEAD | wc -l` → **135** changed paths; and the per-suite PASS line for each tally.
`main` (`bbb97814e`) has moved **31** commits since that merge-base (`git rev-list --count
HEAD..main`), so this PR's diff is the three-dot range, not a two-dot one. Every suite named
below was re-run in full at this revision; the ones this round re-ran command by command are
`cf178-pr-lane` **31 ok**, `cf178-reconcile` **15 ok**, `cf178-loops` **6 ok**,
`agent-dev-deploy` **6 ok**, `agent-board-coord/rulesync-surface` **27 ok** (and **exit 2**
with `CHUNK_BASE` unset — its own vacuity floor), `cf178-model-routes` **12 ok**, and
`tests/pipeline-push-pr` **10 ok**.

**Re-measured 2026-12-08 at the merged tip `5a6133532`; the paragraph above stands at its own
dated revision and is kept as written.** `git rev-list --count main..HEAD` → **131** = the 120
above + the 8 docs commits that followed `b8285ce6b` + the merge commit + the 2 after it.
`git merge-base main HEAD` → **`5b968ceb7`** = `main`'s own tip (because `main` was merged in), so
`git rev-list --count HEAD..main` → **0**, the "31 commits past the merge-base" state is gone, and
the two-dot and three-dot ranges now name the same set.
`git diff --name-only main...HEAD | wc -l` → **136**, one path above the 135 recorded above: the
addition is
`.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/EXPLORE-wekan-503-diagnosis.md`,
grounded by diffing the two path lists (`d65749bcc` added that file after `b8285ce6b`, and no path
left the set) rather than inferred. Suites re-run on the merged tree for this round:
`cf178-pr-lane` **31 ok** with **P8 7 / P9 9 / P10 5** standalone, `tests/pipeline-push-pr`
**10 ok**, `agent-board-coord/rulesync-surface` **27 ok** (bare → exit 2), `pipeline-models`
**9 ok**, `charts/llama-swap` **530 passed / 9 skipped**.

| suite | result |
|---|---|
| `cf178-checklist-law` | 7 ok, L1–L6 green, both mutant controls biting |
| `cf178-vocabulary` | 12 ok, V1 self-contained |
| `cf178-hop` | 13 → **16 ok**, arms H0–H7 individually green |
| `cf178-model-routes` | 0 ok (died at arm 1) → **12 ok** after the dead-control repair (re-measured in this fix round) |
| `cf178-pr-lane` | P1–P7 **10 ok** at C05's round (+ P7 standalone 1 ok); C08's test round added P8 7 / P9 9 / P10 5 — **full run 31 ok** at `b8285ce6b`, no designed-red arm left |
| `cf178-reconcile` / `cf178-loops` | **15 ok** / **6 ok** at `b8285ce6b`; K1–K8 and S1–S5 green, K1 census re-scoped off `.agents` |
| `agent-board-coord/{gate,agents-md,rulesync-surface}` | 23 ok / 14 ok / **27 ok** (re-measured in this fix round; the table previously said 29) |
| `agent-perms`, `standalone-agents`, `coord-inwork`, `wekan-mcp/board-context.sh`, `wekan-mcp/create-card-position.sh`, `agent-dev-deploy` | 24 / 12 / 9 / 8 / 20 / 6 ok |
| `legacy-agent-routes`, `pipeline-models` | 1 ok (silent death at t2) → **7 ok**; M1–M9 all exercised |
| TypeScript lane | `node --test tests/opencode/*.test.ts` — 524/1 pre-fix → **525/525**, re-pinned to the body hash; `tsc` gate clean |

**Helm / chart lane, commands actually run:**

```bash
PATH=$HOME/.local/bin:$PATH helm lint charts/llama-swap            # pass
PATH=$HOME/.local/bin:$PATH helm template charts/llama-swap        # pass
python3 -m pytest charts/llama-swap/tests -q   # 530 collected: 5F/516P/9s -> 0F/530P/9s
python3 -m pytest charts/radiance/tests -q     # 392 passed, unchanged
helm dependency update services/proxy-local/prod                   # the D29 missing-vendored-dep fix
# services suites: 40 / 8 / 5 ok (radiance-relocation, llama-cutover, and the third)
```

C03's inertness proof is a byte comparison, not an opinion: `helm template` of the current
values against `git show HEAD:` values produced **byte-identical ConfigMap manifests**
(35,539-byte `config.yaml` equal on both sides, 7 peers both sides) — a comment move moved
zero rendered bytes.

**Quality gate.** `npx --yes aislop@0.24.0 ci --changes --base main` → **exit 0, score 100
(Healthy), 0 errors, 1 warning + 1 info** (both `style-policy`, medium confidence, the
pre-existing `scripts/provision-board.py` formatter item already recorded in C03's run).
Re-run for this body at `b8285ce6b`: still **0 errors** and **165 files** — my two
post-C08 commits edit files already inside that set (the `pipeline-push-pr` skill pair and
ticket-folder artefacts), so no path entered or left the diff. Re-run again 2026-12-08 on the
merged tree (`5a6133532`, this addendum in the working tree): **identical — exit 0, score 100
(Healthy), 0 errors, 1 warning + 1 info, 165 supported files**, even though the merge moved the
diff base to `main`'s own tip (`5b968ceb7`): this round edits two markdown artefacts, which the
gate does not grade.
**Caveat, stated rather than hidden:** `--changes --base main` grades the **entire
120-commit branch diff (as of `b8285ce6b`) — 165 supported files** — not this chunk's paths,
so it is a whole-branch floor check, not a C08-scoped one; and it is a *score-and-errors*
gate, so a green run does not certify the 165 files' content.

**Scope.** **120 commits, all `cf-178`** — `git rev-list --count main..HEAD` = 120 at
`b8285ce6b`, and **0 of those subjects lacks `cf-178`** (`git log --format=%s main..HEAD`,
counted line by line; the commit that lands this body makes it 121). **Dated correction
2026-12-08:** at `5a6133532` the count is **131** and exactly **1** subject lacks the `cf-178`
marker — `babb960f8`, the `pipeline-push-pr` contract fix, whose subject names the D88 ruling
instead of the ticket while editing that skill pair on this ticket's instruction — so "0 of 120"
holds only at `b8285ce6b`. Re-checked against `main` at `5b968ceb7` as well: `git log --grep=cf-178
5b968ceb7` is empty, `git ls-tree -r 5b968ceb7 -- tests/` holds **0** `cf178` paths, and
`pipeline_cap` occurs **0** times in that ref's `.rulesync/skills/boards/SKILL.md` (this branch:
2, mirrored 2) — the merge moved `main` into the branch only, never the reverse. Measured against local
`main` (`bbb97814e`) **and** the remote-tracking `origin/main` (`5b6312398`) in this round —
both read from local objects, no network — **no cf-178 commit and no cf-178 file is on
either**: `git ls-tree -r <ref> -- tests/` has 0 `cf178` paths on both, `pipeline_cap` occurs
0 times in each ref's `.rulesync/skills/boards/SKILL.md` (this branch: 2, mirrored 2 in
`.opencode/skills/boards/SKILL.md`), and `git log --grep=cf-178 <ref>` is empty on both. So
this PR carries the whole ticket. **C08's authored files are 9, all inside the ticket folder**
(`git show --name-only` over its 13 commits: the four follow-up cards, the control card,
`OWNER-ESCALATIONS.md`, `ASK-COVERAGE.md`, `PR-body.md`, `PR-body.json`), **and C08's own test
lane adds three commits touching one file outside it — `tests/cf178-pr-lane/surface.sh`
(`04a4fbea0`, `ab656e804`, `beb09b00f`), the suite that pins C08's own artefacts.**
`.rulesync/**` is untouched by C08 and its docs-currency check found no `AGENTS.md` line to
add — C08 adds no MCP server, no skill and no `scripts/` file. The
`.rulesync/skills/pipeline-push-pr/SKILL.md` change this PR also carries is C05's contract,
re-worded twice after C08: once for the measured push-option answer (D87), once to correct
that round's Route-2 overreach to *works — measured, owner-policy-only* (D88).

## Owner-owned legs (full detail in `OWNER-ESCALATIONS.md`)

1. **`loopFingerprint` re-approval — the hourly walk is STOPPED since `dbd5c3e6c`** and no
   repo action unblocks it. Until it is approved nobody may claim the walk is live; a manual
   `/pipeline-boards` run works meanwhile. Keep `pipeline-worker` un-enabled (D11: both files
   fired the same hourly slot on 2026-12-04 04:00 UTC).
2. **PR — opened by an agent lane on the owner's instruction; the decisions around it are
   the owner's.** Both probes `pipeline-push-pr` had left open have now run. **Route 1:**
   `git push -u origin <branch> -o title="…"` succeeded and the push option was **silently
   ignored** — the server's reply offered a PR link and the open-PR list read back
   unchanged, no error, no rejection — so Route 1 is measured and unavailable on this build
   (D87). **Route 2:** the documented two-step captured-variable form does fail (shell
   state does not survive between calls), but the single-call inline form works — **PR #192
   was opened by an `agent-dev-pr` lane on the owner's instruction** at
   `https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/192`, read back as head
   `cf-178-feat-agent-context-checklists-reconcile-tuning` at `bf8a0e9c4`, base `main`,
   `merged: false`, body byte-identical to `PR-body.json` (D88). The earlier wording here —
   "the PR must be opened by a human" — was a sample-of-one negative result written as an
   impossibility, and is retired. **Route 2's reachability is an owner-policy prohibition,
   not a capability limit:** the credential that route uses reports `admin: true` on this
   repo (merge-capable), so whether to narrow the pinned `curl` and `git credential fill`
   rows is an owner decision (rulings 10 + 19). The read-back also reports `mergeable:
   false` with `main` (`bbb97814e`) ~31 commits past the merge-base — the rebase is an
   owner decision. The owner's publication put the branch at `3803edc58`; the PR head
   reads back at `bf8a0e9c4`. **Corrected in place 2026-12-08, after the merge.** The sentence
   directly above — "the rebase is an owner decision", with `mergeable: false` and `main` about 31
   commits past the merge-base — is spent on both counts, and it is retired here with its date
   rather than quietly deleted, per this ticket's honest-records law. The owner ruled a **merge**
   of `main`, not a rebase: `cca1f4ed0`, which rewrites no published commit and needed no force.
   The fresh read-back at the pushed tip reports **`mergeable: true`** with base `main` at
   `5b968ceb7` (`git rev-list --count HEAD..main` → **0**), recorded in *Merge status* above. The
   rebase idea is retired; the head has moved from `bf8a0e9c4` to `5a6133532`, which
   `git rev-parse HEAD` and `origin/cf-178-feat-agent-context-checklists-reconcile-tuning` both
   read. What stays the owner's is merging this PR and everything after it — no rebase is on the
   table in any spelling.
3. **Merge, then ArgoCD sync, then re-probe** the `radiance` route (`/v1/models` catalog read
   *and* one real completion). Until the sync, the repo is honest and the route is dead.
4. **Create the five cards** — **done by the coordinator on 2026-12-08**, with the read-back
   recorded in `STATE.json` → `chunks.C08.cards_created_on_board`. The payloads asked for Inbox,
   `parent_id` `b6cg9XYGMe8MqLWF8` and a `fixes` edge on the child; on this build the documented
   `parent_id` leg answered **405** and the `position` default was accepted and ignored, so
   lineage rides the `fixes` edge, which succeeded on all five. The `Pipeline Control` card —
   the one sanctioned checklist exception — carries `pipeline_cap: 1` and its `Pipelines` items
   read **live** from `get_board`'s `Pipeline:` labels.
5. **cf-140 O4's premise** ("no Forgejo PAT exists or is used") is contradicted by D10; the
   owner decides whether to amend that record.
6. **AD-177's four ghost checklists** stay until card B ships (ruling 19 declined the raw-REST
   hand-run); their ids are read fresh at execution time, never stored.
7. **Parked `replicas: 0` lanes** stay opt-in (ruling 7); and four run-generated validation
   legs (matcher family, unrouted floor, vacuous controls, reporter integrity, designed-red
   sweep) are filed as owner decisions, not diffs.

## Not in this PR

**By the chunks:** no board write, no card creation, no push, no PR, no scheduler contact, no
PAT mint, no image rebuild, no `.forgejo` workflow, and no `containers/wekan-mcp` code — the
checked `Lifecycle` set has no `Deployment`, so every one of those is an owner leg or a
follow-up card. **Since C08 was gated, three legs have run:** the coordinator created the
five cards (leg 4); the owner's authorisation published the branch (leg 2); and an
`agent-dev-pr` lane opened PR #192 on the owner's explicit instruction (leg 2, D88) — that
route works and is now closed to runs by owner policy. A fourth leg has since run: `main` was
merged into this branch at `cca1f4ed0`, by owner ruling (*Merge status*). Still absent: merging
this PR, any scheduler re-approval, any sync, and any deploy — and the rebase this line used to
list is retired, replaced by that merge.

wekan-card: AD-178 · cf-178-feat-agent-context-checklists-reconcile-tuning · card=b6cg9XYGMe8MqLWF8 · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/b6cg9XYGMe8MqLWF8
