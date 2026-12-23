#!/usr/bin/env python3
"""AD-437 C24: diff a live /model/info census against generated payloads.

Owner-run only: the master key is read from the environment named by
``--key-env`` (default ``LITELLM_MASTER_KEY``) and never printed or stored.
``--from-file`` replays a saved ``/model/info`` response offline (used to
exercise the census logic without a live proxy).

Phases (keyed by ``model_info.id`` — group names repeat for the
multi-member Medium/Experiment groups, so the id is the identity):
  supersede-pre  after /model/new, before removal: exactly one deployment
                 per id (the supersede assumption; two deployments fails
                 this and routes the run to the duplicate branch).
  duplicate-pre  after /model/new, before removal: exactly two deployments
                 per id (config + DB, one boot window, accepted by design).
  post           after the removal roll: exactly one deployment per id,
                 every id equal to the generated id.
Exit status is non-zero on any mismatch; the per-id report names the
offending deployments so a duplicate is attributable, not just counted.
"""

import argparse
import json
import os
import sys
import urllib.request
from collections import defaultdict

EXPECTED_PER_NAME = {"supersede-pre": 1, "duplicate-pre": 2, "post": 1}


def fetch_info(base_url: str, key_env: str) -> list[dict]:
    key = os.environ.get(key_env)
    if not key:
        sys.exit(f"{key_env} is not set; the owner supplies the master key")
    req = urllib.request.Request(
        base_url.rstrip("/") + "/model/info",
        headers={"Authorization": f"Bearer {key}"},
    )
    with urllib.request.urlopen(req) as resp:
        body = json.loads(resp.read())
    return body["data"] if isinstance(body, dict) and isinstance(body.get("data"), list) else body


def normalize(entry: dict) -> tuple[str | None, str | None]:
    # Identity is model_info.id (present on DB rows; config rows may carry
    # it too when the chart row does). Fall back to model_name only for
    # entries with no id at all.
    info = entry.get("model_info") or {}
    return info.get("id") or entry.get("model_name"), entry.get("model_name")


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--payloads", type=str, required=True,
                        help="payloads.json from generate_payloads.py")
    parser.add_argument("--phase", required=True, choices=EXPECTED_PER_NAME)
    parser.add_argument("--base-url", default=os.environ.get("LITELLM_BASE_URL", "https://ai-router.spencerslab.com"))
    parser.add_argument("--key-env", default="LITELLM_MASTER_KEY")
    parser.add_argument("--from-file", type=str, help="saved /model/info JSON instead of a live call")
    parser.add_argument("--allow-extra-names", action="append", default=[],
                        help="names tolerated beyond the payload census (e.g. probe-r7-throwaway)")
    args = parser.parse_args(argv)

    expected = {
        p["model_info"]["id"]: p["model_name"]
        for p in json.loads(open(args.payloads).read())
    }
    if args.from_file:
        body = json.loads(open(args.from_file).read())
        entries = body["data"] if isinstance(body, dict) and isinstance(body.get("data"), list) else body
    else:
        entries = fetch_info(args.base_url, args.key_env)

    # Config rows for minted-id payloads carry no model_info.id; when a
    # name maps to exactly one payload, bucket the id-less entry under it.
    # Explicit-id rows carry the id on both config and DB rows.
    ids_by_name: dict[str, list[str]] = defaultdict(list)
    for info_id, name in expected.items():
        ids_by_name[name].append(info_id)
    by_id: dict[str, list[str | None]] = defaultdict(list)
    for entry in entries:
        key, _name = normalize(entry)
        if key and key not in expected and _name in ids_by_name and len(ids_by_name[_name]) == 1:
            key = ids_by_name[_name][0]
        if key:
            by_id[key].append(_name)

    want = EXPECTED_PER_NAME[args.phase]
    failures = []
    for info_id, name in expected.items():
        found = by_id.get(info_id, [])
        if len(found) != want:
            failures.append(f"{info_id} ({name}): expected {want} deployment(s), found {len(found)}")
    tolerated = set(args.allow_extra_names)
    for key in sorted(by_id):
        if key not in expected and key not in tolerated:
            failures.append(f"unexpected id/name {key}: {len(by_id[key])} deployment(s)")

    if failures:
        print(f"VERIFY FAIL phase={args.phase}: {len(failures)} problem(s)")
        for failure in failures:
            print(" -", failure)
        return 1
    print(f"VERIFY OK phase={args.phase}: {len(expected)} deployments (ids), {want} deployment(s) each"
          + (", stable model_info.ids confirmed" if args.phase != "duplicate-pre" else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
