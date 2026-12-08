# Reconcile scope — what moved to the reconciler, what stays with the coordinator

Ticket: `.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/` · Chunk: **C06, Task D** · Written 2026-12-07 by the `code-pr` lane under the D73 routing ruling.

The owner's ask, verbatim (`CARD.yaml:36`): *"I think we can pull some or all of the pipeline logic out of the coord and into the reconcile agent."* Owner ruling 16 answered it (`DECISIONS.md:62`): **move nothing more coord→reconcile — cap + model duty + spawn contract only; claim, kickoff, chunk loop stay in the coord.** C06 Tasks A–C shipped that answer; this file records why the boundary sits there, read off the shipped text rather than the plan's intent.

Citations are `.rulesync/` sources. The `.opencode/` mirrors carry the same sentences at their own numbering. Shipped text came from `bf65f899b` (boards: cap subsection, pickup step 4b, model duty, shell spellings, always-link), `3d220ade4`, `3850824ea` (dedup, toggle law), `37487b558` (reconciler posture bullets) and `28664abd8` (wekan-mcp call shapes).

## 1. Sentences this record was read from

A reviewer can check every claim below against these lines instead of against this prose.

| # | Sentence read | Home |
|---|---|---|
| S1 | The reconciler "owns the SCHEDULED board walk and the hand-off… runs Card pickup steps 2-5 exactly as written"; "what it does NOT do is claim: the coord it spawns performs `pipeline_claim` itself, so the registered holder is always the working session (**the release owner-check and the wake address depend on it**)"; its board writes are bounded to "the Awaiting Answers move, the Timeout degrade, plus comments — never a claim, never a pickup of a card it did not spawn" | `.rulesync/skills/boards/SKILL.md:192` |
| S2 | Control card `Pipeline Control` in **Inbox**, `pipeline_cap:` line, `Pipelines` checklist enumerated live, rejected alternatives, ruling 14's "a cap constant in the agent's own files… none exists here and none may be added later" | `…/SKILL.md:196` |
| S3 | Read law: one `get_card_details`, spent only on a spawn decision; id cache is an accelerator only | `…/SKILL.md:198` |
| S4 | `PIPELINE_CAP_DEFAULT = 1` is "a fallback, not the bound the owner runs"; "**The owner chose 1**, which deliberately tightens today's unbounded walk… intended, not broken, and a reader must never have to guess which"; `1–10` clamp; never `0`; filter fails open | `…/SKILL.md:200` |
| S5 | Running set derived every tick and never stored; `budget = max(0, cap − N)`; "the walk mints no holding list"; a paused run still counts in `N` | `…/SKILL.md:202` |
| S6 | Stickiness (ruling 15): spare budget goes to a live run's claim-group siblings before a new pipeline joins; `Pipeline:` labels still carry no engine meaning | `…/SKILL.md:204` |
| S7 | Re-read at the tick boundary; the `metadata.pipelineReconcile` stamp "is observability and is NEVER an input" | `…/SKILL.md:206` |
| S8 | Current-model duty: `GET /api/session/:id` → `data.model.{providerID,id,variant}`; never prose, never a `STATE.json` kickoff field; "the record wins and the disagreement IS the finding" | `…/SKILL.md:214`, `.rulesync/subagents/agent-card-reconcile.md:116` |
| S9 | Spawn contract: pre-spawn re-check, tier resolution, `Deployment` bit → role, successor-chain guard, `POST /api/session` with `agent`+`model`+`location`+small `metadata`, whole intake on the first message | `…/SKILL.md:210` |
| S10 | Deploy follow-up: after the final whole-plan review with `Deployment` checked, the reconciler spawns a **TOP-LEVEL** `agent-dev-deploy-pr` — this *replaces* the coord's step-8b subagent launch for board runs | `…/SKILL.md:231`, `.rulesync/skills/pipeline-role-coord/SKILL.md:29` |
| S11 | Wake contract: every non-empty release wakes the tracked session; the roster holds one name, `agent-card-reconcile`; release-side home | `…/SKILL.md:233`, `…/SKILL.md:561` |
| S12 | Awaiting Answers breach clock + six-step procedure + resume; matrix row 1 precedes every dead verdict | `…/SKILL.md:220-227`, `…/SKILL.md:252-260` |
| S13 | Claim-before-anything: `pipeline_claim` registers *this session*, one card per session (`already_held`), and a row naming another live session answers `already_registered` naming the holder | `…/SKILL.md:268` |
| S14 | The firewall: **RUN SUPERSEDED** = "the row for the card you write against names a different current occupant, or your own row reads dead" | `…/SKILL.md:270` |
| S15 | The walk never visits **Executing** — membership alone is the whole ownership evidence | `…/SKILL.md:162`, `…/SKILL.md:269` |
| S16 | Grouped-sibling moves are **coord-owned**; siblings ride the run's own claim ("one session, one card") | `…/SKILL.md:571-572` |
| S17 | Post-plan write-back: custom-field ids, the `slug` stack as a **read-modify-write the skill owns** ("the server stores the value VERBATIM — no server-side append exists"), the conditional `Priority` stamp ("This run never stamps a card it did not claim"), the checklist trim | `…/SKILL.md:577-624` |
| S18 | Follow-up cards: trigger is the card text *or the owner's direction*; timing is "after the post-research stage and before the `Test Writing` session"; "Creating these cards is not a run" | `…/SKILL.md:627-634` |
| S19 | The reconciler's floor: `action: '*' resource: '*' deny`, then `read '*' allow`, `skill`/`question`/`execute`/`dev-boards*` allows, and `edit '*' deny` + `subagent '*' deny` last | `.rulesync/subagents/agent-card-reconcile.md:10-19, 88-93` |
| S20 | Its posture bullet: "You write no files and launch no subagents: spawns are TOP-LEVEL sessions via the session API… you never register a run for yourself and never run a card yourself" | `.rulesync/subagents/agent-card-reconcile.md:114` |
| S21 | The coord's loop: intake questions, plan approval ("Never approve on the user's behalf"), one chunk at a time "never two agents writing at once, because you are the pipeline's sole committer", per-step subagent launches, RESULT written into `STATE.json`, the done-gate, the final review, step-10 surface cleanup | `.rulesync/skills/pipeline-role-coord/SKILL.md:16-34, 62` |
| S22 | The pickup filter (step 4b) is a **PICKUP FILTER ONLY**, with its three fail-open rules | `…/SKILL.md:133-152` |

## 2. What the reconciler now owns

Six duties, in the order the ruling's scope names them. Three of them are this chunk's own text — the cap read and spawn budget (S2–S7), the current-model duty (S8), and the spawn contract's model-field and inherit-case wording (S9, both added in `bf65f899b`); three predate it and are listed so the boundary is complete — the scheduled walk (S1), the Awaiting Answers / Timeout triage (S12), and the deploy-fixer spawn (S10).

1. **The scheduled walk** (S1). It runs Card pickup steps 2–5 as written — Repo filter, the new step-4b `Pipeline:` filter (S22), the dependency gate, Provider routing, the registration/membership pre-filter — and reads every one of those from its own home rather than restating it. It hands off **before** the claim.
2. **The cap read and the spawn budget** (S2–S7). The `Pipeline Control` card is the only source of truth; the read is one `get_card_details` and is spent only on a tick that could spawn; `PIPELINE_CAP_DEFAULT = 1` is the sole number the context carries and it is a fallback; `budget = max(0, cap − N)` with `N` derived per tick; stickiness spends spare budget on a live run's claim-group siblings before a new pipeline joins.
3. **The spawn contract** (S9), including the `Deployment` bit → coord-role choice and the first-message-only intake of the whole card text plus the pre-resolved answers.
4. **The current-model duty** (S8): the session record answers "what model is this run on", and a record/record-keeping disagreement is reported as the finding, not smoothed.
5. **Awaiting Answers and Timeout triage** (S12, S1): the breach clock, the six-step procedure, the Form settle, the resume forward, and the dead-run row's **Timeout** move — bounded by the section's own enumeration of the board moves its writes include (S1).
6. **The deploy-fixer spawn** (S10): top-level `agent-dev-deploy-pr` after a clean final review on a `Deployment`-checked card, in place of the board family's step-8b subagent launch.

Plus the parts that were already its own: the liveness floor and the verdict rule (S1's neighbours at `:208` and `:218`), the ordered decision matrix (S12), the run-state → delivery table, the release wake as its single target (S11), the card-change forward, the tick report and always-link shape, the shell-spelling duty, the `delegated`/no-op exits, and its own `pipelineDispatcher` marker.

## 3. What stays with the coordinator — and the reason for each

**The three load-bearing ones.**

1. **The registration. The reconciler must never hold one.** `pipeline_claim` registers the *working* session (S13), and two shipped mechanisms read that row as their subject:
   - the **release wake** (S11). The shipped parenthetical carries the reason — "the release owner-check and the wake address depend on it" (S1) — and the wake's payload shows why: a release posts *the released card and the outcome* to the tracked session (S11, release-side home `…/SKILL.md:561`), so a row that names the walker reports the walker as the run that just finished. The reconciler would spend its ticks triaging its own registrations instead of the runs it watches.
   - the **zombie firewall** (S14): **RUN SUPERSEDED** means "the row names a *different* current occupant, or your own row reads dead". If every card's row named the shared walker, the test loses its meaning twice over — a live coord's writes would read as taking over from the reconciler, and the reconciler's own dead-run verdict would have to name itself dead.
   Add the walk rule (S15): the walk never visits **Executing**, because membership there means a run owns the card. A walker that holds a card sits on its own exclusion, and "never a pickup of a card it did not spawn" (S1) stops being checkable. The claim is not a task that happens to be in the coord; it is the thing that makes the coord the subject of every reconcile verdict.
2. **It launches no subagents — so the chunk loop cannot live there.** The floor denies `subagent '*'` (S19) and the posture bullet says it plainly (S20). The chunk loop *is* a chain of launches: `agent-plan`, one `agent-test` for the whole plan, a dev variant per chunk, a fresh review per chunk, fix-round continuations, the final review (S21). The denial is deliberate: the walker is one persistent session that must survive hourly ticks forever, and per-card pipeline work is where the context goes — this ticket measured its real implementer lanes at 1.5 M and 2.3 M input tokens (D79's effort comparison), and a walker that burns a chunk's worth of context per card stops reconciling.
3. **Moving the chunk loop would collapse one-session-one-card.** `pipeline_claim` answers `already_held` to a second registration for one session (S13), and grouped siblings deliberately ride the run's own claim rather than being claimed separately, "one session, one card" (S16). A reconciler that ran chunks would need registrations per chunk-group — i.e. a second holder per card — which is exactly the state the firewall and the wake are written to exclude. The cap arithmetic depends on this too: `N = |running set|` counts *cards held by live sessions* (S5); if the walker also held work, the number it reads as "runs in flight" would no longer mean what the owner set the cap against.

**What else stays, with its shorter reason.**

| Duty | Home | Why it stays |
|---|---|---|
| Kickoff: the mint/rename/`session_move` legs, the consumed checklist answers, the blank-Model(s) inherit case | `pipeline-kickoff`, `…/SKILL.md:370+`, `pipeline-role-coord:16` | The answers are consumed in the run's own minute and the artifacts (slug, folder, worktree, branch, session id) are the run's identity. The reconciler's `edit '*' deny` (S19) means it cannot write the folder it would have to name. |
| Intake and plan-approval questions | S21 | Only the run talks to the human mid-plan; the reconciler's ask budget is the one Provider question for an unlabeled card (`:187`), which is a spawn-time decision it owns. |
| `STATE.json` / `DECISIONS.md` / `FRICTION.md` / `CARD.yaml` writes | S21, `pipeline-conventions` | The reconciler writes no files at all (S19, S20). The files are the run's memory, not the board's. |
| The chunk done-gate and the final whole-plan review judgement | S21 steps 7–8 | It is a per-chunk evidence judgement over plan prose; the reviewer session exists inside the run. |
| Commits; the worktree/branch lifecycle and step-10 cleanup | S21 step 10, `pipeline-role-coord:62` | "A coordinator carries a git-only shell (reads plus commits)"; the reconciler's shell is a session-API allow-list over a `shell '*' deny` (S19) and it owns no worktree. |
| Its own card's moves and comments (Executing claim comment, per-chunk status, Review hand-off), and the siblings' moves | `…/SKILL.md:555-560`, S16 | Board writes about a card you run; the walker's writes are bounded to the rows that reconcile it (S1). |
| Post-plan write-back and follow-up cards | `…/SKILL.md:577-634` | They *could* move; see §4. |

## 4. The two duties that could move later, priced

Ruling 16 did not declare these immovable. Both are board writes with no registration inside them, so the next reader can price them without re-opening the argument.

**(a) The post-plan write-back's mechanical legs** (`…/SKILL.md:577-624`: resolve `slug` + `Priority` field ids, append the `slug` stack, stamp a default `Priority`, delete every unchecked answer item).

- **Cost: a second writer on an un-locked read-modify-write.** The server "stores the value VERBATIM — no server-side append exists", so the stack's growth is the skill's own read-then-write (S17) and WeKan offers no conditional write. Today exactly one session writes that field while the card runs; adding the walker makes the field's writers depend on timing. The value a lost update destroys is the resume key — Resume-vs-new-run reads the stack's newest line (`…/SKILL.md:166`), and a run whose line vanished mints a fresh slug, folder, branch and worktree instead of resuming.
- **Cost: cadence.** The legs run in the minute after plan approval today; on a tick they land up to an hour later, so for that hour the card still shows the untrimmed answer set and carries no stack line for the run that is already working.
- **Cost: one ruling change.** The `Priority` stamp's own sentence forbids stamping "a card it did not claim" (S17, D20). Moving it is a fresh owner ruling, not a re-wording.
- **The genuine upside, stated so the price is honest:** a write-back that lands from the walker also lands when the run dies mid-plan, which today leaves a card with no stack line at all. The option is real; it is not free, and the tie is the double-writer.

**(b) Follow-up-card creation** (`…/SKILL.md:625-634`: `create_card` into Inbox, label inheritance minus `Research`, `parent_id` + `fixes` edge, checklist answers, optional `Priority` stamp).

- **Mechanically it is the easier of the two**: "Creating these cards is not a run" (S18) already decouples creation from claiming, and the walker creates sessions today.
- **Cost: the timing law is stage-internal.** "After the post-research stage and before the `Test Writing` session" (S18) is a position in the run's own sequence. The walker sees list membership and session records; to fire on time it would need a signal from the run — a new marker or file with two owners — which is more machinery than the duty.
- **Cost: the content is in-session.** The trigger is "the card's own text **or the owner's direction**" (S18), and the deferred asks are usually found *during* research and planning: this ticket routed its own follow-ups exactly that way (D70's re-scope proposal, D80's ruling (a) five vacuous-base suites). The reconciler never sees the conversation, and re-deriving "what did this run decide to defer" from plan prose is a judgement call the tick budget does not want.
- **Cost: re-executed degrade chains.** The labels leg and the `add_card_dependency` leg each carry a `tools/list` probe and a degrade (S18). Once per run is free; per tick per candidate is board traffic, and the "not a run" sentence would need re-reading against a walker that now mints cards it never spawned.

## 5. Conclusion — per ruling 16, nothing moves now

The boundary is not a list of tasks that happened to land this way; it is a difference of object. The reconciler is a **scheduler**: it looks at many runs at once, holds none of them, and must stay cheap enough to run hourly forever. The coordinator is a **holder**: one registration, one card, one plan folder, one worktree, one commit stream, one conversation with the human. Every duty in §2 is a decision about *many* runs or an action *on* a run from outside; every duty in §3 needs something held. That is the test to apply before re-opening anything: **does the duty need to hold a registration, a plan folder, a worktree, a commit, a subagent session, or an in-session human answer? If yes, it is the coordinator's.** §4's two candidates pass that test, which is why they are priced rather than refused.

The permission floor encodes the same answer, and it is not an oversight to widen: `edit '*' deny` and `subagent '*' deny` (S19, S20) are what keep the walker's blast radius to the board rows and session records it reconciles. Ruling 16's "nothing more" therefore reads as an invariant about the split, not as a freeze on the §2 list — the list can grow inside the scheduler shape (the cap and the model duty both did, in this chunk) and still honour it.

## 6. Two facts this run produced evidence for, named inside the record

### 6.1 The cap is deliberately dynamic, and the default of 1 is a tightening

Ruling 14 rejected a cap constant in the agent's own files outright, and the shipped sentence closes the door for later readers: "none exists here and none may be added later" (S2). The value's home is the board — one human-owned `Pipeline Control` card, read once per tick that could spawn (S3) — because every alternative costs a deploy, a fingerprint rotation, a release, or an owner-ineditable field that rots (S2's rejected list).

`PIPELINE_CAP_DEFAULT = 1` is a **real tightening**, and the record should say it plainly rather than let it read as a stall: the owner's card asked for "5 pipelines, but only 3 can run at a time" (`CARD.yaml:36`), and the value chosen for the shipped default is 1 — one pipeline at a time until the owner opens slots (S4). From here on, a quiet board with a tick reporting `running=0/1 cap_source=default` is the owner's choice, not a broken walk, and the tick report is worded so a reader never has to guess which (S4). Raising it is a board edit, not a release.

### 6.2 This section's wording is partly shaped by its tests — do not re-word it casually

D78 (`DECISIONS.md:372`) found that `tests/dispatcher`'s first-occurrence window arms go **vacuous** when legitimate new prose duplicates a policed token. Measured in the suite as shipped: `sectwin.py` (`tests/dispatcher/surface.sh:105-129`) takes each needle's position with `body.find()` — the **earliest** occurrence inside the section — and bounds the needles' span; `firstmsg.py` (`:589-605`) is satisfied by `board context` appearing anywhere in the Reconcile section; `stripcopy.py` (`:203-215`) then strips *every* occurrence for the control. So a duplicate turns nothing red. Each of these arms is a **section-scoped presence test**, not a passage-scoped one: it proves the token appears somewhere in the Reconcile section, and for D15 that the earliest copies of its needles sit within 2000 characters of each other. A drift that removes the token from the passage the arm was written to pin stays green as long as another copy survives anywhere earlier — and the control cannot reveal this, because `stripcopy` deletes every copy and so reddens either way. Concretely, `board context` already appears at `:194` (Per-tick inputs), two paragraphs before the spawn-contract row D12 was written to pin, so D12 proves presence, not the row. The class already bit once in this ticket: D2's `variant` needle was being satisfied by the model-duty field list instead of the metadata line, and the test batch re-pinned it in `381dc2498`.

That is why the new Reconcile prose reads the way it does: `:206` says "re-read at the tick boundary" rather than naming compaction, and `:202` says "the walk mints no holding list" rather than a queue. Measured at this tip against the ticket base `c34c5e88d`: inside the new cap-through-re-read window (`:196-206`) none of `compaction`, `queue`, `board context`, `synthetic`, `idempotent` or `first message` occurs, and the section-wide counts are unchanged except `board context`, which went 2 → 3 — the extra copy landed inside the Per-tick inputs paragraph that already satisfied D12, so this chunk neither changed which passage answers that arm nor widened the looseness.

**Rule for the next editor of any boundary described here:** re-wording a sentence in the `boards` Reconcile or Card-pickup sections is not free. Run `tests/dispatcher/surface.sh` arms D9, D12 and D15 (and check D2's needle) against the new wording first, and keep the policed tokens out of the cap, filter, budget, stickiness and re-read prose unless you have re-pinned the arm to the sentence you moved.
