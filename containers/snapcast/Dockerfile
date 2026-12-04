# Build librespot with cargo in builder stage
FROM rust:slim-bookworm AS builder
ARG LIBRESPOT_VERSION=0.4.2
RUN cargo install librespot --version "${LIBRESPOT_VERSION}" --no-default-features

# Install snapcast and copy librespot binary from builder stage
FROM debian:bookworm-slim
COPY --from=builder /usr/local/cargo/bin/librespot /usr/local/bin/
# The snapserver .deb creates its own snapserver system user at install, so a
# useradd in this RUN exits 9 (run 454). chown — chmod takes no user:group —
# hands /var/lib/snapserver to that user; USER snapserver below resolves through
# the passwd entry the .deb wrote.
RUN DEBIAN_FRONTEND=noninteractive apt-get update && apt-get full-upgrade -y \
    && apt-get install -y wget alsa-utils unzip squeezelite \
    && wget https://github.com/badaix/snapcast/releases/download/v0.28.0/snapcast_0.28.0_amd64-debian-bookworm.zip \
    && unzip snapcast_0.28.0_amd64-debian-bookworm.zip \
    && apt-get install -y ./snapserver_0.28.0-1_amd64.deb \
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
