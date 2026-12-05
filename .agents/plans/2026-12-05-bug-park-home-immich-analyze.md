# PLAN: Park home-immich-analyze at zero replicas

## Goal

Stop the `immich-analyze` workload on the home cluster by scaling its
Deployment to zero. The container never passes its `/health` readiness probe,
so the replica serves nothing while it holds a restart loop. Owner asked for a
park, not a removal: the Application, chart entry, ExternalSecret and ingress
wiring all stay.

## Out of scope

- Fixing why the container never turns ready (image `ghcr.io/timasoft/immich-analyze:main`,
  rolling tag; the readiness path is `/health:3000`).
- Any change to `immich` itself (server, machine-learning, valkey) or to
  `charts/immich-analyze`.
- Removing the `immich-analyze:` entry from the `charts:` map. That would
  delete the Application; the ask was a scale-down.

## Changes

`services/home/prod/values.yaml` — new root `immich-analyze:` block carrying
`app-template.controllers.immich-analyze.replicas: 0`. The shared
`charts/base/templates/appset-charts.yaml` generator passes
`index .Values <appName>` into the child Application as its values, so this
block is the only place the replica count can be set per cluster.

No chart edit: the default stays 1 for any other cluster that ever takes the
chart. No `custom-values/` edit: no secret is involved.

## Commands

- `helm lint charts/immich-analyze` — 0 failed, icon INFO only. Run against a
  copy with `helm dependency update` applied: a worktree has no vendored
  `app-template` tarball, so a bare lint there adds a missing-dependency
  WARNING and renders nothing.
- `helm template home-immich-analyze <chart> -f <block>` — the rendered
  `Deployment` diff against the un-overlaid render is one line:
  `replicas: 1` → `replicas: 0`. No `OVERRIDE_*` sentinel in the output; the
  ServiceAccount and ExternalSecret still render.
- `bash tests/services/home-dead-image-refs.sh` — 19/19 pass (the only suite
  that asserts against this values file).
- Live state check before the change: Deployment `home-immich-analyze` in
  namespace `default`, `spec.replicas: 1`, `ready: 0`, pod
  `home-immich-analyze-56d64c866d-zlnnz` Running but `0/1` ready.

## Landing

`home-immich-analyze` has no `automated` syncPolicy (home runs sync-gated; the
sibling `home-pictaria` and `home-rallly` Applications carry none either), so
the merge alone does not drop the pod. A sync of the Application is what
applies it — owner-owned.

Re-enable by raising `replicas` back to 1.
