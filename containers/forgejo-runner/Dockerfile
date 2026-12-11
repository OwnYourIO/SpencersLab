# ghcr.io/ownyourio/forgejo-runner — the act job image behind the runner's
# four act-24.04-family labels (charts/forgejo-runner). D33 bake: the
# release pipeline's first fire died on a read ECONNRESET downloading helm
# from get.helm.sh inside a job's "Set up helm" step, so the toolchain
# bakes at image build time, on the build-containers egress lane that
# production already proves, and workflow jobs install nothing at run time.
#
# This is a DERIVATIVE of the production act base, not a rebuild: the
# inventory every workflow step assumes today (git/git-lfs, jq, python3,
# node 20+24 with tool caches, yq, docker CLI + buildx + compose, apt) is
# inherited untouched — the no-regression law (D36). helm, cr and the coder
# CLI are the only additions, landed at the default-PATH names plain
# workflow invocations resolve.
#
# The base tag is rolling upstream and runners never re-pull a cached tag,
# so the digest below is the authority and the tag is the human label;
# refreshing the digest is a deliberate, upstream-verified edit.
#
# Deviation from the container-creation non-root law, on purpose (D36): no
# USER line — a job image keeps the base's root job shell because today's
# jobs write system paths and install packages through the package
# manager, and a non-root job shell would regress them. That law serves
# service containers; this image never serves traffic.
#
# Run -4 (2026-11-23, cf-6-feat-builder-bootstrap-4) changed the acquisition
# SOURCE, not the network path. Three lane dispatches died identically on
# curl TLS exit 35 fetching helm from get.helm.sh while ghcr pulls, the
# Forgejo API and the GitHub API answered from the same daemon — a targeted
# upstream filter of that one host against this egress, not a fault this
# side of the NAT. So both fetch RUNs are gone, and with them the run -3
# retry budget that hardened them; helm and cr now arrive by COPY --from of
# two digest-pinned tool images. A comment may name get.helm.sh as history;
# no RUN line may reference it.
#
# Trust posture (owner ruling 2026-12-11): no tool here is hash-pinned. Each
# arrives over TLS from a digest-pinned stage — alpine/helm rehosts the
# official release binary, helm/chart-releaser is the helm-org image,
# coder/coder is the Coder build itself (coderd and the CLI are one binary). A
# digest ARG is a second pin for the release the version ARG already names, and
# Renovate moves only the version: a stale hash strands the build, which is how
# the coder anchor failed on 2026-12-11.
#
# Bump recipe (2026-11-23, extended cf-56 2026-11-25): move a version ARG and
# its stage tag together, refresh that stage's digest, and re-pin the literals
# tests/containers/forgejo-runner.sh checks, all in one commit. The ARG and the
# stage tag are two Renovate deps that can land in two PRs, so the version
# asserts are what make a half-moved pair die this build instead of the next
# release fire.

# cf-56 (OQ3 owner ruling, 2026-11-25): the Coder CLI bakes into THIS image
# — a digest-pinned stage over the official coder/coder image (the ghcr
# pull lane the helm and cr stages ride) — replacing the prior separate-
# coder-cli-image plan and any run-time fetch (the D33 egress class).
# Accepted consequences: the runner's chart label pin (charts/forgejo-
# runner, four act-label lines) is hand-bumped to the new calendar tag —
# no Renovate lane reads it (AGENTS.md law) — and the image rebuild must
# land before the first coder-template push fires, or the first fire runs
# the pre-bake image and dies at the plain `coder version` diag.
#
# The tool stages come first so the job image below stays the last stage
# (cf-6-feat-builder-bootstrap-4, 2026-11-23). Each digest is what the tag on
# its own line serves: the helm and coder tags are multi-arch indexes, so their
# anchor is the index digest; cr's -amd64 tag is a single-manifest per-arch tag,
# so its anchor is that manifest digest. Substituting the other class for any of
# the three moves the pin off what a pull of the tag gets.
FROM docker.io/alpine/helm:3.22.2@sha256:2dba0a1e8a094be67eeb5e816998dcf21d7ca3b717382f85a14263824bcc2cca AS helmtool
FROM ghcr.io/helm/chart-releaser:v1.10.1-amd64@sha256:f04f886affa5ba55b004788591b56f35bfd79abca9f85f0cb2f61c2f90bbe84c AS crtool
FROM ghcr.io/coder/coder:v2.40.1@sha256:6b9775ff95e561d6ed4777fc14be397682d0c5e91673e40e3e7c84eb31f06cf5 AS codertool

FROM ghcr.io/catthehacker/ubuntu:act-24.04@sha256:7bf3a8afc2bbfe7fdaf4b9d2716cb2f3634fd21e4f38e26aa17a12cfda80d721

# helm stays on the v3 line: ArgoCD renders this repo's charts with v3, so
# the client must validate against the same engine that deploys (the
# coder-workspace bake-pin and the GitHub-hosted preinstall equivalent,
# D38).
# renovate: datasource=github-releases depName=helm/helm
ARG HELM_VERSION=v3.22.2

# cr at the version the release lane was proven against — build-charts.yaml
# calls the plain name (D43) and D37 moved the pin out of that workflow's env
# into this build.
# renovate: datasource=github-releases depName=helm/chart-releaser
ARG CR_VERSION=1.10.1

# coder at the newest stable release at or above the deployed coderd floor
# (charts/coder/Chart.yaml appVersion, read live by the container suite) — the
# CI CLI must not predate the server it pushes to, and a stable release keeps
# the pin auditable as a concrete version.
# renovate: datasource=github-releases depName=coder/coder
ARG CODER_VERSION=2.40.1

COPY --from=helmtool /usr/bin/helm /usr/local/bin/helm
COPY --from=crtool /usr/local/bin/cr /usr/local/bin/cr
COPY --from=codertool /opt/coder /usr/local/bin/coder

# One RUN gates the three tools (cf-6-feat-builder-bootstrap-4, 2026-11-23,
# extended cf-56 2026-11-25): each binary must report the version its ARG
# names, so a wrong tool dies here instead of at the next release fire. cr
# answers with the `version` SUBCOMMAND — chart-releaser 1.10.1 rejects
# `--version` outright (measured here: unknown flag, non-zero exit), so the
# flag form would have died on the first build whose transport worked. coder
# answers the same subcommand shape — `coder version` prints
# `Coder v<version>+<build-id> ...` with rc 0 — so its assert greps the
# v-prefixed version token, exactly like the cr arm.
RUN helm version --short | grep -q "^${HELM_VERSION}" \
 && cr version | grep -q "v${CR_VERSION}" \
 && coder version | grep -q "v${CODER_VERSION}"
