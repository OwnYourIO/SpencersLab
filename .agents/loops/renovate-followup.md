---
name: renovate-followup
schedule: 0 8 * * *
enabled: false
model: <PLACEHOLDER: owner-ruled runner literal>
agent: agent-review
---

<!--
The renovate follow-up pass (AD-296 C12). Scheduled-slot reads, recorded so
the next reader does not re-derive them: the renovate job itself is
.forgejo/workflows/renovate.yaml — its cron is '17 6 * * *' (06:17 UTC
daily) and its job guard is ROLE membership, `if: contains(vars.ROLE,
'dev')` (repo-scoped Actions variable, comma list, fail-safe narrow on
unset — the file's own header). This pass fires at 08:00 UTC daily
('0 8 * * *'): a ~1h43m gap after the 06:17 fire, room for the renovate
run to finish (the lab runner's 45m job ceiling bounds it) and for its
PRs to appear. The hourly shape of card-reconcile.md is NOT copied here:
this is a nightly pass, and the two schedules must not be confused in
the roster prose.

The model row is the Q11 PLACEHOLDER and stays byte-exactly
<PLACEHOLDER: owner-ruled runner literal> — the owner names the model
for every scheduled surface (cf-178 rulings 5+6 and the D35 record are
the pattern); no run, review or later chunk fills it from the runner row
in card-reconcile.md or from memory (AD-296 Q11, owner 2026-12-17: the
placeholder IS the shipped value — a resolved model id in this line is
the FAIL G6/S6 exist to catch).

Owner legs, stated here and claimed nowhere as live: the owner creates
this OpenChamber task from this frontmatter; the task lands DISABLED
until the owner approves the sha256 loopFingerprint ONCE; single-
scheduler is owner-enforced — never two enabled scheduled surfaces at
once (the cf-178 Ruling 2 law). Body edits rotate this task's approved
loopFingerprint; a fingerprint-mismatched task sits loopApproval:
"outdated" with enabled forced false until the owner re-approves it.
Scheduler decisions stay human-owned.
-->

Load `agents-role-review` and `agents-role-dependency` and run exactly one nightly walk as the review-dependency duty on `agent-review` (AD-504 C03 re-homes this walk from the deleted `agent-dep-mgr`): list the open renovate PRs through `readonly-forgejo`, read each diff, assess the deployment risk per the skill's walk, and POST the findings on each PR per its comment duty (the changelog ladder included — findings posted on the PR are the deliverable). Approve + WIP title-flip only when every gate in `agents-role-dependency` reads good; never merge, never push or commit, no coord present on this scheduled run. Research/exploration asks ride the RESULT and the card comment, never a spawn. End with the RESULT block per `agents`.