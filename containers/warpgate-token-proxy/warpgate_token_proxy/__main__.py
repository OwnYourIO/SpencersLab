"""Entry point: ``python3 -m warpgate_token_proxy`` (the harness contract).

Startup is fail-closed — a config error prints its named variable to stderr
and exits non-zero before anything binds. SIGTERM/SIGINT drain the listener
through ``server.shutdown()`` off the signal-handling thread; worker threads
are daemons, so nothing outlives the process.
"""

from __future__ import annotations

import logging
import signal
import sys
import threading
from http.server import ThreadingHTTPServer

from . import config
from .proxy import ProxyHandler
from .tokens import TokenSource

log = logging.getLogger("warpgate-token-proxy")


def main() -> int:
    try:
        cfg = config.load()
    except config.ConfigError as exc:
        print(f"warpgate-token-proxy: {exc}", file=sys.stderr, flush=True)
        return 1

    logging.basicConfig(
        stream=sys.stderr,
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )

    source = TokenSource(
        token_url=cfg.token_url,
        client_id=cfg.client_id,
        client_secret=cfg.client_secret,
        margin_s=cfg.refresh_margin_s,
    )
    server = ThreadingHTTPServer(("0.0.0.0", cfg.listen_port), ProxyHandler)
    server.daemon_threads = True
    server.token_source = source
    server.upstream_url = cfg.upstream_url

    def _stop(signum, frame):
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)

    log.info("listening port=%s upstream=%s", cfg.listen_port, cfg.upstream_url)
    try:
        server.serve_forever()
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
