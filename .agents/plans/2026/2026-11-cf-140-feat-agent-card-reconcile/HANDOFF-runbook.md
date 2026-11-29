# HANDOFF-runbook — AD-140 / cf-140-feat-agent-card-reconcile (C19)

The owner-leg ledger for this ticket: every decision the pipeline took that only a human
can execute, plus the C19 dry-run evidence. Written at branch tip `736016631`, tree clean;
collection stamp of the live reads is in §1. Scope law, stated once here: the C19 run made
**zero board writes, zero commits, and edited no repo file but this one** — every APPLY,
approval, probe and push below is owner-executed. Ruling A (2026-11-27) governs the whole
document: compaction is IN-PLACE RE-GROUNDING (a coordinator keeps its registration and its
card; the reconciler re-grounds the same session), so nothing here — and nothing in the
shipped doctrine — ever promises a successor spawn or a handoff release.

## 1. Board catch-up (the provision flow: dry-run DONE, APPLY is the owner's)

- Snapshot: fresh read-only collection through `dev-boards` (list_boards → get_board →
  list_swimlanes → list_lists → list_rules → get_rule on the enabled createCard rule),
  stamp `2026-11-29T20:07:46Z`, board AI-Dev. Captured as schema `wekan-board-snapshot/2`
  (the rule's checklist extras were readable), fixture at
  `/tmp/opencode/cf-140-c19-board-snapshot.json`.
- Tool probe (live `tools/list`, direct MCP-over-HTTP, not the cached session catalog):
  **39 tools; `create_list` IS PRESENT** — the `:v87`-era absence expectation is VOID, the
  C10 pin-bump deploy chain has landed on the serving build. `list_card_activities` and
  `whoami` are ABSENT — C11's additions are repo source only until §6's deploy lands, which
  is exactly what the §7 probes will prove.
- Dry-run (`python3 scripts/provision-board.py --fixture <snapshot> --dry-run`): TWO runs
  byte-identical (AC6 determinism holds on the live snapshot as well as the fixture pair).
  The plan is exactly THREE actions: `create_list "Awaiting Answers"` (In Process),
  `create_list "Timeout"` (In Process) — the O3 = PROVISION BOTH ruling — and one
  `update_createcard_checklists` (HUMAN-EXECUTED): the live createCard rule still carries
  the 11-item Lifecycle/HITL vocabulary and a 14-item Services (the four worker-repo
  entries missing). Zero Bucket-label/rule/Provider/`Research: Parallel`/Inbox ensures —
  the live board matches the spec on every mirror leg; Planning-only lists (`CurateForest.com`,
  the duplicated `CICD`) and Farm's `Outside Proccess` typo stay untouched by the never-rename law.
- Apply recipe (after the owner's in-session confirmation — never before): the two lists via
  dev-boards `create_list` in the emitted order (list legs first; nothing else this time).
  The checklist-extras leg has NO agent path: board backup FIRST, then WeKan UI → Rules →
  Import JSON of `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json`.
- Verify: re-collect the snapshot, re-dry-run → expect ZERO actions. Until the apply lands,
  the reaper/breach moves keep degrading to their jsonl rows + card comment — a shipped
  interim, never a permanent design.

## 2. Loop approval — the fingerprint law and the ONE-TIME approval (OWNER GATE, RULED not pending)

Fingerprint law (R3 Extra-2, OpenChamber 2.8 source): `loopFingerprint` = **sha256 over
`{name, schedule, execution}` only** — `execution` is `{prompt: <loop body>, providerID,
modelID, agent}`; `enabled` and the file path are NOT hashed, so toggling enabled never
rotates it while any body/model/name/cron edit does. A project-scope task whose stored
approval differs is FORCED `enabled:false` (`loopApproval:"outdated"` / `"required"`).
New tasks land DISABLED until the owner approves the fingerprint once. All FOUR current
OpenChamber tasks are `enabled:false` at this handoff — RULED (ruling 2, 2026-11-26): loop
tasks stay `enabled:false` THROUGH FINAL REVIEW; nothing is scheduled until the owner
approves the fingerprint AT THIS HANDOFF; that approval is the owner's explicit gate, never
a step an agent may perform, suggest performing, or pre-empt. The runbook hands it over and stops.

Computed for `.agents/loops/card-reconcile.md` (file bytes sha256
`3a19664b95417e58eec1c2848afd82b695dd3dab1541fbd5e937f23cd5133326`; frontmatter
`name: card-reconcile`, `schedule: 0 * * * *`, model `gpu-ai/qwen3.8-flash-next-radiance`,
`agent: agent-card-reconcile`; body 2577 B):

- raw-body-as-stored → `1998a560557a65ace1b86564c92e2ae8f296f5668d12d3c54f9fe268b11c8421`
- trimmed-body variant → `58382838c365af5b8ec173df6ca0f0fc63d86eee58fa49524fb4ca335c5ee1c8`

The two spellings differ only in whether the leading/trailing blank lines enter `prompt`.
The fingerprint the Scheduled-tasks UI DISPLAYS is the value the approval records — cross-check
it against the rows above; a mismatch beyond the trim question means the task was built from
different bytes and must not be approved. The UI is authoritative, never this transcription.
This runbook never claims a schedule is or becomes live by this ticket.

## 3. M7 scheduler hygiene (Q-B = RETIRE, ruled)

Enable ONLY the `card-reconcile` task; the loop roster is exactly two repo files and only
one walker. RETIRE the `pipeline-dispatch` OpenChamber task — its repo loop file and agent
were deleted at C17 — and NEVER re-approve its C01-rotated fingerprint: the Q-A flip rotated
that fingerprint, and ruling Q-B retired the task it belonged to, so re-approval is superseded
work and a double-scheduler hazard. The `pipeline-worker` task stays DISABLED: its repo file
`.agents/loops/pipeline-worker.md` remains BYTE-FROZEN as the documented fallback, and a
frozen file surviving is not the task running. Retiring or deleting scheduler tasks is the
owner's act, never the repo's. NEVER enable two scheduled surfaces at once — with the refusal
tracks gone, single-scheduler is an OWNER-enforced invariant (M7), the registry check only
makes an accidental second writer loud, not impossible.

## 4. Body-edit / fingerprint-rotation law

Any later edit to a loop file (body, model row, name, schedule) rotates its fingerprint and
re-locks the task (`enabled` forced false, `loopApproval:"outdated"`) until the owner
re-approves. Runner-model literals move ONLY by a fresh owner ruling (the radiance row for
`card-reconcile` is the 2026-11-22 lineage, extended by Q-A; catalog churn does not move it
on its own).

## 5. R-4 — deploy-runtime version drift

The `terraform.tfvars` pins are `opencode_version=2.0.22` / `openchamber_version=2.1.0` while
the host actually runs 2.3.2 / 2.8.0 (the template was bumped out-of-band). Every
shipping-build duty this ticket relied on — R-1 (plugin tool legs vs #65842), R-2
(multi-instance `setup()` fan-out vs #56290), R-3 (Code-Mode nested call identity vs
#65742/#64324) and R-8 (Form/goal surface on the deploy build) — was re-proved on 2.3.2/2.8.0.
After ANY template move, re-prove those legs before trusting the reconcile machinery again.

## 6. C11 deploy leg (post-merge, owner-run; this ticket pushes nothing)

C11's `list_card_activities` + `whoami` (+ the scoped-export client) ship in
`containers/wekan-mcp` on this branch but are NOT in the running image: bump the wekan-mcp
image pin from `ghcr.io/ownyourio/wekan-mcp:v162` to the calendar build the owner's push
produces (the prod main-sync fan publishes it through `.forgejo/workflows/build-containers.yaml`
— that is the file to watch; the builder workflow was RENAMED upstream (cf-55 C15, landed
via the 2026-11-27 rebase, DECISIONS 2026-11-27T22:45:26Z) and any citation of its previous
name points at a nonexistent file), at three entries: `services/dev/prod/values.yaml` (the `boards`
server) and the two gpu tiers in `services/gpu/prod/values.yaml`. Then the ToolHive pod
pickup: ArgoCD syncs the MCPServer CRDs, the pods recreate on the new image, and §7's
probe re-runs against it (`tools/list` should read 41 = 20 reads + 21 writes). Merge and
sync stay human-owned; the CI build proof rides the owner's PR.

## 7. O6 live-fire probe runbook (retires the last assumed-not-verified cells, R-12)

WeKan legs (base `https://wekan.spencerslab.com`; admin/API token per the wekan-api
convention — agent sessions hold none):

1. REST-edit non-bump: `GET /api/boards/<boardId>/lists/<listId>/cards/<cardId>` → record
   `modifiedAt`; PUT a trivial edit to that same route; re-GET. Expectation from the
   v12.99 source (23 `direct.updateAsync` sites bypass the autoValue hooks): `modifiedAt`
   does NOT bump — a UI edit does. That asymmetry is the human-vs-agent discriminator, so
   it must be pod-probed, not assumed.
2. Scoped activities: `GET /api/boards/<boardId>/export?fields=activities&cardId=<cardId>&attachments=false`
   → expect activities for that card only (`cardId` is a first-class export scope key; the
   streaming path sets `activitySelector = {cardId: {$in}}`), unlike the unscoped board-wide export.
3. Admin flags: read `disableExportAvatars`, "disable all exports" and `disableActivities`
   on the live instance — they gate the activity-export cost/feasibility and none has been
   read from this pod yet.
4. Tool legs after §6: re-probe `tools/list` for `list_card_activities`/`whoami`, then call
   each once.

Forgejo legs (canonical prod `https://git.spencerslab.com`, repo `CuratedForest/SpencersLab`;
reads need NO credential — the repo is public; a wrongly-scoped token can FAIL where
anonymous succeeds, so probe unauthenticated first):

1. Public read: `GET /api/v1/repos/CuratedForest/SpencersLab` → 200 anonymous.
2. Branch→PR lookup: `GET /api/v1/repos/CuratedForest/SpencersLab/pulls/main/<head-branch>`
   (slashes raw or `%2F`; the live-proof shape from RESEARCH-r5) → the PR object with
   `state`, `merged`, `head.sha`, `labels[]`.
3. Label probe on a throwaway PR: `POST …/labels` (repo-writer account) or reuse one,
   `POST …/issues/{index}/labels` (any `write:issue` token — no repo-write check in the
   handler), `GET …/issues/{index}` to read back, `DELETE …/issues/{index}/labels/{identifier}`
   to clean. This also settles the Renovate zero-label hypothesis (`GET /labels` is `[]` on
   both instances today; the run log line `Failed to add labels …` is the arbiter).

Evidence-stamp upgrade: once a leg runs, change the matching `source-only 2026-11` rows in
`skills/wekan-mcp/SKILL.md` (and the RESEARCH-derived capability cells for the same facts)
to `pod-probed <date>`. Until then no surface may present C11/C12/C13 evidence as pod-proved.

## 8. Rulings-executed record (batched round, all ruled 2026-11-23T21:17Z)

| Ruling | State | Evidence |
|---|---|---|
| O3 = PROVISION BOTH | DONE (engine) / OWNER-LEG-PENDING (apply) | C09 spec bullets + the §1 three-action plan; the live apply is the owner's confirmed leg |
| O4 = DO NOT MINT | DONE | no Forgejo PAT exists or is used on this branch; every forge leg is read-only and credential-free; a future writer is its own ticket with its own mint + scope ruling |
| O5 = Forgejo prod canonical | DONE (executed at C13) | `forge.baseUrl` config-defaults to `git.spencerslab.com` (forge.ts cites the ruling); a future flip is config-only |
| O6 = owner live-fire probes | OWNER-LEG-PENDING | §7 is the runbook; evidence stays source-only until each leg runs |
| Q-A = radiance extends to dispatch | DONE (executed at C01) | the dispatch row flipped to the radiance literal + fingerprint rotated; re-approval superseded — C17 then DELETED the file, so the row died with the mechanism (that deletion is this ruling's terminal evidence) |
| Q-B = RETIRE both dispatcher surfaces | DONE (executed at C17) | agent + loop file deleted (`80ec09fa4`); wake roster collapsed to one name; the scheduler-task retirement rides §3 |

Loop-approval (§2) is itself an OWNER-LEG-PENDING row: RULED, not pending as a question —
the gate is the owner's explicit approval, and no earlier state may be read as live.

## 9. Deferred-asks ledger (ride the final summary comment; follow-up cards UNCHECKED)

- aislop pin drift: plan Commands pin 0.20.0 while 0.22.3 is current — refresh the pin in the
  next tooling pass (the `aislop-pin-parity` suite pins the drift, so it is a visible debt, not lost).
- b6 parity-ladder gap: `pipeline-boards-pr.md` has no session-origin ladder arm; add it with
  the next boards-family test touch (the b0–b6 suite itself is green).
- Vendored `opencode-plugin-v2` skill idea: the plugin-lane contract is worth a
  SHA-pinned vendor pass — deliberately a second plugin ticket, one branch one concern.
- tsc-in-CI: O1 = ADOPT was ruled for the GATE (plan-Commands-only, pinned, exit 0 from C03
  onward); wiring the same gate into CI is this deferred ask.
- AD-73 board-level field deletion (owner leg, grouped sibling): remove the retired `session`
  custom field from the AI-Dev board, and re-pin the c19 field-count arm when it goes (that
  designed red is exactly this leg — it greens on the flip, never before).
- README fastmcp pin staleness (noted at C11): `containers/wekan-mcp`'s README carries a stale
  fastmcp pin vs the built image — bump with the next container touch.
- W2 PIN-LIVENESS / TEST-HARNESS STANDARD — OPEN ITEM for the owner at handoff, deliberately
  not decided mid-run (inventing a harness standard is plan-level). The inert/unpinned-pin
  class recurred inside this ticket; the instance list, complete: c11 literal-space locator
  (inert on canonical text), the Q-A dispatch value left with no green pin when its arms
  retired, n1 printing diagnostics without `sys.exit(1)`, n5 passing the rejected ESM shape
  and passing with the scoped files deleted, the latent c14 literal-space locator + silent
  `sys.exit(0)` combo, and A7 — a NEW sub-class, cross-suite inheritance: a byte-lockstep fix
  in one suite reddening another nobody looked at ("claims inside a ledger are an arm" cuts
  the other way too). This handoff round earned THREE more roster-table instances: the k2/k7
  controls that were SELF-MATCHING / dead-pipe (their needles matched their own injected
  drift text — repaired by name-free controls in C18's close-out), the H7 in-window red that
  hid behind the batch stop and appeared in NO ledger, and the t5.4 disposition whose stated
  basis was contradicted by its own ticket's history (corrected by retraction, not erasure).
  Plan-author recommendation: STANDARDIZE — every arm carries a fabricated-drift /
  stripped-copy control, and review proves non-vacuity by reproducing the failure (the C01
  re-review precedent), plus a pin-coupling inventory for byte-lockstep surfaces. The ruling
  stays OPEN at handoff.

## 10. Twin-copy invariant (handoff note)

The `resolveRoot`/`resolveLockRoot` split-brain risk (two plugins resolving different
canonical roots → the once-mark and the state files point at different `.pipeline/` dirs)
was DOCTRINE-ONLY during the C03→C15 window and CLOSED at C15's AC10 pin: exactly one
resolve-root implementation repo-wide, caught by review-run greps (the cf96-tz
single-implementation pattern). Escalation rule if the window ever reopens — a future
surface re-adds a second resolver copy — a routed equivalence pin lands FIRST, before the
code. The general shape the owner may fold into the §9 harness ruling: twin implementations
of one invariant need an equivalence pin or a named window with a closing catch.

## 11. Final full sweep — the plan-Commands battery (each run at this tip, per-arm where the
batch stops at the first red)

Commands (all from the repo root; `PATH=$HOME/.local/bin:$PATH` first — helm lives there and
its absence silently mass-skips guarded legs):

- `npx --yes rulesync@37.0.0 generate --check` (then the double-run idempotence: a sanctioned
  `generate` twice with `git status --porcelain` empty after each — coordinator-lane action).
- `node --test tests/opencode/*.test.ts` ×2 (succession ledger: 393/393/0 at `2345be369`
  historical → 407/396/11 post-Test-Writing → C15's first fully-green tip when the
  pipeline-locks node suites died with the plugin → 491/491/0 here; deltas: added
  card-runner-*/clock/barrel families, migrated board-context 53 + card-details 32 arms per
  the C04 ledger, mechanism-retired 177 arms with the C15/C17 rulings behind them).
- `tests/agent-board-coord/gate.sh`, `tests/agent-board-coord/rulesync-surface.sh` (per-arm
  past the stop), `tests/agent-board-coord/agents-md.sh`, `tests/dispatcher/surface.sh`,
  `tests/noop-marker/surface.sh`, `tests/cf96-tz/surface.sh` (per-arm: the suite is t1–t5),
  `tests/cf96-lifecycle/surface.sh`, `tests/agent-perms/surface.sh`,
  `tests/session-origin/script.sh`, `tests/wekan-mcp/tools.sh`,
  `tests/wekan-mcp/board-context.sh`, `tests/wekan-mcp/card-details.sh`,
  `tests/wekan-mcp/slug-stack.sh`, `tests/wekan-mcp/dependencies.sh`,
  `tests/wekan-mcp/skill-surface.sh`, `tests/wekan-mcp/create-list.sh`,
  `python3 tests/wekan-mcp/registry-parity.py counts|claims|rows <server.py> <docs…>`,
  `tests/wekan-board-provision/surface.sh`, `tests/provider-loops/surface.sh`,
  `tests/boards-deps/surface.sh`, `tests/cf106-noop/surface.sh`,
  `tests/handoff/surface.sh` (per-arm h1–h10: the batch hides arms behind H9),
  `tests/card-reconcile/surface.sh`,
  `tests/coord-inwork/surface.sh`, `tests/agent-narratives/surface.sh`,
  `tests/pipeline-models/surface.sh`, `tests/kickoff-branch/script.sh`,
  `tests/kickoff-branch/surface.sh`, `tests/multi-repo/hourly-board-check.sh`,
  `tests/cf90-ledger/surface.sh`, `tests/cf96-coord/surface.sh`,
  `tests/cf96-siblings/surface.sh`, `tests/cf96-deploy/surface.sh` (per-arm past t3),
  `tests/cf140-ad73/surface.sh`, `tests/cf140-drift/surface.sh`, `tests/cf140-forge/surface.sh`,
  `tests/cf140-handoff/surface.sh`, `tests/cf140-intake/surface.sh`, `tests/cf140-retire/surface.sh`,
  `tests/standalone-agents/surface.sh`, `tests/multi-repo/repo-label-filter.sh`,
  `tests/multi-repo/port-lbf.sh`, `tests/multi-repo/port-homeassistant.sh`,
  `tests/multi-repo/port-brother-ptouch.sh`, `tests/seaweedfs-debug/surface.sh`,
  plus the npm/typecheck surface (root `package.json` + `tests/opencode/package.json` + the
  pinned gate `npm ci` then `npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 --
  tsc --noEmit -p tsconfig.opencode.json`).
- `npx --yes aislop@0.20.0 scan --changes` on the touched set — with the honesty clause: it
  is git-detection-blind in this linked worktree and analyses no markdown/shell, so a
  runbook-only window has zero scanned files; the gate's evidence is the node/tsc battery,
  never this scan.
- The drained allow-list grep in the b11 CLASS sense (`grep -rn 'board-context'` over `tests/
  scripts/ .opencode/ skills/ .rulesync/`, every hit classified): ZERO live references to the
  deleted surfaces; the filename/command/compound survivors (`board-context.sh`,
  `reload-board-context`, `wekan-board-context`, the artifact compounds, the succession
  records) stay allow-listed — never a zero-substring claim. `pipeline-locks` likewise: plugin
  side zero outside the count-pinned O2 pair, and the `.opencode/plugin/pipeline-locks` path
  itself ABSENT since C15.
- Twin-law diffs: `agent-board-coord.md` ≡ `agent-board-coord-local.md` and
  `agent-coord.md` ≡ `agent-coord-local.md` (alias bodies byte-equal, sources + mirrors;
  the `-pr` delta is the known push-line shape), and the dev pair `dev.md` ≡ `dev-local.md`
  (body-equal alias, frontmatter name/description aside).

Designed-red expectation for the final sweep (the ELEVEN-arm roster, superseding the
twelve-arm table after t5.4's D9 repair): H9, m1, m3, c19, c24, cf96-tz t3, cf96-deploy t3,
port-lbf t4+t5, port-homeassistant t4, port-brother-ptouch t5. m1 and m3 are C19-owned and
green on this runbook landing; the other nine stay red by ledger until their owner legs
(H9, c19) or sibling-repo states (ports) move. Anything OUTSIDE the roster is a defect
finding: this sweep found two, both routed to the test lane and reported, not fixed inline —
the handoff suite's H10 (its PIPE16 roster still enumerates the agent C17 deleted; it was
red from C17 on and hidden by the batch stop, listed in no ledger) and the cf140-handoff m3
strip-control (its mutation replaces the suite path with a text that still CONTAINS the
needle, so the control reddens any passing runbook). Both are named in the C19 RESULT for
the coord's records.

## 12. Where every owner leg lives (single-home index)

§1 board apply · §2 loop fingerprint approval (and §3's M7 hygiene: enable ONLY
card-reconcile; RETIRE the pipeline-dispatch task; never re-approve its rotated fingerprint;
pipeline-worker disabled, its repo file byte-frozen as the documented fallback; never enable
two scheduled surfaces at once; retiring/deleting scheduler tasks is owner-only) · §4 edit
rotation law · §5 R-4 drift · §6 C11 deploy · §7 O6 probes · §8 O3/loop-approval rows ·
§9 deferred asks incl. the AD-73 field deletion · §11 sweep + findings. Each appears once;
the boards and wekan-board-provision skills hold the durable doctrine this file only cites.
