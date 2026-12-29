# One-shot GGUF import attempt for the spellbreak Glimmer lane (AD-519).
#
# Purpose: carry the `rad-convert` GGUF import of the published spellbreak
# GGUF as an image entrypoint, producing evidence either way. The attempt
# authors no pack, no upload, and no ramp flip — it is the attempt, not
# the build.
#
# Owner direction 2026-12-28: the attempt must be a script built INTO a
# container, not a Forgejo workflow. The C02 workflow form is deleted in
# this chunk; keeping two orchestration copies would let them drift.
#
# Base-image tool inventory (planner-verified 2026-12-28 from the pinned
# 2.13.0 layer listing): the only shell is /bin/sh (busybox 1.36.1); real
# binaries are usr/bin/curl and usr/bin/jq only. There is no python3 and
# no sha256sum/stat/df/free symlink on PATH — import.sh therefore calls
# `busybox sha256sum` / `busybox stat` / `busybox df` / `busybox free`
# (with a bare-command probe first) and fails loud naming any missing
# tool. No apt/apk step: the base ships everything the script needs.
#
# uid/volume story: the base config runs as 65532:65532, so USER 65532
# is explicit here. The host mount at /work must be chowned to
# 65532:65532 (or run with --user 0 as the recorded fallback); the
# script's writability preflight fails loud with that remedy instead of
# downloading into a read-only mount.
# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance
FROM docker.io/stilldeadcode/radiance:2.13.0

# --chmod is applied at COPY time (build root), not by a later RUN: the
# base image's uid 65532 cannot chmod a root-owned COPY (run 3987).
COPY --chmod=0755 import.sh /opt/glimmer-import/import.sh
RUN test -x /opt/radiance/bin/rad-convert \
    && test -x /opt/radiance/bin/rad-info \
    && sh -n /opt/glimmer-import/import.sh

USER 65532
WORKDIR /work
ENTRYPOINT ["/bin/sh", "/opt/glimmer-import/import.sh"]
