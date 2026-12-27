#!/usr/bin/env bash
# AD-503 C18 (c) fixed-query concurrency probe — the read-only live leg.
#
# Fires the fixed query set (5 single-token queries, one per enabled
# general-engine class, the C02/C08 attribution set) 16-at-once against
# dev-searxng, then single-threaded, recording p50/p95, the count of
# client ReadTimeouts at gpt-researcher's 20 s literal, and
# unresponsive_engines per response. The before/after pair brackets
# the C18 server-side fix (GRANIAN_BLOCKING_THREADS +
# max_request_timeout 8.0): after-state single-threaded p95 must be
# ≤ the 8.0 s cap and the 16-at-once pass must show no ReadTimeout at
# 20 s (or the residual is the client-patch trigger for task (b)).
#
# This is a live leg, not a render test: it runs only where a
# dev-searxng instance is reachable (in-cluster, post-resync — the
# subPath settings mount does not pick up the 1 h ESO refresh alone).
# Unreachable base => SKIP with a warning, never a false green.
#
# Usage: bash tests/services/ad-503-searxng-concurrency-probe.sh [base-url]
#   base-url defaults to http://dev-searxng.default.svc.cluster.local:8080
set -euo pipefail

cd "$(git rev-parse --show-toplevel)" || { echo "fail: not in repo"; exit 2; }

BASE="${1:-http://dev-searxng.default.svc.cluster.local:8080}"

python3 - "$BASE" <<'PY'
import json, statistics, sys, threading, time, urllib.error, urllib.parse, urllib.request

base = sys.argv[1]
# The C02/C08 fixed set: one single token per general-engine class.
QUERIES = ["DO", "USE", "SHOULD", "CONFIGURE", "PLACE"]
CLIENT_TIMEOUT = 20.0  # gpt-researcher v3.8.1's hardcoded literal
CAP = 8.0             # outgoing.max_request_timeout (C18)

def fetch(query):
    url = f"{base}/search?{urllib.parse.urlencode({'q': query, 'format': 'json'})}"
    start = time.monotonic()
    try:
        with urllib.request.urlopen(url, timeout=CLIENT_TIMEOUT) as resp:
            body = json.loads(resp.read().decode())
        return {"query": query, "seconds": time.monotonic() - start,
                "read_timeout": False,
                "unresponsive": body.get("unresponsive_engines") or [],
                "results": len(body.get("results") or [])}
    except urllib.error.URLError as exc:
        # A timeout surfaces as URLError wrapping a socket timeout;
        # distinguish it from a refused/unreachable base.
        if isinstance(exc.reason, TimeoutError) or "timed out" in str(exc).lower():
            return {"query": query, "seconds": time.monotonic() - start,
                    "read_timeout": True, "unresponsive": [], "results": 0}
        raise

def pct(values, q):
    if not values:
        return None
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(q * len(ordered)))]

# Reachability gate: one request first; unreachable => skip, never fail.
try:
    probe = fetch(QUERIES[0])
except Exception as exc:
    print(f"SKIP: {base} unreachable ({type(exc).__name__}: {exc}); "
          "the concurrency probe is a live leg, run it post-resync where "
          "dev-searxng is reachable")
    sys.exit(0)

# 16-at-once: cycle the fixed set to 16 concurrent requests.
jobs = [QUERIES[i % len(QUERIES)] for i in range(16)]
results, lock = [], threading.Lock()
def worker(query):
    try:
        outcome = fetch(query)
    except Exception as exc:  # noqa: BLE001 — record, do not abort the fan
        outcome = {"query": query, "seconds": None, "read_timeout": False,
                   "unresponsive": [], "results": 0, "error": f"{type(exc).__name__}: {exc}"}
    with lock:
        results.append(outcome)
threads = [threading.Thread(target=worker, args=(q,)) for q in jobs]
for t in threads:
    t.start()
for t in threads:
    t.join()
lat = [r["seconds"] for r in results if r.get("seconds") is not None]
read_timeouts = sum(1 for r in results if r.get("read_timeout"))
print(f"concurrent 16-at-once: p50={pct(lat, 0.5)} p95={pct(lat, 0.95)} "
      f"ReadTimeout(20s)={read_timeouts}/16")
for r in sorted(results, key=lambda r: r["query"]):
    print(f"  {r['query']}: {r.get('seconds')}s read_timeout={r.get('read_timeout')} "
          f"results={r.get('results')} unresponsive={r.get('unresponsive')}")

# Single-threaded pass: the response budget itself, against the cap.
single = [fetch(q) for q in QUERIES]
lat = [r["seconds"] for r in single if r.get("seconds") is not None]
p95 = pct(lat, 0.95)
print(f"single-threaded: p50={pct(lat, 0.5)} p95={p95} cap={CAP}s")
if p95 is not None and p95 > CAP:
    sys.exit(f"FAIL: single-threaded p95 {p95}s exceeds the {CAP}s max_request_timeout cap (C18 AC2)")
if read_timeouts:
    sys.exit(f"FAIL: {read_timeouts}/16 concurrent requests hit the 20 s client ReadTimeout — "
             "residual is the client-patch trigger for C18 task (b) (C18 AC2)")
print("ok: concurrency probe — single-threaded p95 within cap, no 20 s ReadTimeout at 16-at-once (C18 AC2)")
PY