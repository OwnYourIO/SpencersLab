# 2026-12-06 — fix: register the boot OpenCode server as the CLI background service

## Problem

The workspace kept appearing to "crash" and session counts exploded. Diagnosis
(session "Session Count Spike", 2026-12-06):

- The workspace pod never crashed (`restartCount: 0`, no OOMKilled/Evicted;
  memory 2.6 GiB of the 16 GiB limit; every pod replacement in Coder's build
  history is a stop+start pair from the dashboard — restarts to "clear sessions").
- The real damage: `opencode serve --service` — a SECOND OpenCode runtime over the
  same SQLite database — is spawned on demand by the OpenCode CLI's `ensure()`
  whenever an `opencode api` call finds the registration file
  (`$XDG_STATE_HOME/opencode/service.json`) missing or stale. The pipeline agent
  family runs `opencode api get/post/patch /api/session*` (coord/reconcile/fuser
  contracts, `card-reconcile.md`, `board-preload-probe.sh`), so after every boot
  the first such call spawns the service server, which re-attaches every session
  that was busy at shutdown plus every subagent job row still marked `running` —
  all at once, against the single llama-swap endpoint. The endpoint saturates
  (requests stalled 9m30s, 0 bytes), clients retry, interrupted children deliver
  `background-result` wakeups to parents, parents respawn — a self-amplifying
  storm invisible to the OpenChamber UI (which is bound to the :4096 server).
  Restarting the pod to clear it replays the storm bigger.

## Root cause

Two runtimes, one database, no single source of control. The CLI ignores
`OPENCODE_HOST` (verified: not referenced for `api` resolution; a call with it
set still spawned). What the CLI actually consults is the service registration
file, validated against the server's own `/api/info` (`version` + `pid` must
match). The boot server (:4096) exposes exactly that surface, so it can BE the
registered service — making every `opencode api` call reuse it and never spawn.

## Fix

Both coder templates' startup scripts, right after the :4096 health check passes,
read `/api/info` from the boot server and write the registration file with its
authoritative pid/version + `OPENCODE_SERVER_PASSWORD`, mode 0600. Rewritten on
every boot because the home dir is a PVC and the pid/port are only valid for the
current pod. Failure to register logs a WARN and never aborts startup.

- `charts/coder/coder-templates/kubernetes/main.tf` — inline startup script
  (Terraform-escaped `$${...}` heredoc, `set -e` safe with an explicit `|| WARN`
  guard on the write).
- `containers/coder-workspace/workspace-startup.sh` — baked script used by
  `kubernetes-hardened` (POSIX sh, `set -eu` safe).

## Validation (all run 2026-12-06)

- `sh -n containers/coder-workspace/workspace-startup.sh` — OK.
- `bash -n` on the extracted + tf-unescaped heredoc — OK.
- Functional: ran the exact block against the live :4096 server → registration
  written (`pid 839`, `version 2.4.5`, mode 600); `opencode api get` then
  returned data with **no `serve --service` process spawned** (reuse confirmed).
- `helm lint charts/coder` — 0 failures; `helm template charts/coder` — OK.

## Rollout (user-owned steps)

1. PR the branch; merge to main (user decision, as always).
2. The forge `coder-template-push.yaml` lane publishes the template version for
   `kubernetes`; the `coder-workspace` image rebuild publishes the baked script
   for `kubernetes-hardened` (tag-based, per-object ledger).
3. Workspace restart picks it up (`automatic_updates=never`). Until then, the
   manual registration written during this session stays valid for this pod.
4. Recovery habit meanwhile: `bash /tmp/opencode/storm-kill.sh` (recreate from
   this plan's branch if /tmp was wiped) interrupts everything BEFORE any
   restart, so a boot has nothing to re-attach.

## Known constraints

- If the CLI's version ever diverges between the registered server and the
  calling client, `ensure()` will replace (SIGTERM) the registered pid — which
  is now the boot server. Closed by the `OPENCODE_DISABLE_AUTOUPDATE` pin in
  both templates' `coder_agent` env; see the follow-up section.
- The stale `job` rows (`running`) from the incident remain in the DB; with the
  single runtime they get finalized when their parents next process the
  deliveries. They no longer create a second runtime.

## Follow-up hardening — `OPENCODE_DISABLE_AUTOUPDATE`

Full-context audit of `opencode api` usage (owner ruling: KEEP the CLI path, no
curl migration): 33 `resource: opencode api …` grant rows across the 8 agent
definitions (coord family + reconciler + fuser), 5 pipeline contract texts
(`boards`, `pipeline-kickoff`, `pipeline-models`, `pipeline-role-coord`,
`pipeline-role-fuser`), and 3 wrapper scripts (`agent-board-coord-gate.sh`,
`board-preload-probe.sh`, `kickoff-warm-location.sh`). All of it is safe because
discovery lands on the registered boot server — the grants stay as-is. The
registration fix itself is live (merged `449a2857a`): build 382's startup log
carries `OpenCode CLI service registered: :4096 pid 838`, and the restart that
followed re-attached the pipeline tail on one server.

Residual hazard the audit found: `ensure()` reads a CLI-vs-server VERSION
mismatch as "replace" — it SIGTERMs the registered pid, i.e. the boot server,
taking OpenChamber's backend down with it. Drift was observed live during the
incident (CLI `2.4.4` in the logs vs server `2.4.5`), and the CLI ships an
auto-updater that can drift past the pins at any moment. Fix:
`OPENCODE_DISABLE_AUTOUPDATE = "1"` in the `coder_agent` env map of BOTH
templates (variable name verified against the binary's env strings), making the
npm pins the single version contract.

PR #169 (`bug-coder-cli-autoupdate-pin`) went unmergeable against the #164 and
#165 template churn before it landed; this is the same content re-cut as
`fix-coder-cli-autoupdate-pin` off current main.

Validation (2026-12-11, re-cut branch): `terraform fmt -check`, `init
-backend=false` and `validate` clean on both templates; `helm lint
charts/coder` 0 failures and `helm template charts/coder` renders;
`tests/templates/coder-hardened.sh` 41/41, `tests/templates/coder-move.sh` 9/9,
`tests/coder/coder-template-{detect,push-script,push}.sh` 16/7/16 ok,
`tests/coder-workspace/startup-script.sh` 38/38 and `startup-sso-behavior.sh`
22/22. `tests/coder-workspace/image-structure.sh` stays 47 pass / 7 fail — the
stale expected pins left by the merged #165 annotation migration, byte-identical
to the `origin/main` baseline (test debt on that lane, not this change).
