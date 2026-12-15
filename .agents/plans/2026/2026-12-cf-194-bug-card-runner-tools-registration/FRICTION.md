# Friction log — cf-194-bug-card-runner-tools-registration

Append-only. What blocked or slowed the run, each with the resolution used.

## 2026-12-09 (Test Writing)

- **F12 — a backtick inside a double-quoted shell string executed `git add *` in the worktree.** While writing
  `tests/cf194/*`, an `ok "…`git add`…"` message glob-expanded and staged the whole tree; no commit was created,
  the index was reset and the tree verified restored. **Resolution used:** `tests/cf194/lib.sh` now refuses to
  start if any double-quoted string outside a quoted heredoc contains a backtick, and the coordinator's own
  suite-authored files were checked (`git status --porcelain` shows only the intended test paths) before the
  stage commit. This is the S2 trap class in the flesh — a quoting accident, not a permission problem, and the
  guard belongs in the harness rather than in anyone's attention.
- **F13 — `node --test tests/opencode/` (directory form) fails `MODULE_NOT_FOUND` on Node v26.5.0.** Only the
  per-file invocations the plan lists work. **Resolution used:** every command line in the plan and in the chunk
  files is per-file; a future agent that reaches for the directory form is following a broken validation, not
  finding a failing implementation (DECISIONS D44).
- **F14 — the plan's red baseline was 8 suites, not 5.** The test writer verified `agent-perms` A11,
  `standalone-agents` S3, `noop-marker` N3, `provider-loops` t14, `rulesync-surface` c8 **and** `agents-md` c7 as
  the same missing-admit class (so C01 owns six), plus two foreign reds — `handoff` H9 (q27 served-context
  parity) and `cf96-tz` t3 (greps the retired `pipeline-locks` path). **Resolution used:** C01's scope widened to
  the third walker (D40); the two foreign reds are annotated pre-existing and neither repaired nor absorbed, so
  one branch keeps one concern.

- **F15 — a dev-family agent cannot author `tests/**`, so a test-text chunk stalls after its whole diagnostic pass.** `agent-dev-pr` carries `edit tests/** → deny` (and `tests/agent-perms` A2 enforces that as the intended shape; `pipeline-role-dev` says dev *commits* agent-test's files, never writes them), so C01's implementer completed the full root-cause pass, designed and anchored the repair, then hit the wall on the first edit. **Resolution used:** it reported BLOCKED with the repair table intact and made no no-op commit; the coordinator ruled D45 (test-text chunks are authored by `agent-test`, mixed chunks get two writers with one combined commit) and re-dispatched. A chunk's Files-in-scope must name a writer whose rows allow it — added to the plan.
- **F16 — the suites abort on the first failing arm, so a "red on exactly arm X" baseline cannot be read from one run.** Several later arms were latently red behind the first failure (`agent-perms` A17 behind A11; `rulesync-surface` c19/c24 behind c8). **Resolution used:** per-arm probing — the suites accept arm ids as argv, so `bash tests/agent-perms/surface.sh a17` isolates one check. That is how the real red count (six arms + one latent + two foreign) was measured instead of guessed, and it is the right first move on any suite in this repo.
- **F17 — `aislop ci --changes --base HEAD` self-vacuums on an uncommitted tree.** `--base` defaults to HEAD, so the change scope is zero files and the run answers `Clean run · 100/100` while scoring nothing. **Resolution used:** the ticket base is the real ref — `ci --changes --base 5b968ceb7 --human` scored `Scope 4 changed` and passed honestly. A `Clean run` from the HEAD form is not coverage; the plan's `## Commands` must carry an explicit base ref so no reviewer is fooled.
- **F18 — a grader can be broken in a way that hides behind another red.** C01's six owned arms went green while its own grader arm `b4` raised `ValueError` on every input: `re.findall` with two capture groups unpacked as three (`for k, _, v in`). Because of F16, b4 was unreachable while b2 was red and surfaced only once the implementation landed. **Resolution used:** routed as `validation_at_fault` to the validation's author — fix the arity, audit all ten suites for the same unpack-arity class, add the queued `b9`, and encode D46's foreign-arm allowance in `b8` with a mutant proving a real new red still reddens it. The arm's *intent* was verified out-of-band first, so the repair provably changes nothing about the requirement.

- **F10 — `set_card_custom_field` takes a STRING value even for the NUMBER `Priority` field.** The boards rule
  says the stamp is "the NUMBER takes the int `5`, never the string form", and the deployed tool rejects the int
  outright (`value: Expected string`). Stored as `"5"`. **Resolution used:** wrote the string form and recorded
  the divergence here rather than concluding the field was unwritable; the same tool also names its key
  `custom_field_id`, not `field_id`. A `wekan-mcp` docs follow-up should reconcile the rule text with the tool
  schema (the deployed-build-lag law in that skill's own preamble).
- **F11 — `agent-test` must be briefed that five suites are red before it starts.** The plan records that
  `agent-perms` A11, `standalone-agents` S3, `noop-marker` N3, `provider-loops` t14 and `rulesync-surface` c8
  fail at `main` `5b968ceb7` and belong to C01. Without that in the launch brief a test writer reasonably reads a
  red run as its own regression and weakens an arm; the brief therefore names the five, says do not repair them,
  and tells it to report rather than loosen.

- **F1 — `tools.opencode.worktree_create` is not registered in this host's Code Mode catalog.**
  `pipeline-kickoff`'s first naming leg is the tool, and it answered `Unknown tool
  'opencode.worktree_create'. Did you mean tools.opencode.worktree_remove?` while
  `worktree_list`/`worktree_remove`/`session.rename`/`session.move` all exist — and
  `agent-board-coord-pr.md` carries an `opencode_worktree_create` allow row that therefore buys
  nothing. **Resolution used:** the sanctioned `using-git-worktrees` fallback
  (`git worktree add --detach .agents/worktrees/<slug> HEAD`) followed by
  `scripts/kickoff-mint-branch.sh` → `MINTED`; then warm + `session_move` unchanged. Owner-visible
  scope question for the batched round (see DECISIONS D2).

- **F2 — a false `dead` verdict on a live coordinator destroyed the Exploration deliverable.** The
  row's staleness rode `lastSeenAt` (last refreshed at the kickoff verbs), so while this coordinator
  idled through a ~3 h background `agent-explore` turn the plugin stamped it `dead`
  (`deadAt` ≈ +2 h, `alertedAt` set), and `firewall.ts:173` inherited that verdict onto the mapped
  child, refusing its only guarded write — the scout's `EXPLORE.md`. The card stayed in Executing and
  the session kept answering turns, so every leg of the verdict was false. The boards skill's verdict
  rule is explicit that absence is unknown, never death, and the lease-era 2 h reap is retired, so the
  derivation contradicts its own doctrine. The plugin has no live-children leg, while a background child
  outliving its parent's turn is the pipeline's normal shape, so "a waiting coordinator is a live run" is
  unenforced today. **Resolution used:** the one sanctioned RUN SUPERSEDED question, answered yes by the
  owner at 10:42, then a fresh `pipeline_claim` (takeover recorded in `kickoff.claim`) and a write-first
  re-scout (`ses_da41744adffeBCrzTx1PlsPb7E`).

- **F3 — every `v2.1.4` literal describing the `pipeline_*` tool surface is stale.** The host is
  `@opencode/cli` 2.4.5. The wording that "those rows are inert future-proofing and the operative grant
  is the `execute` allow" (`boards/SKILL.md:230`, mirrored into `AGENTS.md` via
  `.rulesync/rules/overview.md`) is now the load-bearing falsehood: a missing agent-level `pipeline_*`
  allow row removes the verb from the session's callable set. **Resolution used:** re-proved the surface
  by real calls (`pipeline_status` ok, `pipeline_claim` ok, `pipeline_reconcile_state` absent) instead of
  trusting the docs, and recorded the raw evidence on the card and in `EXPLORE.md` §2/§8.

- **F4 — the launch brief carried facts that did not hold for this run.** It stated
  `Session origin: UNRESOLVED (session resolver unavailable)` and "the card-runner `pipeline_*` verbs are
  NOT registered … do not stall on the missing registry". Both were true of the reconcile session, which
  lacks a `bash scripts/*` grant and has no `pipeline_*` allow rows; this run resolved its origin through
  `scripts/session-origin.sh` and registered normally. **Resolution used:** verified both legs
  independently before writing anything, and recorded the resolved origin in `kickoff.session_origin` so
  every link this run writes is a real link (D4).

- **F5 — `boards/SKILL.md` is already over the configured tool-output cap.** 129 592 B source /
  129 643 B generated against `tool_output.max_bytes: 100000`
  (`.opencode/opencode.jsonc:1479-1487`, raised once already because the boards body truncated at
  ~75 KB), and six of this ticket's items add text to that one file. Any of them can silently truncate
  the skill load. **Resolution used:** measured the file before planning (`wc -c`, `EXPLORE.md` §6) and
  carried trim-or-raise-cap as a batched plan question rather than discovering it after the edits.

- **F6 — the agent-permission surface test contradicts itself.** `tests/agent-perms/surface.sh:748`
  says "four" `pipeline_*` verbs while its `LOCK` tuple enumerates three, and it fails on any new
  `pipeline_*` allow row — so the D1 fix cannot land without re-pinning that test plus
  `tests/card-reconcile/surface.sh`'s `contract.py` grant pins. **Resolution used:** the pins and their
  commands are recorded in `EXPLORE.md` §5 for the planner and the test writer to build on, not to
  rediscover.

- **F8 — `readonly-global-wekan` is unreachable from agent sessions** (`DNS ENOTFOUND
  mcp-mcp-wekan-readonly-headless.default`), so the live rule reads fell back to `dev-boards`
  (`list_rules`/`get_rule`), which served them fine. Owner-local fix (it lives in the machine-global MCP fleet —
  AGENTS.md, not repo files); noted so the next run does not re-discover it.
- **F9 — a wedged session can finish late, and relaunching it burns a duplicate round.** The all-in-one
  `agent-research` session showed three `session.compaction.failed` rows with no file after ~25 min, so it was
  relaunched fresh per the relaunch-FRESH doctrine; it then completed and delivered a consolidated 421-line
  `RESEARCH.md` — the round structure had already diverged by then. **Mitigation used:** the late result's delta
  went to the planner as a mid-run follow-up (rule-action ceiling, import-order hazard, live rule state) rather
  than being lost, and `STATE.json` `research_sessions` now records both rounds' true outcomes. A future run
  should confirm "no output at all" before relaunching a wedged child.
- **F7 — the first research round wedged on compaction and lost its whole round.** `agent-research`
  covering all of S5 at once accumulated three `session.compaction.failed` rows ("Compaction summary
  reached the output token limit (8192 >= 8192)") and wrote nothing: the all-in-one brief made its transcript
  too large to summarize. Per the relaunch-FRESH doctrine a follow-up on the same session would re-trigger the
  same failure. **Resolution used:** split S5 into two serial research rounds with explicit context bounds (no
  whole-file reads over ~20 KB, a cap on searches and fetches, a 4–7 KB target) and an order to create
  `RESEARCH.md` within the first few tool calls, so a partial result survives any later wedge.

- **F19 — a Writer dispatch must be validated against the deliverable's own path, not its file class.** D45 put
  C02 on `agent-dev-pr` because it is prose, but the note lives *inside the ticket folder*, and that role denies
  `edit .agents/plans/*/*` — the ticket-bookkeeping row, where `*` crosses `/`, so it closes every folder-resident
  file rather than only `STATE.json`-class ones. **Resolution used (D50):** the author finished and arm-verified the
  215-line note, staged it outside the repo, and reported the wall with row citations plus the roles whose rows do
  cover the path; `agent-plan` (`edit .agents/plans/**`) lands it with byte-equality proved by
  `git diff --no-index`. No `cat >` bypass, no grant widening, no empty commit.
- **F20 — `aislop ci --changes` would have scored a concurrent sibling's uncommitted work.** C02's author declined
  the gate because the only tree changes were C01's in-flight `tests/**` edits, so a clean verdict would have
  described someone else's diff. **Resolution used:** reported not-run with the reason, gate re-run after the note
  lands. When two children legitimately write different surfaces, a quality gate's *scope* has to be checked before
  its result is believed.
- **F21 — spawned children appear to run `shell '*' → ask` verbs.** Two independent implementers executed `bash`
  suites and `python3` although their role blocks list only `git`/`ls`/`helm` allows plus `shell '*' → ask`, which
  the role contracts say behaves as deny when unattended. **Not acted on (D52):** no grant was widened or narrowed
  on two reports, and no probe was improvised into this ticket's scope. It goes to the owner at the Final Review
  stop as a candidate defect of exactly this ticket's class — documented capability versus enforced reality.
- **F22 — `aislop ci --changes` scores committed diffs only, so an uncommitted chunk sits outside its own gate.**
  With seven files uncommitted the run reported "Scope: 4 changed file(s)" — the Test-Writing commit's
  `tests/opencode/*.test.ts`, not the chunk under review; the `--base HEAD` form scores zero. **Resolution used
  (D54):** the per-chunk suite set is the chunk's evidence, aislop is a whole-tree check, and a reviewer must print
  the scored-file count so a 100/100 cannot imply coverage it never had.
- **F23 — the coordinator's own shell surface was denied mid-session, in forms that had passed hours earlier.**
  `cd … && grep …`, bare `grep -n`, and `bash -c "wc …; tail …"` all answered `Permission denied: shell`, while the
  identically-shaped `bash -c "wc -c …; tail -5 …"` at kickoff had succeeded; the `git add`/`git commit`/`git diff`
  allow rows kept working. No config change was made in between, so the trigger is unidentified — recorded, not
  theorised. **Resolution used:** every verification leg in this run belongs to a child with real shell access, and
  the coordinator reads files with `read` instead of grepping; that was already the role contract, so nothing was
  lost, but a coord that *relied* on ad-hoc shell would have stalled here. Together with F21 this says the shell
  permission surface is not predictable from the rows alone — both go to the owner at the Final Review stop.
- **F24 — editing a suite while a background run of that same suite is reading it produces a bogus red.**
  `agent-test` backgrounded `CF194_RUN_SUITES=1` and then kept editing `tests/agent-perms/surface.sh`; bash re-syncs
  byte offsets on a changed script, so the run died with `line 2179: $'\224': command not found` — a red in a suite
  that was not at fault, correctly surfaced as unexpected by C01's b8 arm. **Resolution used:** run suites only
  after the edits to them are finished, never in the background. A flaky-looking red in a file you are currently
  editing is a race, not a regression; re-run before investigating.
- **F25 — the coordinator dispatched a chunk from remembered scope and under-scoped it by half.** My first C03
  launch brief named only the two `pipeline_*` allow rows and added "change nothing else, not a comment", which
  contradicted the chunk's own Tasks `:16`–`:18` and AC 3: retiring the "the rows are inert future-proofing" claim
  across the boards skill, `overview.md`→`AGENTS.md` and the three board-coord twins *is* the other half of the
  chunk and the card's actual subject. Caught before the commit by reading `chunks/C03.md` after the launch, not
  before it. **Resolution used:** follow-up to the same session with the full surface; the rule for waves 3–6 is
  that the launch prompt is written **after** the chunk file's Tasks and AC sections are read in this session, never
  from the STATE row's one-line title — a one-line title is a summary, and summaries are exactly where stale scope
  lives. Same defect class as the card itself: an authoritative-looking statement that no longer matches the artefact.
- **F26 — a coordinator's rationale can be wrong while its decision is right, and a child that obeys the decision
  while correcting the reason is behaving correctly.** I told the C02 round-4 reviewer not to run
  `tests/cf96-lifecycle` or `tests/wekan-board-provision/surface.sh` because "four of those suites execute `rulesync
  generate`". It kept both unrun as instructed and then told me the reason was false: neither invokes the generator —
  `wekan-board-provision/surface.sh:77` binds `CMD_GEN` to a **path**, not a command — and the generator-writing
  suites are `rulesync-surface.sh` and `agents-md.sh` (C01's b8 arms). The instruction was still the right one (both
  suites belong to C07 to flip, so running them would have surfaced unrelated reds), but a downstream reader taking
  my stated reason as fact would exempt the wrong two suites next time. Rule: when a child contradicts a rationale,
  the ledger records the contradiction, not just the verdict.
- **F27 — RESOLVED: two identical aislop invocations reported what looked like incompatible scopes.** C03's
  implementer quoted "Scope: 4 changed file(s)" and the C02 round-4 reviewer quoted "165 files scored" from the same
  command, which made me record D61's mechanism as unverified rather than pick a winner. C04's implementer settled it
  from a single `--human` report containing **both** lines: `165 files` is the whole-repo **inventory** the engines
  walked (base-independent — the same 165 at `5b968ceb7`, `e9efc32ec` and `00b1bebc6`), while `Scope 4` is the
  **change scope**, and the JSON form exposes only the inventory (`coverage.supportedFiles`). So both readers quoted a
  true line and drew a false conclusion from it. Controls then confirmed D61's mechanism: base `5b968ceb7` → 50
  changed paths, 4 of them `.ts`, `Scope 4`; bases with zero `.ts` in range → `Scope 0`. **Lesson for every hand-back
  from here: name which count you are quoting.** A bare "aislop scored N files" is ambiguous between two numbers in
  the same output, and ambiguity in a gate line is how a vacuous check survives.
- **F28 — a provider 403 killed a child's *run*, not its *session*, and I relaunched into a duplicate.** `agent-test`'s
  C04 leg answered `Provider request failed with HTTP 403: Forbidden`. I read that as a dead session, applied the
  relaunch-FRESH doctrine and launched a second `agent-test` on an audit-first brief — then discovered the original
  session had **recovered** on its own and gone on to complete the entire leg (the `skill_doc` splice, the constants,
  25/26 bite proofs). Two writers on `tests/**` in one worktree is the exact F24 race I had been warning children
  about all run, and it was created by my dispatch, not by anything a child did. **Handling used:** the second session
  was ordered to halt with no further writes and explicitly forbidden from rolling anything back (a second writer
  undoing the first would have destroyed landed evidence), asked to report what it had touched, and told to mark
  itself `halted-by-coordinator-duplicate-dispatch` in the record. **Rule for this run: an error notification is
  evidence about one *run*, not about the *session*.** Before relaunching, check `pipeline_status`/session state and
  whether the session later reports; only relaunch when the artefacts are provably absent. A duplicate child is worse
  than a dead one, because a dead child stops and a duplicate keeps writing.
- **F29 — three mechanical traps that each cost a child time in this leg, recorded so the next one does not pay.**
  (a) `cp --parents /abs/path file .` recreates the **absolute** path under the cwd, so scratch-tree syncs done that
  way are silent no-ops; it produced two false reds (a stale `lib.sh`, a stale suite) before it was caught. Sync a
  scratch tree with `tar cf - $(git diff --name-only) | tar xf - -C <tree>`, and treat a scratch tree that disagrees
  with the worktree as suspect **before** the code is. (b) The `cf194` `lib.sh` F12 guard scans raw text, not parsed
  bash, so a backtick in a `#` comment fails the suite with rc 2 while `bash -n` passes — no backticks anywhere
  outside quoted heredocs, comments included. (c) One non-reproducible transient: `card-runner-registry.test.ts`
  `ENOTEMPTY: rmdir /tmp/card-runner-registry-*/.pipeline`, a teardown racing a pending async write, clean on five
  following runs. Not C04's surface and not fixed; **it belongs to C10's liveness lane**, whose author and reviewer
  should expect to see it and must re-run before believing a red there.
- **F30 — a designed-red head conceals every later arm's own defect, and this ticket's suites are built that way.**
  Three separate finds in C04's grader (`z5`'s mis-resolved cross-skill pointer, `z8`'s `[^ ]*` against a sentence
  containing a space, and `c09 p4`'s phrase grep) share one structural cause: each battery aborts at its first red,
  and that first red is *intentionally* red before the chunk lands, so nobody ever executed the arms behind it. The
  audit that found them read every arm directly instead of running the suite. Standing instruction for the remaining
  waves: before a chunk's first dispatch, audit `tests/cf194/c0<NN>-*.sh` arm by arm for a pattern that cannot match
  the text it names — C05 through C10 have had no such audit yet, and on this evidence a real fraction of the
  ticket's own graders carries that defect.
- **F31 — freeze arms validate only after the commit, and a chunk round that checks them mid-flight will chase a
  phantom red.** `kickoff-branch` m6 and `session-origin` s4/s6 diff the worktree against `BASE=HEAD`, so any
  *authorised* source edit inside a round looks like a freeze breach until it is committed; C04's pointer edits
  reddened them for exactly that reason and cleared the moment `8724fa0ba` landed. They are not stale pins. Rule for
  the remaining waves: run the freeze-pinning suites **after** your commit, and a reviewer judging a dirty tree must
  attribute their red to sequencing rather than filing it. Recorded in `chunks/C06.md`, whose own gate names both
  suites.
- **F32 — a child that returns BLOCKED with a green chunk is doing its job, and the ledger should say so.** C04 half
  2 met every AC of the split itself (`c04` rc 0, z1…z9 green, byte-exact move, reader-view proof) and still refused a
  `DONE` because the wider battery carried reds it had created and could not repair — the repairs live in `tests/**`,
  which D45 denies it. It neither hand-patched the source to please the gate nor reclassified its own reds as foreign.
  Worth naming explicitly because the incentive runs the other way: a `DONE` here would have hidden three unpassable
  arms inside a "successful" chunk, which is the exact failure this card was opened to kill.
- **F33 — I broke `STATE.json` three times with the same edit shape, so the prevention rule is mechanical rather than
  attentiveness-based.** Every incident was the same act: an `oldString` that reached the **end of a block** — sweeping
  up its closing `}` or `]` and the following key — while the replacement stopped short of re-emitting them. The file
  consequently lost an object separator, then a whole closing structure plus `"C06": {`, and a text edit cannot warn
  about that: only a parser sees it, instantly. The first two instances were found by a reviewer running `json.loads`
  and by a reader who noticed a row disagreeing with the run; the third I caught only because I had started reading
  back across every structural boundary. **Rules adopted:** (a) anchor `STATE.json` edits **inside a single field's
  value**, never across a brace or bracket; (b) where an edit must span structure, the replacement re-emits the closers
  verbatim and the result is read back across that boundary before any commit; (c) the strict parse **and**
  duplicate-key check remains a named task in the next child's brief after any structural edit, because the coordinator
  cannot run a parser (F23) and has now failed this exact shape three times on self-discipline alone. **Fourth occurrence, `459715d95`, and the mechanism was different:** not a spanning edit but two
  quoted contract phrases written with **raw double quotes inside a JSON string value**, which no arm could catch because
  `STATE.json` is data rather than a graded surface, and which the C09 reviewer found only incidentally while checking
  something else. Two additions to the rule: **quote phrases inside ledger values with backticks, never with double
  quotes**, and **parse before dispatching the next child, not after** — the file is read-order item 1, so a broken
  version of it stops every session and every reconcile tick, not just mine.
- **F34 — an extracted checker can pass vacuously, twice over, and both cases were caught only by asserting the
  artifact of the extraction itself.** While replaying arms out of band, `agent-test` produced a **0-byte** checker file
  that "passed", because an empty `python3` invocation exits 0; the fix is to assert the extracted file is non-empty
  and to verify its size against expectation before trusting any verdict from it. Separately, a stale
  `scripts/__pycache__/provision-board.cpython-314.pyc` made a grep-based arm fire against **pre-move** strings, i.e.
  the harness was executing a cached module rather than the source under test. General rule for every out-of-band arm
  replay in this run: build the scratch artefact, **assert it is non-empty and parseable**, and clear any bytecode cache
  that could shadow the file you think you are testing. A green from an empty file and a green from a stale module are
  both the D73 shape — a check whose subject is not the thing you believe you are checking.
- **F35 — my chunk briefs named the suites to run, and that list is itself a source of drift.** C07 re-pinned bytes that
  nine suites quote; I briefed C07's reviewer on those nine; `pipeline-models` M5 sat outside every list I wrote and
  carried a needle for a byte C07 deliberately deleted, so it went unseen for two chunks and surfaced only because C06
  ran *its own* whole suite rather than the subset I mentioned. The mitigation is not a longer list — lists are the
  problem — it is a **roster-wide** run at each re-pin boundary, recorded as one command, plus the D77 re-classification
  so a caused red cannot hide inside the foreign count. **Confirmed on the very next leg:** the test author proved
  `pipeline-models` **M8** red *at the merge base*, which means the annotated foreign set was incomplete from birth —
  not because the base was mis-measured, but because it was measured on a roster that never included that suite. An
  annotation list inherits the blind spots of the run that produced it, so it is a snapshot to re-derive, not a fact to
  cite.
- **F36 — an arm-order pin made an implementer reword prose, which is the tail wagging the dog.** `c06-m4` locates the
  first literal `session_move` after the warm-script citation, so C06's new bullet had to say "before the session moves"
  and "no session move" instead of the tool name to keep the leg green. The rewording is harmless and the token still
  stands in its canonical home, but the shape is the one this card exists to complain about: **a test that pins a word's
  position constrains prose that was never its subject.** Reported by the implementer rather than hidden, and routed to
  the test author as a candidate for a meaning-based needle (D73's standing test: can I name the semantic property that
  makes this leg fail?).
- **F38 — my shell's `git merge` deny matches the *text* of a commit message, so a legitimate commit is refused with no
  explanation.** Five `git commit` invocations were rejected before I bisected the cause: the phrase **"merge base"**
  matches the merge-shaped deny pattern wherever it appears in the command line, including inside `-m`. Nothing in the
  error said so — `Permission denied: shell` is indistinguishable from "the coordinator is not allowed to commit", and
  the natural misreading is that policy stopped me. Bisected by substitution across five refusals: the trigger is **that
  token followed by any word**, anywhere in the command line, so "merge base", "merge deny" and "merge matches" are each
  refused while an identical message without the token passes. The workaround is therefore not to avoid one phrase but to
  avoid the token itself in any `-m` text. Note the corollary for this run's convention that commit messages carry the full
  reasoning: a refused commit tempts an agent to *shorten* the message until it passes, which is exactly how evidence
  gets lost from a ledger. Workaround used here is vocabulary ("base commit"), and the real fix belongs to the
  permission rows — they should match subcommands, not message bodies. Recorded because the failure mode is silent and
  the pressure it creates points the wrong way. **Working shape found in C09:** write the message to a file, pre-grep it for
  the forbidden token, and apply with `git commit -F <file>` — the text then never sits on a command line for the matcher
  to read, so the refusal cannot fire blind.
- **F45 — I cited a ledger entry that does not exist.** A review brief told the reviewer to read "FRICTION.md **F45**",
  and F45 had never been written: the file ended at F44. The reviewer checked, found nothing, and reported the mismatch
  instead of inventing a meaning for it. Same root as F41 — asserting from memory rather than measurement — but in the
  direction that wastes someone else's attention, because a reader who is told an authority exists will go looking for it
  and may talk themselves into believing a paraphrase of it. Prevention: cite an id only after opening the file at that
  id, and when in doubt describe the content instead of numbering it. Recorded as F45 so the number in that brief has a
  real referent from now on.
- **F46 — two ways this run's own tooling produced a false green or a false red, both caught by children.** (1) A gate loop
  wrote `echo "$(run_suite …)"`, and the command substitution **clobbered `$?`**: two pre-existing reds were briefly
  reported as exit 0. Capture the status before interpolating, never after. (2) A reviewer validating plugin behaviour
  against a **minimal `/tmp` stub tree** got false reds on every arm that reads repo context — `g17`, `g19` and `t11` read
  the boards skill, `.gitignore` and git itself — and had to move to a full parent-commit worktree to measure the real
  posture. Same family as F34: a check run against an environment that is not the one under test reports whatever it likes.
  Both are cheap to avoid and both were expensive to discover late.
- **F47 — a legal prose insertion was rejected by a positional window in a suite that has nothing to do with the sentence
  it changed.** C-3's fix had to add a clause inside the Reconcile section. The first wording used the word `top-level`,
  which satisfied every prose arm in the boards suite — and reddened `tests/dispatcher` **D4**, whose section-window needle
  takes the **first** occurrence of that word, found 6.6 KB away from the deploy follow-up it meant to bracket. The reword
  was both necessary and strictly stronger. Two lessons. **Out-of-band per-arm replay is not sufficient verification across a
  whole suite roster**: replaying `c09`'s eight arms showed nothing, because the failure lived in a different suite reading a
  different window. And a section-window arm turns any common word into a load-bearing token for the file, so prose in those
  sections is constrained by needles three files away — the same family as F36 and D73, and the reason a "neutral" word choice
  in a legal-text file has to be run against the full roster rather than the obvious suite.
- **F39 — I put an unchecked fact in a launch brief and three lanes repeated it.** C06's blocker was my sentence: I
  wrote that the literal was cited with its home named at `.agents/loops/card-reconcile.md:5` without opening that file.
  The row is bare, the author copied my framing into the skill, the test writer pinned the row (m3) and the path (m1)
  separately so both arms went green around a false conjunction, and the reviewer caught it. Two lessons. **A home
  assertion is a byte-level claim: read the file before you brief it**, especially on a ticket whose subject is
  documentation drifting from reality. And **pin the conjunction, not the halves** — an arm that checks "the path is
  named" plus an arm that checks "the row is bare" proves nothing together, which is why the fix round adds a
  home-and-value arm (n1) rather than only new prose.
- **F40 — a reviewer that measures at the base commit needs a scratch worktree, and should be told so.** To classify
  M8, C06's reviewer detached a worktree at `5b968ceb7`, ran the arm there, and removed it, leaving `git status` empty —
  it self-authorised because my brief said I was not asking for a worktree, and the read-only alternative (extract the
  arm, replay it against `git show`) is how it proved the diagnostics byte-identical anyway. Sanctioned for future
  briefs: scratch worktrees for base-commit evidence are welcome, with the tree removal and cleanliness reported. Not
  sanctioned: any write to a tracked surface.
- **F41 — I put two wrong numbers in a review brief and the reviewer corrected both from git.** I wrote "22 `commits[].sha`
  resolve" when the file holds **20**, and "three commits are missing from `commits[]`" when **five** were
  (`afb00adda`, `2ddb8de82`, `1759b8bac`, `acf380d36`, `a2e64be3f`) — my own round-1 ledger commit had updated the chunk
  record but collected no commit rows, and I never went back. This is the same failure as F33 wearing different clothes:
  I assert ledger arithmetic from memory instead of measurement, and a child that trusts me propagates it into a
  baseline. Prevention, now mechanical: **any count I state about my own ledger must come from a child's parse or be
  labelled unverified**, and a ledger write must update the chunk row and the `commits[]` rows in the same edit, never
  one then "later".
- **F42 — `rulesync generate --check` is version-sensitive, and the failure looks exactly like real drift.** Installed
  **37.0.0** answers "All files are up to date"; `@latest` **46.0.0** rewrites 24 generated agent files and reports the
  difference as drift. The existing rule (PATH 37.0.0, never `npx rulesync@latest`) now has a number attached to it, and
  the reason to keep obeying it is that a false drift report is indistinguishable from a genuine one — the same "check
  whose subject is not what you think" family as F34.
- **F43 — one broken arm inflates the red count about fivefold, because suites chain-run each other.** When
  `tools.sh` exited 1 at t12, five other suites (`skill-surface` t5, `board-provisioning` t7, `rest-overview-v102` t5,
  `create-card-position` t10/t14/t18, `create-list` t4) went red purely because they invoke it and propagate its exit
  code, not because anything in them was wrong. A census that counts red *runs* therefore overstates red *defects* by
  roughly the chain factor, and the D79 figure has to be read that way. Practical rule for this run: classify by the
  **root arm**, state the cascade set explicitly, and never let a cascade be repaired as if it were an independent
  finding — three of the C08 chain-reds cleared on their own the moment the root arm was fixed.
- **F44 — the same aislop command returned two different scores at two nearby states, so a score is not a ticket
  constant.** C08's implementer reported **99/100** with 4 warnings; the reviewer reproduced **89/100** with 42 warnings
  from the identical `ci --changes --base 5b968ceb7 --human` line, the delta being that the reviewer ran after the
  combined commit put the new Python inside the scanned scope. Both runs agree on what the gate consumes — **0 errors,
  above the floor** — and both accept the same four size warnings, so the verdict never moved. Two rules follow: quote
  the score **with the state it was measured at**, since `--changes` reads committed state and a chunk commit changes the
  denominator underneath the next reader; and treat D61's "the profile is typescript and scores none of this" as
  per-chunk rather than per-ticket — for C08 the profile resolved to Python and genuinely scored the changed files,
  which is the first time in this run the quality gate meant something for the chunk under review. Neither number is
  evidence about shell or markdown files, which is the part of D61 that still stands.
  **Third instance, and the cause was not a file at all:** the same line moved 99 → 88 between rounds because **ruff became
  available in the npx cache**, so 36 previously-unavailable Python checks started running. The score measured the toolchain,
  not the tree — report a score with its state *and* its engine availability, and attribute a movement before attributing it
  to anyone's edits.
- **F48 — my lanes dated this ticket's own rulings as tomorrow, in the comments written to record them.** The fresh final
  review's MINOR 1: ten comment citations across `tests/cf194`, `tests/cf140-retire`, `tests/cf178-reconcile` and the jsonc
  cap note read "owner ruling 2026-12-11" when the rulings (D90, the C03/C10 re-pins) landed **2026-12-10** — proven by
  `git show -s --format=%ad` on the ruling commit. No arm can catch this: no test pins "today", so a future-dated
  provenance comment passes every gate silently, and it is precisely the ticket's own thesis — dated prose drifting from
  evidence — arriving in the sentences this ticket wrote about itself. Prevention for future briefs: **state the date in
  the launch brief as a measured value ("today is X per `date`"), and require dated provenance comments to carry the
  ruling's commit sha alongside the date**, because a sha is verifiable by `git show` while a date is only verifiable by
  someone bothering to look.
