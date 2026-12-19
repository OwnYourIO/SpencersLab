# Build librespot with cargo in builder stage
FROM rust:slim-bookworm AS builder
ARG LIBRESPOT_VERSION=0.4.2
RUN cargo install librespot --version "${LIBRESPOT_VERSION}" --no-default-features

# Install snapcast and copy librespot binary from builder stage
FROM debian:bookworm-slim
COPY --from=builder /usr/local/cargo/bin/librespot /usr/local/bin/
# renovate: datasource=github-releases depName=snapcast/snapcast
ARG SNAPCAST_VERSION=0.35.0
# Releases publish one deb per component (the pre-0.29 all-in-one archive also
# carried snapclient — no consumer of this image runs it, the players are
# separate images), under the snapcast/snapcast org the project moved to. The
# plain bookworm build matches this base and pulls no pulse/pipewire, unlike
# its _with-pipewire sibling. ADD rather than the wget the roc legs below use:
# no fetcher has to be installed for it, and its layer is cached on the URL, so
# a change to the RUN below alone does not re-download.
ADD https://github.com/snapcast/snapcast/releases/download/v${SNAPCAST_VERSION}/snapserver_${SNAPCAST_VERSION}-1_amd64_bookworm.deb /tmp/snapserver.deb
# The snapserver .deb creates its own snapserver system user at install, so a
# useradd in this RUN exits 9 (run 454). chown — chmod takes no user:group —
# hands /var/lib/snapserver to that user; USER snapserver below resolves through
# the passwd entry the .deb wrote. That postinst is also what creates
# /var/lib/snapserver — the package's data carries no such path — so the chown
# below has a target.
RUN DEBIAN_FRONTEND=noninteractive apt-get update && apt-get full-upgrade -y \
    && apt-get install -y wget alsa-utils squeezelite /tmp/snapserver.deb \
    # install roc-toolkit from 
    && wget https://github.com/roc-streaming/roc-toolkit/releases/download/v0.4.0/roc_0.4.0_amd64.deb \
    && wget https://github.com/roc-streaming/roc-toolkit/releases/download/v0.4.0/libroc_0.4.0_amd64.deb \
    && wget https://github.com/roc-streaming/roc-toolkit/releases/download/v0.4.0/libroc-dev_0.4.0_amd64.deb \
    && apt-get install -y vim ./*.deb \
    && rm ./*deb \
    # cleanup
    && rm -rf /tmp/* \
    && chown -R snapserver:snapserver /var/lib/snapserver \
    && apt-get clean && rm -fR /var/lib/apt/lists
USER snapserver
CMD ["/usr/bin/snapserver"]
LABEL VERSION=v1.0.1 \
    org.opencontainers.image.version=v1.0.1 \
    TAG=snapcast
