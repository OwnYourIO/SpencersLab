---
name: agents-push-pr
description: >-
  Single authority for pushing work to be built and tested remotely — which
  agents may push, the AGENTS.md hard rules a push obeys, what a push triggers
  in CI, PR creation on Forgejo prod (push options measured ignored on this
  build; the pinned API prefix measured working in one call — released by owner
  ruling 2026-12-11 and WIDENED to every `-pr` run by the owner ruling of
  2026-12-12 (AD-254 Q1), merge never; update/comment/close ride the same prefix
  unverified until their read-back), the PR end state whose Open-questions and
  Friction check boxes replace the end-of-run questions, the forge-MCP read-back
  that proves the CI tiers ran, the 15-minute question timeout that lands on the
  PR with a self-selection, the assumed draft/ready PR testing tiers,
  verify-after-push, and the Deployment-stage hook. MUST-loaded by the `-pr`
  agent variants; never auto-selected.
metadata:
  opencode/autoinvoke: 'false'
disable-model-invocation: true
---
# Push work to be built and tested remotely

One authority for the push/PR operation. The `-local` agents never load this skill; agents that do load it follow it exactly.

> **Site facts, read live.** `<forge-host>`, `<forge-owner>` and `<forge-repo>` below are site facts, read live from the control-card `site-facts:` block via the `boards` pointer contract; the `card-runner` plugin defaults are the last-resort fallback. The pinned curl prefix and the credential-fill host line take the read-live values at call time — no host or repo path is hard-coded in this file.

## Applies to

Only the push carriers: `agent-variant-coord`, `agent-board-coord`, `agent-test` (on the `-pr` lane it carries its test commits and the run's FIRST PR — AD-296 C10, owner ruling Q10 2026-12-17) and `agent-deploy` — AD-296 C03 collapsed the implementer/deployer lane into the single push carrier `agent-deploy`; the standalone push twins retired with the C02 collapse (2026-12) and standalone `dev`'s push stays at ask, outside this contract. A commit-only agent that finds this skill in its load list has drifted — it must stop and report instead of pushing.

## Push rules

Push only the run's feature/ticket branch, and only when the run's mandate is remote build/test — the `-pr` invocation is itself the standing user request for that branch push, nothing else authorizes it. Every push obeys the AGENTS.md Hard rules: never `main` and never a refspec that updates `main` (no `HEAD:main`, no fast-forward of the branch tip onto it), never force-push, never rewrite published history; never self-remediate an accidental push — stop and tell the user immediately, remediation is the user's decision. Landing via merge to `main` stays human-owned.

## What a push triggers here

A push is build+test, not deploy: `.forgejo/workflows/aislop.yaml` runs `aislop ci --changes` on PRs (every touched file must clear the score floor with no error findings; migrated off GitHub Actions on 2026-12-09), the forge `build-containers.yaml` PR arm builds and pushes `pr-<branch>-<sha>` to the local registry only (a `prod`-role main merge reaches it through main-sync.yaml's call — or a `workflow_dispatch` run — and publishes `yy.mm.N` + `:latest` + `:main` to both registries — merge = publish stays the split), and the forge `build-charts.yaml` RUNS ON main-sync calls (main-sync invokes it after a prod-main push; its per-object tags-ledger detection replaces the old paths filter) — the GitHub `docker-build.yaml` is a `workflow_dispatch`-only manual fallback, archived under `.github_old/workflows/` and unschedulable since that 2026-12-09 retirement (no push or PR auto-triggers it); ArgoCD syncs only after that user-owned merge.

## PR creation

The PR lives on **Forgejo prod**: `origin` is `https://<forge-host>/<forge-owner>/<forge-repo>.git`, the remote every `-pr` push already writes and the one the reconciler's "did it land?" lookup reads. No new credential is in play. The git helper the push already uses (`credential.helper=!'/home/coder/.config/openchamber/bin/git-credential-openchamber'` with `credential.usehttppath=true`) answers user `dev` plus a Forgejo PAT, and cf-178 **D10** records that PAT authenticating against the HTTP API. This contract's shape is therefore **reuse of the existing git credential** — no mint, no new secret, no wrapper script (owner ruling 10 as narrowed by OQ-22).

**Route 1 is measured and unavailable on this build (2026-12-08, cf-178 **D87**); Route 2 works — measured 2026-12-08, `POST /pulls` → 201, PR #192 (cf-178 **D88**) — and reaches an agent run only through the policy line in USER-OWNED below, which the owner ruling of 2026-12-11 released for create/update/comment and the owner ruling of 2026-12-12 (AD-254 Q1) widened to every `-pr` run; what held it was never capability.** The owner's authorised push ran the probe this ticket had deliberately refused to guess about: `git push -u origin <branch> -o title="…"` completed successfully and **the push option was silently ignored** — the server's own reply was a *"Create a new pull request for '…'"* link, and a read of the open-PR list showed no new PR. No error and no rejection: silence, not success. What D87 then got wrong was the inference — that the only route to a PR on this instance is a human opening the compare URL. The documented **two-step** form really does fail (shell state does not survive between tool calls, so the captured variable reads back empty in the next call — see USER-OWNED), but the **single-call inline-substitution** form of Route 2, with the capture and its consumption inside one shell, was run by an `agent-dev-pr` lane (retired 2026-12 by AD-296 C03) on the owner's instruction and **opened PR #192**: `https://<forge-host>/<forge-owner>/<forge-repo>/pulls/192`. A sample-of-one negative result had been written as an impossibility. `gh pr create` is unavailable here — `gh` is uninstalled in this workspace, `tea` is uninstalled too, and the branch is not pushed to GitHub at all, so that leg was doubly dead and stays named only as the historical route; when nothing was created, hand the user the compare URL `https://<forge-host>/<forge-owner>/<forge-repo>/compare/main...<branch>` and say no PR was opened. Never report or comment a PR that was not created. **The lesson is wider than this route and belongs in the file a lane reads before it pushes: this forge build accepts arguments it does not implement, so a caller must verify the *effect* of its call, never the absence of an error** — the same day's board reads showed `create_card` accepting a `position` argument it ignores and its documented `parent_id` PUT route answering 405. D88 widens the rule to **negative** results: prove a route closed by exhausting its command shapes and reading back each attempt, never by trying one shape once — "the forms I tried fail" is not "the task is impossible".

### Route 1 — git push options (zero new HTTP surface; **measured 2026-12-08: ignored by this build**)

A Forgejo instance that accepts certificate push options opens the PR over the already-granted `git push`, with no HTTP call and no token handling at all — **this build does not accept them, so the command below pushes the branch and creates nothing** (cf-178 **D87**):

```bash
git push -u origin <branch> -o title="…"
```

Pass no `-o base=`: Forgejo takes the PR base from the repository's default branch, so the option is redundant here, and it is refused by this repo's own floor — `git push*main*` matches the literal token `main` anywhere in the command text, so `-o base=main` answers **deny** on every push-capable file (measured 2026-12-08 through the shipped last-match model: `agent-coord-pr` and `agent-board-coord-pr` row 102 — both retired 2026-12-19 by AD-386 C04 into the survivors `agent-variant-coord`/`agent-board-coord`, which carry the same floor rows — `agent-dev-pr` row 40, `agent-dev-deploy-pr` row 39, `code-pr` row 74 — the last three retired 2026-12 by the AD-296 collapses), while the same push without the option answers **allow**. The floor catches **any** push option whose value contains `main`: a title that mentions `main`, a `head=…main…`. That is a property of string-prefix permission matching, not of Forgejo — the matcher reads the command as text and cannot tell a base refspec from a word in a title. Do not answer the denial by re-wording the push past the floor or by weakening the row: the floor is what stops a `-pr` session from advancing `main` (AGENTS.md Hard rules), and when the PR text genuinely cannot avoid the token, hand the push to the owner — Route 2's create call is the released route and every `-pr` run may take it at its end state (see USER-OWNED), and the compare URL named below is the human route.

**Measured 2026-12-08 (cf-178 D87), so this route is no longer unprobed — it is unavailable here.** The owner-authorised push carried `-o title="…"` and deliberately no `-o base=` (D66: the literal `main` in the command text trips `git push*main*`). The push succeeded, the option was accepted and ignored, the server's reply offered to create a pull request, and the read-back of `…/pulls?state=open` showed no new PR. **Silent acceptance, not refusal** — so judge this route by the PR list, never by the push's exit status. No claim is made about other Forgejo builds; what is settled is that **this build ignores push options** — a fact about push options, not about PR creation: Route 2 below is agent-reachable and measured working, and it is held from a run by owner policy except on the `-pr` lane (owner ruling 2026-12-11, widened to every `-pr` run by the owner ruling of 2026-12-12, AD-254 Q1).

### Route 2 — the pinned API prefix (what options cannot do): **works — measured 2026-12-08, `POST /pulls` → 201, PR #192**

The measured working shape (cf-178 **D88**) — the capture and its consumption sit **inside one shell**, so nothing has to persist between calls. Quote it exactly; prose loses the shape:

```bash
curl -s -X POST -H "Authorization: token $(printf 'protocol=https\nhost=<forge-host>\n\n' | git credential fill | awk -F= '/^password=/{print $2}')" \
  -H 'Content-Type: application/json' -d @<ticket-folder>/PR-body.json \
  https://<forge-host>/api/v1/repos/<forge-owner>/<forge-repo>/pulls
```

**The two-step form fails, and this is why.** This contract previously documented the capture in one tool call and the `curl` in the next, joined by a shell variable. Shell state does not survive between tool calls, so the variable measures `len=0` in the call that needs it (D75, re-measured by the D88 lane before the create succeeded). The honest clause is about **persistence**, not capture: any shape that carries the credential across calls is dead; a shape that consumes it inside the same command string works, and that is the shape above. No credential text appears in the command string or in any output — the command carries the capture expression, never the secret.

The measured facts of the create, all read back (cf-178 D88): `POST` answered **201**; the authenticated identity is **`dev`**; the read-back showed PR **#192**, `head` = the ticket branch at `bf8a0e9c4`, `base` = `main`, `merged: false`, body byte-identical to `PR-body.json`. The authenticated repo-endpoint read reports `{"admin":true,"push":true,"pull":true}` for this credential against `pull` only anonymously — it is **merge-capable** on this repo, which is what makes the USER-OWNED section a policy boundary rather than a wall.

The envelope is `{"head":"<branch>","base":"main","title":"…","body":"…"}` and the body comes from a file. The file is also why this envelope may carry `"base":"main"` when Route 1's push could not: the floor matches **command text**, so JSON sitting inside `-d @file` never reaches it, while the same token written as `-o base=main` was command text and tripped `git push*main*`. Do not "clean up" the envelope onto the command line — that puts the token back where a text-matching floor reads it. What the grant pins is a command prefix, one host and one repo path — `curl *https://<forge-host>/api/v1/repos/<forge-owner>/<forge-repo>/*` plus `git credential fill*` — and that is the whole of what a string-prefix row **can** pin: it constrains the start of the command string, not its flags, its later arguments, or what a pipe does with its output. Measured through the repo's own last-match model, `curl -k <pinned>`, `<pinned> <second-URL>` and `<pinned> | sh` all match the allow. So one host, one repo path, no admin route and no `-k`/`--insecure` are the rule a run follows and that review enforces — they are not a property of the row, and D56's follow-up card carries the row shapes that could make them one. D88 settles D56's segmentation question in the permissive direction **as observed** — the single-call form ran on a live lane — which is evidence about behaviour, not a re-derived matcher model.

The same prefix carries everything push options cannot do:

- **update** title or body: `PATCH …/pulls/<n>` with `{"title":"…","body":"…"}`;
- **close**: `PATCH …/pulls/<n>` with `{"state":"close"}`;
- **comment**: `POST …/issues/<n>/comments` with `{"body":"…"}`.

These three legs are **documented, not verified** on this build — only the create call above has been measured; verify each leg's effect by its own read-back, the rule Route 1's silence taught.

### Create-or-update, and multi-PR tolerance (AD-296 C10, owner ruling Q10 2026-12-17)

The creation call is **create-or-update**, decided by a read: BEFORE any POST, list the branch's open PRs by head (the `readonly-forgejo` list-by-head read); PATCH the body/title when one exists, POST only when none does. At most one open PR per branch — a second PR is never created for a branch that already has an open one, and the deciding read is what forbids it. A run is NOT limited to one PR: a run whose work spans several branches ends with several PRs, one per branch, each read back by head so nothing is guessed. The run's FIRST PR is opened by the `agent-test` session right after planning (`agents-role-test` owns that leg) and updated by the coord at close-out; the close-out enumerates every PR of the run by head branch — number, branch, full markdown link per the Always-link law below — never collapsed to "the PR" (`agents-role-coord` steps 3 and 10 own the PR LIST record; cite, never restate).

**Always-link rule.** Any PR mentioned to a user — in a RESULT, in a board card comment, or in a run's final summary — carries its full URL (`https://<forge-host>/<forge-owner>/<forge-repo>/pulls/<n>`), never a bare number.

Every card-driven run's PR body carries the card-link footer on its own line:

`wekan-card: AD-<cardNumber> · <slug> · card=<_id> · <url>`

It is the R5 layer-3 accelerator (humans won't type it; branch name + `Card:` trailer stay the durable join), and it carries `card=<_id>` — the WeKan card `_id`, never the `card_number`, which re-counters on board moves and is display-only, never a join key.

**Lineage block (AD-296 C13, owner ruling Q10).** EVERY PR the run holds — not only the first, a multi-PR run carries the block on each of them — carries, beside the footer above, a markdown link to the CARD and a markdown link to the COORD SESSION: the two join keys the reconcile needs. One home each, cited never copied: the card link is the precomputed `cardLink` the reconcile read hands the run (the boards skill's Always-link rule owns its canonical form), and the session link is `$(SESSION_URL_BASE)/?session=<sessionID>` for this run's coordinator (`kickoff.coord_session`; the `SESSION_URL_BASE` and `/?session=` forms are owned by the boards skill's Config constants law). The PR NUMBER has no row field — the precompute row carries `prUrl` only — so an agent that needs the number for prose (or for the body of a sibling branch's PR) reads it through `readonly-forgejo` by head branch: one read, never a guess, and the row's closed key set stays as shipped.

### The remotes, corrected (O5), and the credential premise (O4)

O5 (RULED 2026-11-23) stands as a fact about two remotes, and this paragraph is corrected to the way reality already ran: `origin` = **Forgejo prod** holds the branch, the PR and the reconciler's "did it land?" lookup; GitHub (`github.com/ownyourio/SpencersLab`, reached over SSH by the `upstream` remote) is the main-mirror this repo syncs to by other means, and it holds neither the agent branch nor a PR for it. The old text of this section opened a GitHub PR for a branch that was never pushed there — that is the split-brain this citation named, now resolved by pointing the contract at Forgejo instead of documenting the divergence. **cf-178 D10 correction (2026-12-07):** cf-140 **O4**'s premise that "no Forgejo PAT exists or is used" is contradicted by evidence — a Forgejo PAT does exist and authenticates through `git-credential-openchamber`, and every `-pr` push has been using it all along — so what O4 reserved for its own ticket (a mint) was never the missing piece; the missing pieces were an HTTP grant, a PR CLI and this contract. O4's "do not mint a new branch-lane PAT" ruling is untouched: this chunk mints nothing.

### USER-OWNED by policy: the probe, the push and the PR

**This is a policy line, not a capability line, and the contract must not teach it as a capability.** Since D88 the record knows: the Route 2 single-call shape is reachable through the shipped rows — the pinned `curl` prefix plus the admitted `git credential fill*` row compose into a working API call, and an `agent-dev-pr` lane (retired 2026-12 by AD-296 C03) proved it end to end by opening PR #192 on the owner's instruction. The credential resolves to the `dev` PAT, whose own repo-endpoint read reports `admin: true` on this repo — **merge-capable**. So every `-pr` lane holding those two rows can create, update, comment on and even merge a PR; what stops it beyond the slice the owner released is this contract and rulings 10 + 19, narrowed by the dated ruling below. An agent that ignores the policy can cross the line — no row structure stops it. Never write or read any sentence below as a lane being *safe because incapable*: the lane is capable, and everything outside the released slice is forbidden.

**The ruling (owner, 2026-12-11 — OQ-3, RATIFIED, cf-251), WIDENED (owner, 2026-12-12 — AD-254 Q1, DECISIONS D12).** Agent-side PR **create**, **update** and **comment** over the pinned curl transport are released to **every `-pr` run**, on that ticket's own PR, at that run's end state. The 2026-12-11 release reached only a `Deployment`-checked `-pr` run and closed with "and nothing wider"; the 2026-12-12 re-ruling supersedes exactly that scope as far as it reached, so the checked bit no longer gates the three verbs — the checked `Deployment` bit still NAMES the run's claimed VERIFIED depth (read back through the step-10 deploy watcher's CI reads, `agents-role-coord` step 10 — cited), which is a different question. What the two rulings never opened stays shut: **merge, and every form of advancing `main`, stay human-owned unconditionally** — a released set that carried the merge would make the run its own landing gate; a PR **close** and any PR that is not this ticket's stay owner acts; and a `-local` run may run none of the verbs.

What stays technically true (D75): shell state does not persist between tool calls. That kills the two-step form and every other shape that carries the credential across calls — but it says nothing against the single-call shape, which runs. Everything neither ruling named is unchanged: the run-level posture on this lane is the released three verbs plus the push and the token-less pinned reads (step 2 and the repo-endpoint call below); a close, a merge, or a PR that is not this ticket's stays an owner act by policy. Whether to narrow the `curl`/`credential fill` rows now that they demonstrably reach a merge-capable credential is the owner's decision alone (rulings 10 + 19). A `-local` run may run none of them. This section's earlier sentence that "this ticket's `Lifecycle` carries no `Deployment` check, so no agent of it fires these commands" was cf-178's fact about cf-178; it is history here, not a live limit.

**Which probe belongs to which actor.** Step 1 stays an **owner act**, and its surviving reason is scope, not capture: `/api/v1/version` and `/api/v1/user` sit **outside** the repo-scoped prefix the curl row admits, so on an agent they answer deny (coord twins) or ask (the other three) under the matcher model C05 read. D88 retired the section's second reason — the claim that a `TOKEN="$(…)"` assignment matches no row so the capture itself is unreachable — because the single-call capture demonstrably ran. Ruling 10's narrowness still holds where it was measured (the host-level endpoints are ungranted); it is no longer a claim that the credential is unreachable inside the pinned prefix. There it is reachable, and policy owns it. The **agent-runnable check inside the existing grant** is the pinned repo endpoint:

```bash
curl -s -o /dev/null -w '%{http_code}\n' \
  https://<forge-host>/api/v1/repos/<forge-owner>/<forge-repo>/
```

The trailing slash is load-bearing — the row's pattern ends `…/SpencersLab/`, so the bare repo path with no slash matches nothing and falls to the baseline (measured both ways). What that status-code call establishes is that the API answers and this repo's path is routed. **The status code alone proves nothing about authentication here: the pinned endpoint answers anonymous `200` (measured 2026-12-08), so a status-code-only check is a trap on this repo — an auth probe must compare the `permissions` block** (`{"admin":true,"push":true,"pull":true}` with the credential, `pull` only anonymously). The credential check stays step 1, with the owner.

```bash
# 1. OWNER ONLY (see above): is the credential API-valid from the main checkout?
TOKEN="$(printf 'protocol=https\nhost=<forge-host>\n\n' | git credential fill | awk -F= '/^password=/{print $2}')"
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: token $TOKEN" \
  https://<forge-host>/api/v1/version
# 2. push the ticket branch (never main, never force)
git push -u origin cf-178-feat-agent-context-checklists-reconcile-tuning
# 3a. push options: MEASURED IGNORED by this build (2026-12-08, D87) — the branch
#     pushes, no PR appears. Kept for a build that honours them; verify by reading
#     …/pulls, never by the exit code. NO -o base=main: the word 'main' in the
#     command text trips this repo's own git push*main* floor.
git push origin cf-178-feat-agent-context-checklists-reconcile-tuning \
  -o title="feat(agent-context): never hand-create card checklists; reconcile/coord tuning (AD-178)"
# 3b. or create via the API. The shape is Route 2's single-call quote ABOVE — this
#     file and this repo quote the create call exactly once, there; it is cited
#     here, never re-quoted. MEASURED WORKING (2026-12-08, D88): POST answered 201
#     and PR #192 read back. RELEASED by the owner ruling of 2026-12-11 to
#     the Deployment-checked -pr run and WIDENED by the owner ruling of
#     2026-12-12 (AD-254 Q1) to every -pr run, for create/update/comment on
#     its own ticket PR; merge stays the owner's. The two-step form printed
#     here belongs in ONE owner
#     shell where the assignment survives to the curl; in an agent the per-call
#     form dies (shell state does not persist) while Route 2's single-call shape
#     runs. Do not present either as technically closed to a willing lane.
#     Body: this ticket's PR-body.json, envelope {"head","base","title","body"}.
#     curl -s -X POST … -d @<ticket-folder>/PR-body.json  …/pulls   ← see Route 2
# 4. the human route, still valid: open this URL in a browser and create the PR by
#    hand. It stopped being the only route when 3b was measured (D88).
#    https://<forge-host>/<forge-owner>/<forge-repo>/compare/main...<branch>
```

The `TOKEN="$(…git credential fill…)"` shape is deliberate: the helper is the only source of the secret, so it never sits in a script, a shell history line an agent typed, or a reviewable file. **Never paste a literal token into any file, comment, commit message, card, RESULT or log** — a token that appears in a diff is a rotated token, and a shell grant that took a token as an argument would be an exfiltration path.

`PR-body.md` (the human-readable body, for the compare-URL hand-off) and `PR-body.json` (the API envelope above) are authored by the ticket's docs lane, C08, in the ticket folder; this contract only names the slots so the commands are copy-pasteable.

## -pr testing flow (assumed)

What the `-pr` family may count on once it pushes a ticket branch: linting runs automatically (a future plugin runs it for the `-pr` family — ledger card L3), CI performs the builds and the tests, and the PR's lifecycle state selects the tier.

- **Draft PR — the unit tier.** GitHub runs `pull_request`-triggered workflows while a PR is draft — the ready tier's `draft == false` guard below exists precisely because they do — so the unit tier rides plain `on: pull_request`: its default types (opened, synchronize, reopened) fire during the draft.
- **Ready PR — the integration tier.** A second workflow keyed `on: pull_request: types: [ready_for_review, synchronize]` with the draft guard `if: github.event.pull_request.draft == false` — `synchronize` keeps it re-running on new commits after the PR leaves draft. Skipped checks can report a stale pass on a draft-to-ready transition, so the required-check list stays aligned with the ready-stage workflow (guidance for the CI cards, not for an agent run).

Coverage shapes per surface:

- **k8s charts — unit:** load the impacted chart(s) into the test environment, then a playwright login/verify/logout walk over every accessible ingress or gateway object lacking the `skip-testing` annotation (settable in Chart.yaml). **Integration:** the same walk plus a restore of the most recent production kopia backup into the test environment, with data presence confirmed after login. Ledger cards: L7 (test-environment loading and the exact skip-testing key), L8 (the playwright mechanics), L9 (the kopia mechanics), L10 (the charts PR flow).
- **services:** the same tier flow performed at the `services/` location — ledger card L11.
- **containers:** builds ride the forge `build-containers.yaml` PR arm — a `dev`-role PR pushes `pr-<branch>-<sha>` to the local registry only, and merge = publish stays the split (a `prod`-role main merge publishes `yy.mm.N` + `:latest` + `:main` to both registries through the main-sync fan's call); each container's `testing/` folder ships a values.yaml carrying an app-template that defines how to run the container, and the tests execute against it — ledger card L12.
- **Test credentials:** one shared dev/test username and password arrive as agent env vars (`$LAB_TEST_USER` / `$LAB_TEST_PASSWORD`), consumed by the agent and the tests alike; how they reach the agent env (k8s Secret plus `coder_env` in the Coder template) is part of L10.
- **When tests do not exist yet:** prefer live playwright-MCP actions if the app is reachable; otherwise write the tests from prior research and update them once the app runs.

Mechanics ship under those follow-up ledger cards (L7-L12); this section is the contract with them assumed in place — no agent run implements, probes, or re-derives any of it.

## Verify after push

Confirm the push landed — `git ls-remote origin <branch>` must show the remote branch — then report the commit range and the CI expectation above in the RESULT handoff (or the board card comment). A push's exit code says the ref moved and nothing else: if the command carried any argument (a push option, a flag), verify that argument's **effect** by a separate read, because this build accepts an argument it does not implement and reports no error. D88's mirror rule: the same duty of proof runs on **negative** findings — before writing that a route is closed, exhaust its command shapes and read back each attempt's effect; one failed shape proves that shape failed, nothing more. A failed push is reported, never retried with force: failure usually means the remote moved, and only the user decides the next move.

**On every `-pr` run the report is not the read.** After the push and the PR the run's step-10 deploy watcher verifies the CI tiers by READING them through the `readonly-forgejo` MCP — `list_workflow_runs` scoped to the head sha, `get_workflow_run` for a run that list names, `get_action_job_logs` on the job that failed — never by assuming a tier ran because a branch moved. The test session is a reader of the same reads on its own FIRST PR — its expected-red/missing-red adjudication (`agents-role-test`) rides these very calls. "Deployment reached" means those runs read back GREEN on the head sha; a run that has not started yet is not green and not red, it is unfinished, so re-read rather than infer. A RED run is a fix round routed through the run's dev variant, the fix riding the same branch the PR reads; a run never hands off claiming deployment on a red or a missing read. The three reads ride `readonly-forgejo` and nothing else: the Actions job-log endpoint is v16+ (this fleet runs 17.0.2), and the `dev-forgejo` tier deliberately pre-excludes the v16+ Actions tools, so the dev forge cannot answer a CI read. The `-pr testing flow` section above says WHAT CI runs; this says how a run proves it ran.

## PR end state (the `-pr` lane)

The END-OF-RUN SHAPE, in order, on every `-pr` run: (1) the step-8 final review returns APPROVED; (2) push the ticket branch under Push rules — the `-pr` invocation is itself the standing request, unchanged by the re-ruling; (3) the ticket's PR EXISTS by now — the run's FIRST was opened by `agent-test` after planning — so the close-out leg is a create-or-update UPDATE of it: read the branch's open PRs by head first, PATCH when one exists, POST only when none does (create-or-update section above; the Route 2 single-call shape is quoted once in this file under **Route 2 — the pinned API prefix**, cited everywhere else and never re-quoted); (4) launch the step-10 deploy watcher (`agents-role-coord` step 10 — cited), which reads the CI tiers back GREEN on the head sha through `readonly-forgejo` (Verify after push) and reports back once verified complete or "PR open, merge human-owned"; (5) the step-9 report and the card hand-off, enumerating the run's PR LIST by head branch — every PR of the run, never collapsed to "the PR" (Q10).

The 2026-12-12 re-ruling (AD-254 Q1) moved WHO releases the PR and WHERE it sits — every `-pr` run, at end of run, once the final review lands — while the checked `Deployment` bit NAMES THE DEPTH (Q2): the watcher's read-back is the verification on every `-pr` run — on a checked run the stage counts as reached only when that PR's **builds AND tests read back green**, never when a branch merely got pushed, and an unchecked run gets the watcher but says "PR open, review it there" and claims no verified depth.

The body is the ticket folder's `PR-body.json`, and it ENDS with two checklist blocks — `## Open questions` then `## Friction`. The question format is ONE written shape per medium and this block is the PR-body home (the card-comment medium's home is the `boards` Batched question protocol — the two never contradict): ONE checklist item per question, its possible answers as SUB-ITEMS — one box per option — the taken answer's box ticked (`- [x]`), the rest left unticked; `## Friction` keeps its one `- [ ]` line per item:

```markdown
## Open questions
- [ ] <the question> — why: <one line>
  - [ ] <option a>
  - [x] <option b — the run's choice or best guess>
  - [ ] <option c>

## Friction
- [ ] <one-line summary of the FRICTION.md item> — resolution used: <one line>
```

Each box is self-contained: a reader who never opens the ticket folder can read the item, see what the run assumed, and answer it on the PR — tick the option's box, never the question's. The `## Open questions` block's items source from the ticket folder's `QUESTIONS.md` — one item per ledger entry (question, its options as sub-items, the taken answer, the rung), ticked on resolution (D6/R5); `## Friction` sources from `FRICTION.md` as before. On these runs the two blocks REPLACE the end-of-run question round — the plan's leftover questions and every open friction item ride the boxes (`agents-role-coord` step 9 owns which items go where; the ask's channel is the question-channel table in `agents` — cited, never restated; `question` stays allowed and the batched plan round is untouched). A box the run later resolves gets its body-PATCH re-post with the option's box ticked and the answer in its line, so the PR is a live ledger, not a dump.

**Merge stays human-owned UNCONDITIONALLY.** The check boxes are a hand-off, never a queue: an unchecked box is the owner's call, and no verdict, green CI or filled-in box licenses this lane to land anything (AGENTS.md Hard rules; the ruling of 2026-12-11 released create/update/comment and deliberately left merge out).

## Question timeout (15 min → PR comment + self-select)

Asking is NOT removed here. A `-pr` run asks its questions with the `question` tool exactly as before — the phone push and the Form stand — and it does not time its own wait: the 15-minute window is `questionWindowMs`, evaluated by the reconciler's tick (the `boards` skill's Awaiting Answers subsection owns the breach mechanics and the clock; DECISIONS OQ-10 records the honest bound — a breach settles at the next tick, so real latency is 15 minutes … one tick, and a tighter schedule is the owner's toggle).

A `-pr` run whose parked question is breached while its ticket PR is open is settled with the SECOND sanctioned message — the `-pr`-with-PR spelling, one per family, byte-equal in both its homes:

"card-runner: question unanswered >15 min; recorded on the card and posted on the PR with its options and the run's chosen answer; make plan-folder state current, mirror the choice on the card, self-select and continue; the card stays Executing and a user answer still lands as a card change."

On that message the run does NOT stop. It (1) posts a PR comment through the pinned transport's comment leg (`POST …/issues/<n>/comments`) carrying the question, the options it offered, the option it chose and why; (2) records the same choice in a card comment beside the breach step's record of the ask, and mirrors it into the PR body's `## Open questions` block with that box ticked, on the body-PATCH leg; then (3) CONTINUES on the chosen answer. Every one of those writes is proven by its own read-back — the comment and PATCH legs were documented-not-verified when the ruling landed, and this section is where they get their first read-backs, the rule Route 1's silence taught. A timed-out question therefore never parks the ticket: it lands on the PR where the owner sees the ask, the options and the pick, and can overturn it.

Everything else keeps today's stop-cleanly behavior byte-unchanged: a `-local` run and any run with no PR open take the original message and stop cleanly — "card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session." (the `boards` skill's Sanctioned stop paragraph is that spelling's normative home, and this file quotes it only so a lane can tell the two spellings apart without opening another file). The PR is still opened at the END state, so a `-pr` run parked mid-plan has no PR to settle on and keeps this spelling whichever lane it runs on. Two spellings exist because two families of run end differently — never paraphrase one into the other, and never invent a third.

## Deployment stage hook

The deploy launch is step 10's (`agents-role-coord` — cited): on every `-pr` run the coordinator launches its deploy watcher after the step-9 report, so the push/PR of this skill feeds the watcher and the action is complete only when the watcher's CI reads above come back green on the head sha and the PR carries its end-state blocks; the checked `Deployment` bit names the claimed depth (checked = VERIFIED read-back, unchecked = "PR open, review it there"). `-local` variants answer Deployment through step 8b's checked-Deployment fixer, or with "ready — commits local" when unchecked, and stop: they neither push nor claim deployment, because deploy arrives only after the user merges.
