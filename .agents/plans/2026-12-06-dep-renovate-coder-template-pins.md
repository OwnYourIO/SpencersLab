# 2026-12-06-dep-renovate-coder-template-pins

Owner pain: "my variables on kubernetes in coder keep getting reverted. I had
been setting them by hand... research and get them added to Renovate."
Branch `renovate-coder-template-pins` (off origin/main b84df727e), worktree
`/home/coder/.local/share/opencode/worktree/e32e19/renovate-coder-template-pins`.

## The revert mechanism (verified, not the Renovate hypothesis)

Renovate never touched these files (no manager matched `.tf`/`.tfvars`; zero
renovate[bot] commits on all four template files). The reverts are the
push pipeline re-applying the stale tfvars:

- `coder templates push` auto-loads `terraform.tfvars`; those values override
  the `main.tf` defaults AND the server-persisted values on every push.
- The cf-56 lane (`.forgejo/workflows/coder-template-push.yaml` +
  `scripts/coder-template-push.sh`, no `--var` ever) re-pushes every changed
  template on each main fan fire. So any value the owner set by hand (typed
  into the CLI prompt / interactive push) survives only until the next
  workflow push, which re-applies the tfvars and reverts it.
- The tfvars pins sat at `2.0.22 / 2.1.0 / 7.7.7` since c9f49bc1c (2026-10-05)
  and had never been touched in git; meanwhile the owner bumped the live
  template ~15 times by hand (gpu Coder DB `template_version_variables`,
  template `kubernetes`, pushed_by `thehackmeister`).

Ping-pong evidence (Coder gpu DB, read-only; version = Coder template version):

| date | version | kind | opencode | openchamber |
|---|---|---|---|---|
| 2026-12-03 | confusing_reilly41 | owner push | 2.4.4 | 2.8.2 |
| 2026-12-04 | 3d57ba4 | forgejo workflow_call | **2.0.22** | **2.1.0** |
| 2026-12-04 | sparkly_gilbert56 | owner push | 2.4.4 | 2.8.2 |
| 2026-12-05 | 36557ac | forgejo workflow_call | **2.0.22** | **2.1.0** |
| 2026-12-06 | frantic_sullivan50 | owner push | 2.2.5 | 2.9.0 |
| 2026-12-06 | ab5b4a1 | forgejo workflow_call (ACTIVE) | **2.0.22** | **2.1.0** |

`kilo_cli_version` = 7.7.7 on every version ever (owner never touched it).
`kubernetes-hardened` has NO version variables (toolchain is baked into
`containers/coder-workspace`, whose Dockerfile ARG pins are already
Renovate-managed — `@opencode/cli 2.4.5`, `@openchamber/web 2.9.0`); its
tfvars carries only `namespace`.

## Changes (the fix: Renovate single-manages the pins)

1. `renovate.json` — new regex customManager (14th leg):
   `charts/coder/coder-templates/*/` `.tf` + `terraform.tfvars`, extracting a
   `# renovate: datasource=npm depName=X` comment line directly above a quoted
   string assignment. No new packageRules, no automerge (owner's gate).
2. `charts/coder/coder-templates/kubernetes/main.tf` — annotations on the three
   variable defaults + defaults restored: `opencode_version 2.4.5` (owner
   ruling 2026-12-06 on PR #165: "use 2.4.x" — supersedes the 2.2.5 hand value
   of frantic_sullivan50), `openchamber_version 2.9.0` (owner's latest manual
   value), `kilo_cli_version 7.7.7`.
3. `charts/coder/coder-templates/kubernetes/terraform.tfvars` — same three
   annotations + same values + header guidance updated (merge the Renovate PR;
   hand-setting reverts).
4. `tests/coder/coder-template-push-script.sh` — p6 made bump-proof: the
   one-shot AC4 literals (2.0.22/2.1.0/7.7.7) would redden every future bump
   PR (the stale-literal class); it now asserts the durable contract instead:
   three pins, annotations adjacent in BOTH files, tfvars==main.tf pair law,
   namespace unchanged.
5. `tests/renovate/forgejo-move-config.sh` — m5 customManagers count re-pinned
   13→14 in the same commit as the leg (the repo's established re-pin
   precedent).

## Validation commands

- `terraform fmt -check` both templates (applied fmt first: annotations break
  the alignment groups) — clean; `terraform init -backend=false` +
  `terraform validate` (tfbin terraform) — both "Success!"; `.terraform*`
  artifacts removed (no lockfile ships, per the push script's flag comment).
- `npx renovate@44.181.5 --platform=local --dry-run=extract` — regex manager
  extracts exactly the 3 npm pins from BOTH kubernetes tf files with the
  right depName/currentValue/datasource (before-state: 0).
- full `--dry-run=full` — proposed updates for the 3 pins (see PR body).
- MCP `global-renovate validate_config` (inline leg + CLI
  `renovate-config-validator renovate.json`): valid; `lint_config`: clean.
- `tests/renovate/*` vs baseline: identical (5 PASS; the same 3 pre-existing
  stale-literal FAILs: dockerfile-pins c2, kubernetes-mcp k2,
  services-values-pins v5).
- `tests/coder/*` (3), `tests/coder-workspace/*` (same 50/3 + 2 suites PASS),
  `tests/cf140-handoff` PASS — no regression vs baseline.
- `helm lint charts/coder && helm template charts/coder` — pass (unchanged
  chart, belt check).
- `aislop ci --changes` via npx — no error findings.

## Owner-confirm items (carried in the PR body)

- `@opencode/cli` baseline: RESOLVED by owner ruling 2026-12-06 on PR #165 —
  "use 2.4.x" → baseline 2.4.5 (npm latest). The frantic_sullivan50 2.2.5
  hand value is not taken as the standing intent.
- `@kilocode/cli` 7.7.7→7.8.40 will arrive as a bump PR (never hand-touched).
- `coder-workspace:main` (hardened) stays a deliberate rolling tag; the
  main.tf comment about pinning an immutable tag now has calendar tags to pin
  (cf-159 publishes `yy.mm.N`) — owner decision, not taken here.

## Not touched (checked)

- `.agents/notes/2026-11-25-coder-template-push.md` §value-var posture: its
  claim ("values ride the auto-loaded tfvars + main.tf defaults") stays true;
  it never claimed Renovate reads these (the "no renovate lane reads these"
  claim belongs to the forgejo-runner LABEL pins, §6 — still true).
- hardened template files (nothing to manage: no variables, rolling tags only).
