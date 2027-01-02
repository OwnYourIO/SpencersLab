#!/usr/bin/env bash
# Helm repository registration for .forgejo/workflows/build-charts.yaml:
# the "Add repositories" step the build cell runs per chart and the merged
# publisher runs once per fan (owner ruling 2026-12-06: one registration
# serves the packaging and both destination legs) — the loop the C04
# extraction retired from three duplicated sites (the cf-77/D45 fix had to
# be applied at three sites; the extraction kills the drift class). Run at
# the checked-out repo root.
# Pure shell + coreutils: the runner image ships the toolchain (the D33
# bake), so this script adds nothing but the helm repo calls themselves.
#
# For every charts/<name>/ dir, scan `helm dependency list` for each row's
# first URL-shaped field and register it with `helm repo add` — except
# oci:// and file:// rows, which the shell guard keeps out. A registry
# reference is pulled by its reference, not registered as a repo. A file://
# sibling has no handler to register against — `helm repo add` rejects the
# scheme outright ("could not find protocol handler for: file"; the first
# post-merge main fan reddened on charts/homepage, run 4394, AD-538
# 2027-01-01): local deps resolve from the checkout at dependency
# update/package time and `helm package` bundles the sibling into the
# parent, so registration is neither needed nor possible. The awk scan
# still matches file:// rows — every URL-shaped row stays visible and the
# guard is the single carve point. The scan is field-wise on purpose
# (cf-77 r2 finding — repro: declared subchart with an empty repository:):
# an empty REPOSITORY column shifts the STATUS word into the slot a naive
# field-3 read would take, and the awk `next` terminator registers every
# row — an `exit` would register only the first.

set -eu

die() {
  printf 'forgejo-helm-repo-add: %s\n' "$1" >&2
  exit 2
}

# Transient-absorption budget (prod run 549, 2026-12-06: an upstream index host
# SYN-blackholed while the 20-cell bootstrap fan registered concurrently; the
# kernel's ~131 s connect timeout killed both mid-loop cells in the SAME second,
# exit 1, zero evidence in the job log). A bounded attempt turns that blackhole
# into a fast retryable failure; the retries absorb blips shorter than the whole
# budget. Past it the D45 FINDING-2 law still rules: a persistently dead
# upstream reddens the cell LOUD — naming itself — and the next fan re-covers.
ADD_TIMEOUT=${ADD_TIMEOUT:-60}
ADD_ATTEMPTS=${ADD_ATTEMPTS:-3}

add_repo() {
  # timeout wraps the call without touching the argv: the row registration stays
  # exactly `helm repo add <name> <url>` (t21's executed contract parses that
  # argv, and the runner image ships coreutils — no new dependency class).
  local attempt=1
  until timeout "$ADD_TIMEOUT" helm repo add "$1" "$2"; do
    if [ "$attempt" -ge "$ADD_ATTEMPTS" ]; then
      die "helm repo add $1 $2 failed after $ADD_ATTEMPTS attempts of ${ADD_TIMEOUT}s — the last helm error is above"
    fi
    attempt=$((attempt + 1))
    sleep 2
  done
}

# A missing charts/ is a wrong cwd, not an empty registration: the die
# names it instead of `ls` dying with an unreadable message under -e.
[ -d charts ] || die 'charts/ is missing — run at the checked-out repo root'

for dir in $(ls -d charts/*/); do
  # NAME + first URL-shaped field: a dependency with an empty
  # REPOSITORY column shifts "unpacked" into $3, and
  # `helm repo add <name> unpacked` breaks this step under bash -e
  # (cf-77 r2 finding — repro: declared subchart with repository: "")
  helm dependency list $dir 2> /dev/null | tail +2 | head -n -1 | awk '{ for (i = 2; i <= NF; i++) if ($i ~ /^(https?|oci|file):\/\//) { print $1, $i; next } }' | while read name url; do
    if [[ ! "$url" =~ ^(oci|file):// ]]; then
      add_repo "$name" "$url"
    fi
  done
done
