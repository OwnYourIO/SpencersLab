# VERIFY-pr-lane — the `-pr` lanes before and after C05

Ticket: `.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/` · Chunk: **C05**, Task D · Written 2026-12-07.

Answers the card's two "verify it works" asks with observed rows, not promises: *can a `-pr` run commit its deploy fix work*, and *can it create and update PRs in Forgejo*.

| | revision | proof |
|---|---|---|
| BEFORE | `1b2eda4dc^` = `568510141` | every before-row below was read with `git show 1b2eda4dc^:.rulesync/subagents/<file>` |
| AFTER | this branch's tip | every after-row was read from the working tree with the same parser |

Two revisions of the work: rows + skill contract `1b2eda4dc`, prose `4074cd280`, test re-pins `4dcb78596` / `edab95d01` / `e62bacede` / `cac6491c6`.

**Anchor convention.** `file.md:A-B` is the line span of one parsed permission row, `A` = its `- action:` line, `B` = its `effect:` line, measured in `.rulesync/subagents/`. EXPLORE area E quotes the same rows one line apart (it cites the `resource:`/`effect:` lines); its §H6 `L38-40` for the coord-pr deny baseline is **wrong** — the row is at `:10-12` in the source and `:12-14` in the `.opencode/agents/` mirror at both revisions. Nothing in this file relies on an anchor it did not re-measure.

## Authorities this chunk executed under

| citation | what it decided | where it is recorded |
|---|---|---|
| **cf-76 D7** | the design-time deny: a deploy fixer staged nothing, its coordinator committed | `.rulesync/subagents/agent-dev-deploy-pr.md` (BEFORE rows), EXPLORE area E |
| **owner ruling 9 (2026-12-06)** | **changes cf-76 D7** for `agent-dev-deploy-pr`: it commits its own fix work and reports hashes | DECISIONS "Owner ruling round 1" table row 9; DECISIONS D13 |
| **2026-12-04 precedent** | the same repeal already applied to `agent-dev-pr` — the reason `tests/agent-perms` A11 and `tests/standalone-agents` S3 were re-pinned rather than re-argued | `pipeline-role-coord` Git section; `permissions.md` `dev-deploy-pr` cell |
| **owner ruling 10, narrowed by OQ-22 (2026-12-06)** | unlock the Forgejo path as **row repair only** — "They already have access, they just need the agent privs fixed to be usable": no wrapper script, no new secret, no mint | DECISIONS D13 (OQ-22), grounded by DECISIONS **D10** |

## 1. Before / after — all five `-pr` variants

### 1a. BEFORE (`1b2eda4dc^`, sources under `.rulesync/subagents/`)

| variant | commit posture | push posture | HTTP / credential |
|---|---|---|---|
| `agent-coord-pr` | ALLOW, implicitly — rides the broad `shell / git * / allow` row `agent-coord-pr.md:143-145` | ALLOW — same row; floors `git push*main*` `:347-349`, `git push -f*` `:356-358`, `git push -P*` `:359-361` | **DENY** — file opens with `action: '*' / resource: '*' / effect: deny` at `agent-coord-pr.md:10-12`; no curl row existed |
| `agent-board-coord-pr` | ALLOW, same mechanism `agent-board-coord-pr.md:143-145` | ALLOW — floors `:347-349`, `:356-358`, `:359-361` | **DENY** — baseline `agent-board-coord-pr.md:10-12` |
| `agent-dev-pr` | ALLOW — `git add *` `:154-156`, `git commit *` `:157-159` (owner ruling 2026-12-04) | ALLOW — `git push*` `:160-162`; `git push*main*` `:163-165`; four force forms from `:166-168` | **ASK, therefore dead unattended** — `agent-dev-pr.md:135-137` `shell / '*' / ask` |
| `agent-dev-deploy-pr` | **DENY** — `git add *` `:134-136`, `git commit *` `:137-139` (cf-76 D7) | ALLOW — `git push*` `:140-142`; `git push*main*` `:143-145`; force from `:146-148` | **ASK** — `agent-dev-deploy-pr.md:118-120` |
| `code-pr` | ALLOW — `git add*` `:79-81`, `git commit*` `:82-84` | ALLOW — `git push*` `:260-262`; `git push*main*` `:263-265`; force `:269-278` | **ASK** — `code-pr.md:64-66` |

Control row, deliberately unchanged in both states: the plain `agent-dev-deploy` denies `git add *` `:134-136` and `git commit *` `:137-139` and additionally denies `git push*` `:140-142`, over the same `shell / '*' / ask` baseline at `:118-120`.

### 1b. AFTER (this branch's tip)

| variant | commit posture | push posture | HTTP / credential — the two rows C05 added |
|---|---|---|---|
| `agent-coord-pr` | unchanged | unchanged; floors now `:358-360`, `:367-369`, `:370-372`; `git *` allow now `:154-156` | `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*` **allow** `:139-141`; `git credential fill*` **allow** `:142-144` — both after the `:10-12` baseline, both before the `git *` allow so the push tail stays last |
| `agent-board-coord-pr` | unchanged | unchanged (same spans) | same two rows at `:139-141` and `:142-144` |
| `agent-dev-pr` | unchanged (already ALLOW) | unchanged; `git push*` now `:171-173`, `git push*main*` now `:174-176` | same two rows at `:152-154` and `:155-157`, after the `:135-137` baseline |
| `agent-dev-deploy-pr` | **ALLOW — the change**: `git add *` `:147-149`, `git commit *` `:150-152` | unchanged; `git push*` now `:153-155`, `git push*main*` now `:156-158` | same two rows at `:135-137` and `:138-140`, after the `:118-120` baseline |
| `code-pr` | unchanged | unchanged; `git push*` now `:271-273`, `git push*main*` now `:274-276` | same two rows at `:81-83` and `:84-86`, after the `:64-66` baseline |

Mirror rows carry the same effects at their own numbering (`.opencode/agents/`): baseline `agent-coord-pr.md:12-14`; curl/credential at `:108`/`:111` (both coord twins), `:117`/`:120` (`agent-dev-pr`, `agent-dev-deploy-pr`), `:72`/`:75` (`code-pr`); `agent-dev-deploy-pr` mirror `git add *` `:123-125` / `git commit *` `:126-128` now allow.

Alias law held, measured rather than asserted: `agent-coord` vs `agent-coord-local` 120 rows each and **row-identical**, `agent-board-coord` vs `agent-board-coord-local` 125 each and identical, `dev` vs `dev-local` 47 each and identical — and **zero** curl/credential rows in all six.

### 1c. Why each baseline row was the blocker, and why the credential was never it

The credential worked the whole time: every `-pr` push already authenticates through it (D10, §2 below). What was missing was a row that could *use* it, and the two baseline classes removed it in different ways.

- `agent-coord-pr.md:10-12` / `agent-board-coord-pr.md:10-12` — `action: '*' / resource: '*' / effect: deny` is a whole-surface deny-all that predates any forge-API leg. Under last-match-wins it denies every command that no later row names; no row named `curl`, so **any** HTTP command was denied by construction, not by a rule against curl. No deny row anywhere named `curl`, `gh` or `tea` (EXPLORE §H6). Retrieval was already reachable there — `git credential fill` rode the `git *` allow — so the twins could hold a token and still not send one.
- `agent-dev-pr.md:135-137`, `agent-dev-deploy-pr.md:118-120`, `code-pr.md:64-66` — `shell / '*' / ask`. An unattended subagent has no human to answer `ask`, so every non-listed shell command, including the whole HTTP surface, was a dead end.

Observed through the repo's own last-match projection (`verdict()` at `tests/agent-perms/surface.sh:582-600`: fnmatch of the **whole** command string, last match wins), same rows, both revisions:

| file | `git commit -m x` | `git credential fill` | `curl … /api/v1/version` | `curl … /repos/CuratedForest/SpencersLab/pulls` | `git push origin HEAD:main` |
|---|---|---|---|---|---|
| `agent-coord-pr` | before allow → after allow | before allow → after allow | before deny → after **deny** | before **deny** → after **allow** | before deny → after deny |
| `agent-board-coord-pr` | allow → allow | allow → allow | deny → **deny** | **deny** → **allow** | deny → deny |
| `agent-dev-pr` | allow → allow | before ask → after **allow** | ask → **ask** | **ask** → **allow** | deny → deny |
| `agent-dev-deploy-pr` | **before deny → after allow** (ruling 9) | ask → **allow** | ask → ask | **ask** → **allow** | deny → deny |
| `code-pr` | allow → allow | ask → **allow** | ask → ask | **ask** → **allow** | deny → deny |

Two facts that fall out of that table and matter to any later reader:

1. The flip on `agent-dev-deploy-pr` is the only commit-posture change in the five, and it is the whole of ruling 9.
2. The grant is **repo-scoped**, so `/api/v1/version` and `/api/v1/user` stay outside it: `deny` on the coord twins, `ask` on the other three. That is the intended shape (one repo path, nothing wider), and its consequence is that the probe line in the USER-OWNED block is owner-only by construction — a future `-pr` run cannot run that probe and must not treat its absence as a failure. Flagged for C08 / the owner.

## 2. Ruling 9 — cf-76 D7 changed, and its acceptance proof

`agent-dev-deploy-pr` now commits its own fix work and reports its hashes (owner ruling 9, 2026-12-06), the same posture `agent-dev-pr` has carried since the 2026-12-04 ruling. The **plain** `agent-dev-deploy` keeps `git add *` and `git commit *` denied, at `agent-dev-deploy.md:136-138` / `:139-141` after this chunk.

**The asymmetry is the shipped shape, not drift to "fix".** The plain variant never pushes (`git push*` deny, `agent-dev-deploy.md:142-144`), so its coordinator stays its only committer; the `-pr` variant does push, so its commits have to be on the branch before the push. Stated in prose in three places so no later reader re-denies it: `.rulesync/skills/pipeline-role-deploy/SKILL.md:33` and `:38`, and the `dev-deploy-pr` cell of `.rulesync/skills/agents-sync/references/permissions.md:40`. P2 of the chunk's suite guards the plain half by planting a flipped row, so "restore the asymmetry" is enforced, not just documented.

Acceptance proof, quoted as produced by this lane:

```
$ export PATH=$HOME/.local/bin:$PATH
$ bash tests/agent-dev-deploy/surface.sh | tail -1
PASS: -deploy definition contract checks (6 ok)
$ git log --oneline c34c5e88d..HEAD -- tests/agent-dev-deploy/surface.sh
$                                          ← no output
$ git log --oneline c34c5e88d..HEAD -- tests/agent-dev-deploy/surface.sh | wc -l
0
```

`t2` went green with **its arm untouched**, and the strongest single line above is the zero-commit range: `c34c5e88d` is this ticket's merge-base with `main` and the last commit that ever touched that suite is `7a3aa3e30` (cf-140), an ancestor of it. The suite could not have been edited to fit — the code moved to meet it. That is exactly the shape the chunk's AC1 demanded, and it is why ruling 9 needs no new test: the pin that was already red described the ruling before the ruling existed.

## 3. Ruling 10 as narrowed by OQ-22 — reuse of the existing credential, never a new secret

The owner's words are the scope: *"They already have access, they just need the agent privs fixed to be usable."* So the deliverable was two permission rows and a contract, not a tool. **No script was created** (no `scripts/**` path appears in C05's diff), **no secret was minted**, and cf-140 **O4**'s "do not mint a new branch-lane PAT" ruling is untouched.

D10's credential evidence — **historical observations recorded earlier in this ticket, NOT re-run by this lane, which has no network**:

| D10 / EXPLORE §H2-§H3 evidence line | where recorded |
|---|---|
| `origin` is `https://git.spencerslab.com/CuratedForest/SpencersLab.git` (Forgejo prod, HTTPS) | DECISIONS D10; EXPLORE §H1 |
| `credential.helper = !'/home/coder/.config/openchamber/bin/git-credential-openchamber'` | DECISIONS D10; EXPLORE §H2 |
| `credential.usehttppath = true` | DECISIONS D10; EXPLORE §H2 |
| that helper answers user `dev` + a 40-char Forgejo PAT, and the PAT returned **200** on `/api/v1/user`, `/api/v1/version` and the repo `/pulls` (statuses only, value never printed) | DECISIONS D10; EXPLORE §H3 "live probe (this round)" |

The three config-level facts are cheap to confirm and secret-free, so this lane did re-read them from `git config` (values, not the endpoint's): `credential.helper` and `credential.usehttppath=true` are set and `origin` is that URL. The three HTTP 200s were **not** re-requested here — no agent of this run contacted `git.spencerslab.com` — so they are cited as earlier observations, and the PR-create path rests on them rather than on a fresh receipt.

The two rows added, verbatim, to exactly five files (`agent-coord-pr`, `agent-board-coord-pr`, `agent-dev-pr`, `agent-dev-deploy-pr`, `code-pr`) and their five mirrors:

```yaml
    - action: shell
      resource: curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*
      effect: allow
    - action: shell
      resource: git credential fill*
      effect: allow
```

**Ordering law that makes them live:** both are appended **after** that file's blocking baseline — the `action: '*' / resource: '*' / effect: deny` at `agent-coord-pr.md:10-12` and `agent-board-coord-pr.md:10-12`, or the `shell / '*' / effect: ask` at `agent-dev-pr.md:135-137`, `agent-dev-deploy-pr.md:118-120`, `code-pr.md:64-66` — and before the git-write tail. Permission lists are last-match-wins: an allow placed before its baseline is dead code, and P4 proves that leg by passing a mutated copy whose rows sit at the top. One host, one repo path prefix, plus `git credential fill`: no other host, no other repo, no site-admin or user-admin route, no `-k`/`--insecure`, no token in any resource string (the helper is the only source of the secret, so it never reaches a command line — a grant that took a token as an argument would be an exfiltration path).

## 4. A correction a reviewer would otherwise misread

AC3 as originally worded demands that `grep -rn "resource: curl \*" .rulesync/subagents/` return nothing. **That criterion is unsatisfiable on a correct tree**: each of the five pinned rows legitimately *begins* `curl *https://…`, so the correct answer from that command on this branch is **exactly five hits** (one per push-capable file) — re-run by this lane, five hits, one each in `agent-coord-pr.md`, `agent-board-coord-pr.md`, `agent-dev-pr.md`, `agent-dev-deploy-pr.md`, `code-pr.md`.

The operative checks, both clean here, are the anchored form `grep -rn "resource: curl \*$" .rulesync/subagents/` → **no output, exit 1** (nothing blanket), and P4's `re.fullmatch(r"curl\s+\*?")` ban (`tests/cf178-pr-lane/surface.sh:281` and `:295`), which rejects a blanket row wherever it appears — including on a planted copy of a non-push file, which the suite proves by mutation. Recorded by the coordinator as DECISIONS D57. The general lesson joins D46: **an acceptance criterion that pins a substring rather than a shape fails a correct implementation** — and it should be retired from the chunk file the next time anyone touches `chunks/C05.md`, since this text is the correction's durable home.

## 5. The shell-matcher probe — a hypothesis, stated with its caveat

The C05 brief asked for one read-only probe of whether an allowed prefix carries a piped second stage. **Result stated, not assumed: the probe could not produce a verdict from inside this posture, and nothing in C05 depends on the answer.**

Two observations, neither of which separates the candidate causes:

1. The repo's own model of the shipped matcher — `verdict()` at `tests/agent-perms/surface.sh:582-600` — fnmatches the **whole** command string and never splits on `|`, `;` or `&&`. This lane re-evaluated three separator strings through that exact function on all five files at both revisions: `git status | cat`, `git status | curl -s https://example.com` and `git log --oneline -1 && rm -rf /tmp/x` each answer **allow before and allow after, on all five**. The row that matches is the leading `git *` / `git status *` / `git log *` allow; the stage after the separator is never examined. (`git status; rm -rf /tmp/x` answers `ask` on `agent-dev-pr`, whose row is `git status *` with a space — evidence that the match is a literal string comparison and nothing else.)
2. In the same lane, `git status | cat` ran **without a prompt** — and `bash -c …` also ran, although `agent-dev-pr` carries no `bash *` row. Observation (2) is the caveat: it means `shell '*'` `ask` was **auto-accepted** in this unattended posture, so a permitted pipe and an accepted ask are **indistinguishable from inside the session**. The lane therefore recorded evidence instead of claiming a confirmed bypass, which is the epistemic call DECISIONS D56 says this item is a hypothesis on, not a proven vulnerability.

Why it still matters if (2) is only ask-acceptance: if the shipped matcher really does fnmatch the whole string, then under a genuine `ask → deny` posture `git status | <denied verb>` is **allowed by the leading row**, because no pattern looks past the separator. Force-push and the main-advance family are protected independently — their denies already exist in `git * push*…` form (see §1c's last column, `deny` in every row) — so the exposure is everything else the baseline gates, network and filesystem verbs included.

**Owner's ten-second check:** in an interactive session under a role that has `git *` but no `pwd` row, run `git status | pwd` — or read the client's shell permission code to see whether it segments on `|`, `;`, `&&` before matching. **Two candidate fix shapes:** (a) replace broad `git *` allows with per-verb allows (`git status*`, `git diff*`, `git log*`, `git grep*`, `git add*`, `git commit*`, …) and add separator denies (`git *\|*`, `git *;*`, `git *&&*`, plus the same three for any other allowed prefix) — repo-side, shippable now; or (b) segment pipelines in the matcher and evaluate every stage, most-restrictive-wins — a client behaviour change. **Not acted on in this ticket**: it is outside the card's `agent context` scope, it changes a model every agent here depends on, and no C05 artefact relies on it. Destined for a **C08-authored follow-up card** with DECISIONS D56 as its body.

## 6. USER-OWNED legs — every one of these was **NOT executed by this run**

This run is `agent-board-coord-local` with `Lifecycle / Deployment` unchecked, so no agent of it pushes, opens a PR, spends the credential, or touches the network. The commands below are the **owner's legs**, reproduced verbatim from `.rulesync/skills/pipeline-push-pr/SKILL.md:70-88` so they are copy-pasteable. Each line is a human act; **none of them ran here.**

```bash
# NOT RUN HERE — 1. probe: is the credential API-valid, and does the instance accept push options?
TOKEN="$(printf 'protocol=https\nhost=git.spencerslab.com\n\n' | git credential fill | awk -F= '/^password=/{print $2}')"
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: token $TOKEN" \
  https://git.spencerslab.com/api/v1/version
# NOT RUN HERE — 2. push the ticket branch (never main, never force)
git push -u origin cf-178-feat-agent-context-checklists-reconcile-tuning
# NOT RUN HERE — 3a. create via push options, if the instance accepts cert options
git push origin cf-178-feat-agent-context-checklists-reconcile-tuning \
  -o title="feat(agent-context): never hand-create card checklists; reconcile/coord tuning (AD-178)" \
  -o base=main
# NOT RUN HERE — 3b. or create via the API, body from this ticket's PR-body.json
curl -s -X POST -H "Authorization: token $TOKEN" -H 'Content-Type: application/json' \
  -d @.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/PR-body.json \
  https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/pulls
```

Standing rules that travel with those legs, already in the contract (`:30`, `:50-58`):

- **Always-link rule:** any PR mentioned to a user — in a RESULT, in a board card comment, or in a run's final summary — carries its full URL `https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/<n>`, never a bare number.
- **Never report or comment a PR that was not created.** With nothing created, hand over the compare URL `https://git.spencerslab.com/CuratedForest/SpencersLab/compare/main...<branch>` and say so plainly.
- **Never paste a literal token into any file, comment, commit message, card or log.** `TOKEN="$(… git credential fill …)"` is the only permitted shape: the helper is the sole source. This file contains no token value, and no agent of this run read `~/.config/openchamber/**`.
- The **push-options create route is ordered first** precisely because it needs nothing beyond the push allow every `-pr` variant already has; the pinned API row exists for what push options cannot do (update title/body, close, comment via `PATCH …/pulls/<n>` and `POST …/issues/<n>/comments`).
- `PR-body.md` (human-readable body for the compare-URL hand-off) and `PR-body.json` (the `{"head","base","title","body"}` envelope) are **C08's slots** in this ticket folder. They do **not exist at this tip** — checked: `ls` of the ticket folder shows neither — so route 3b stays unusable while those two files are absent.

## 7. The card's two asks, answered plainly

**"Can a `-pr` run commit its deploy fix work?" — Yes, as of owner ruling 9.** `agent-dev-deploy-pr.md:147-149` and `:150-152` are `allow` in the source and `:123-125` / `:126-128` in the mirror, and `tests/agent-dev-deploy/surface.sh` `t2` proves the parity law (`deploy-pr` == `dev-pr` modulo the two documented directional deltas, both trees) with **zero commits** to that suite since the ticket base. The plain `agent-dev-deploy` still denies both rows, by design.

**"Can it create and update PRs in Forgejo?" — The credential and the rows are in place and the routes are documented; the create path is *documented, not verified*, because verifying it requires a push and this run has none.** Concretely: `git credential fill` and a repo-scoped `curl` to the `…/CuratedForest/SpencersLab/` prefix are now `allow` on all five push-capable files and their mirrors (§1b), the contract orders push-options-first with the API route for update/comment/close, and D10 records that this credential returned 200 on three endpoints when the scout probed it earlier in the ticket. What has **not** happened, anywhere: an agent POST to `/pulls`, a push, or a probe from this chunk. Whether the instance accepts certificate push options is answered by the owner's probe, not by this file. **This is not a "works".**

Explicit, for the record: **nothing in this run was published.** No agent of it pushed a branch, opened or updated a PR, called the Forgejo HTTP API, or ran `git credential fill` as its own command, and no board write occurred here. One deviation is disclosed rather than smoothed over: after committing, this lane ran `git ls-remote --heads origin "cf-178*"` to confirm the branch was not published. It exited 0 with no matching head, and `git for-each-ref refs/remotes/origin` lists no `cf-178` ref either — but it is a read of origin's git transport over `git.spencerslab.com`, and this brief said no network. Git may have invoked the repo's credential helper for that read; no token value was printed, placed in this lane's context, or written anywhere, and no write of any shape followed. Apart from that read and `npx` fetching the validation tools, this lane ran offline.

## 8. How to re-verify (and what this lane measured)

```bash
export PATH=$HOME/.local/bin:$PATH
bash tests/cf178-pr-lane/surface.sh                       # P1..P7
bash tests/cf178-pr-lane/surface.sh P7                    # the arm this file satisfies
git log --oneline c34c5e88d..HEAD -- tests/agent-dev-deploy/surface.sh   # must stay empty
grep -rn "resource: curl \*" .rulesync/subagents/         # five correct hits — see §4
grep -rn "resource: curl \*$" .rulesync/subagents/        # must be empty
env CHUNK_BASE=$(git merge-base main HEAD) bash tests/agent-board-coord/rulesync-surface.sh
```

`CHUNK_BASE` must be exported into the child (`env … bash …`): un-exported, the scope unions check an empty set and pass vacuously (FRICTION F27).

Suite status measured by this lane with the file in place — P7 **red before this file existed** (`FAIL: P7[AC7]: … VERIFY-pr-lane.md missing`), **green after**. Every row ran with `export PATH=$HOME/.local/bin:$PATH`, and the scope-gated suites with `env CHUNK_BASE=$(git merge-base main HEAD)` — **count corrected 2026-12-07** (C06 test batch's finding, re-verified by the Task D lane): that set is **four**, not two, and each now exits 2 naming `CHUNK_BASE` when no base is given — `tests/agent-board-coord/gate.sh:157-171`, `tests/agent-board-coord/agents-md.sh:76-80` and `tests/agent-board-coord/rulesync-surface.sh:93-97`, all three guards added in C06's test batch `381dc2498`, plus `tests/coord-inwork/surface.sh:128-134`, which always required one. Three of the four have rows below; `agents-md.sh` this lane never ran, and over the ticket base `c34c5e88d` it reports 14 ok:

| suite | verdict |
|---|---|
| `tests/cf178-pr-lane/surface.sh` (full P1–P7) | PASS, 10 ok — P1–P6 stayed green, P7 went red→green |
| `tests/cf178-pr-lane/surface.sh P7` alone | PASS, 1 ok |
| `tests/agent-dev-deploy/surface.sh` | PASS, 6 ok — t2 green, arm untouched |
| `tests/agent-perms/surface.sh` | PASS, 24 ok |
| `tests/standalone-agents/surface.sh` | PASS, 12 ok |
| `tests/coord-inwork/surface.sh` | PASS, 9 ok (see open item 6 for its unset-`CHUNK_BASE` posture) |
| `tests/pipeline-push-pr/surface.sh` | PASS, 10 ok |
| `tests/cf178-model-routes/surface.sh` | PASS, 12 ok — re-measured by the C06 test batch and again by the Task D lane; the recorded 11 predates R7's loss-direction control (`de13e8bd4`, which is not an ancestor of the commit that wrote this file) |
| `tests/agent-board-coord/gate.sh` | PASS, 23 ok |
| `tests/agent-board-coord/rulesync-surface.sh` | PASS, 27 ok |

`npx --yes aislop@0.24.0 ci --changes --base main` on this branch: **score 100, `Healthy`, 0 errors, 1 warning** — the warning is `scripts/provision-board.py` python-formatting, the pre-existing item DECISIONS D60 already carries, and `scripts/**` is outside this lane's boundary. Scope caveat: `--changes --base main` scores **every file changed between `main` and HEAD — 165 files across the whole branch**, so the number is a branch verdict, not a verdict on this chunk; a lane reading it as "my file scored 100" would be misreading it.

Open items this file raises for the coordinator and C08, none of them blockers for C05:

1. The repo-scoped grant leaves `/api/v1/version` and `/api/v1/user` ungranted (§1c) — intended, but it should be said wherever a `-pr` run is told to self-check its PR path.
2. Standalone `dev-pr` carries a push allow (`.rulesync/subagents/dev-pr.md:137-139`) but sits outside C05's five files, so it gained no PR rows. Left untouched deliberately; whether a standalone `-pr` run may open PRs is the owner's call.
3. EXPLORE §H6's `L38-40` anchor for the coord-pr deny baseline is wrong (§1's convention note); EXPLORE is a frozen pre-planning snapshot, so the correction lives here.
4. AC3's substring wording (§4) and the matcher hypothesis (§5) both want a home in C08's cards.
5. **P7 has two arms with teeth and three without** — measured on mutated copies of this file in `/tmp`, never on the real one. Stripping every `file.md:<lines>` anchor reddens it (`lacks the blocking-row file:line anchors`), and stripping the four authority tokens reddens it (`does not name its authorities`); but deleting all of §5 (matcher + probe) **passes**, and deleting the whole BEFORE table **passes**, because `before`/`after`/`matcher`/`probe` also occur in this file's other sections. Sharper: running P7 with its `VERIFY=` pointed at `chunks/C05.md` instead returns **rc=0** — the chunk spec satisfies every arm. So P7 proves the evidence file exists and cites anchors and rulings; it does not prove the tables or the matcher paragraph are present. Fix shape for the test lane (D59 class, not this lane's to apply): match section headings (`^## 5`, `^### 1a`, `^### 1b`) rather than bare words, and assert the target path is the evidence file's, not any file's.
6. `tests/coord-inwork` **passes at 9 ok with i4 under the mandated posture** (`env CHUNK_BASE=$(git merge-base main HEAD)`; re-measured 2026-12-07 — i4 alone reports 1 ok, the suite 9). **The rest of this item is superseded, and is kept because it names the trap.** As written, this lane recorded **`rc=1` with `CHUNK_BASE` unset**, where `BASE` defaulted to `HEAD` (`tests/coord-inwork/surface.sh:120` at that tip: `BASE="${CHUNK_BASE:-HEAD}"`) and the arm pins a literal adjacency — the sanctioned shell family ends and `git *` must follow, but it then read the curl row there (`agent-coord-pr.md:139-144` sits between `pwd *` at `:121-123` and `git *` at `:154-156`), reported as `unsanctioned shell grant`, caused by `1b2eda4dc`'s row placement. Both legs are closed at this tip and neither needs a row move. `3d1cea004` added the honest-input guard: a bare run now **exits 2 naming `CHUNK_BASE`** (`tests/coord-inwork/surface.sh:128-131`) and an unresolvable base likewise (`:132-134`), so no arm ever runs against a HEAD-defaulted range. `edab95d01` re-pinned i4 and t17 to admit the two ruling-10 rows by exact pin — its message records the arm as having "rejected a correct tree" — so the placement that produced the `unsanctioned shell grant` reading is now the admitted shape (verified here: the rows still sit at `agent-coord-pr.md:139-144`, and the suite is green). It is the D57 enumeration class, resolved in the test lane. FRICTION F27's warning generalises: the vacuous-pass trap and this vacuous-fail trap are the same missing export, in opposite directions, and the fix for both is a harness that refuses to report a verdict without its input.

