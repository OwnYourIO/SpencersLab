#!/usr/bin/env python3
"""AD-437 C24: render charts/litellm and emit one /model/new payload per group.

Reads the RENDER (``helm template --show-only templates/configmap-litellm.yaml``),
never the values YAML source, so every payload's ``litellm_params`` and
``model_info`` are byte-equal to the rendered row.
Emits ``payloads.json`` / ``payloads.jsonl`` (one object per group, in render
order), ``probe.json`` (the throwaway ``probe-r7-throwaway`` group), and
``census.json`` (name -> ``model_info.id`` / backend / api_base).

Owner-run roll (supersede branch assumed, DECISIONS ROUND 7 probe ruling:
the probe is skipped; a duplicate is caught by the per-deployment count
in verify_model_info.py, not by a probe):

1. Generate from the pre-removal chart, on the gpu seat's DB gate:
   ``python3 scripts/litellm-db-migration/generate_payloads.py \
       --output-dir /tmp/opencode/ad437-c24``
   (``--set database.enabled=true`` matches services/gpu/prod; the default
   chart gate is false and only flips ``store_model_in_db``.)
2. Owner only (master key lives solely in the litellm ExternalSecret):
   ``POST /model/new`` once per payload in ``payloads.jsonl`` with
   ``Authorization: Bearer $LITELLM_MASTER_KEY``. No agent session makes
   these calls. ``model_info.id`` is the rendered row's own id where the
   18-row surface carries one (multi-member groups: Medium, Experiment,
   Large), else a stable ``ad437-<slug>``; a duplicate ``id`` is a
   create-only PK collision, not a silent upsert. Group names repeat for
   multi-member groups, so identity is the ``id``, never the name alone.
3. Verify the live registry before any removal commit lands:
   ``python3 scripts/litellm-db-migration/verify_model_info.py \
       --payloads payloads.json --phase supersede-pre``
   Exactly one deployment per ``model_info.id``. If any id shows two, HOLD
   the removal commit and take the duplicate branch instead: verify the DB
   roster, remove ``model_list``, roll once, then re-verify ``--phase post``
   (one boot + one reload interval; ``proxy_config_reload_interval_seconds``
   is unset anywhere, so the pinned 30s default applies and the verify
   window is max(30s, 60s) = 60s).
4. Push the held removal commit; ArgoCD rolls via ``checksum/config``.
   Re-verify ``--phase post``: 18 groups, exactly one deployment per
   ``model_info.id``, every id equal to the generated id (the DB-row
   evidence; the UI DB badge is the owner's visual check on top of it),
   no boot-log evictions. Smoke: one ``Small`` chat call, then one
   ``PATCH /model/{id}/update`` on a harmless ``model_info`` field proving
   live PATCH lands (config-owned rows refuse this; DB rows do not).
5. Rollback: restore the removal commit (``git revert`` / re-apply the
   ``model_list`` block). Config rows re-enter at next boot; DB rows are
   ignored while the file owns the names, so the registry returns to
   config-only ownership without deleting DB rows.

PATCH semantics (RESEARCH R5 P5/P6): partial overlay on ``litellm_params``
/ ``model_info`` only; unsupplied keys survive. There is no anchor
operation API-side: a tier redirect is one PATCH per deployment in the tier.
"""

import argparse
import copy
import json
import re
import subprocess
import sys
from pathlib import Path

import yaml

EXPECTED_COUNT = 18


def stable_id(model_name: str) -> str:
    return "ad437-" + re.sub(r"[^A-Za-z0-9]+", "-", model_name).strip("-")


def render_config(chart: Path, extra_sets: list[str]) -> dict:
    cmd = [
        "helm", "template", str(chart),
        "--show-only", "templates/configmap-litellm.yaml",
    ]
    for assignment in extra_sets:
        cmd += ["--set", assignment]
    out = subprocess.run(cmd, capture_output=True, text=True, check=True)
    manifest = yaml.safe_load(out.stdout)
    config_text = manifest["data"]["config.yaml"]
    return yaml.safe_load(config_text)


def build_payload(row: dict) -> dict:
    params = copy.deepcopy(row["litellm_params"])
    # Preserve the rendered model_info wholesale (window, effort levels,
    # explicit ids); only mint an id where the row carries none.
    model_info = copy.deepcopy(row.get("model_info") or {})
    model_info.setdefault("id", stable_id(row["model_name"]))
    return {
        "model_name": row["model_name"],
        "litellm_params": params,
        "model_info": model_info,
    }


def build_probe(small_row: dict) -> dict:
    # Throwaway group on the Small backend: harmless to create, deleteable
    # afterwards. Retained in the artifact for the record even though the
    # ROUND 7 ruling skips the live probe.
    probe = build_payload(small_row)
    probe["model_name"] = "probe-r7-throwaway"
    probe["model_info"] = {
        "id": "ad437-probe-r7-throwaway",
        "max_input_tokens": 1048576,
        "supports_reasoning": True,
    }
    return probe


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--chart", type=Path, default=Path("charts/litellm"))
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--set", dest="extra_sets", action="append", default=[],
                        help="extra --set assignment; default adds database.enabled=true")
    parser.add_argument("--expected-count", type=int, default=EXPECTED_COUNT)
    args = parser.parse_args(argv)

    extra_sets = args.extra_sets or ["database.enabled=true"]
    config = render_config(args.chart, extra_sets)
    model_list = config.get("model_list")
    if not isinstance(model_list, list):
        parser.error("rendered config.yaml has no model_list list")
    if len(model_list) != args.expected_count:
        parser.error(f"expected {args.expected_count} model_list groups, got {len(model_list)}")

    # Group names repeat for multi-member groups (Medium x3, Experiment x2);
    # identity is (name, model_info.id), which must be unique.
    identities = [(row["model_name"], (row.get("model_info") or {}).get("id") or stable_id(row["model_name"]))
                  for row in model_list]
    if len(set(identities)) != len(identities):
        dupes = sorted({f"{n}/{i}" for n, i in identities if identities.count((n, i)) > 1})
        parser.error(f"duplicate (model_name, model_info.id) values: {dupes}")

    payloads = []
    census = []
    for row in model_list:
        payload = build_payload(row)
        # Self-check: the payload must carry the rendered row verbatim.
        if payload["litellm_params"] != row["litellm_params"]:
            parser.error(f"litellm_params drift for {row['model_name']}")
        for key, value in (row.get("model_info") or {}).items():
            if key == "id":
                continue  # minted when absent; preserved when rendered
            if payload["model_info"].get(key) != value:
                parser.error(f"model_info drift for {row['model_name']}: {key}")
        payloads.append(payload)
        census.append({
            "model_name": row["model_name"],
            "model_info_id": payload["model_info"]["id"],
            "model": row["litellm_params"].get("model"),
            "api_base": row["litellm_params"].get("api_base"),
        })

    small_row = next(row for row in model_list if row["model_name"] == "Small")
    args.output_dir.mkdir(parents=True, exist_ok=True)
    (args.output_dir / "payloads.json").write_text(json.dumps(payloads, indent=2, sort_keys=True) + "\n")
    (args.output_dir / "payloads.jsonl").write_text(
        "".join(json.dumps(p, sort_keys=True) + "\n" for p in payloads))
    (args.output_dir / "probe.json").write_text(json.dumps(build_probe(small_row), indent=2, sort_keys=True) + "\n")
    (args.output_dir / "census.json").write_text(json.dumps(census, indent=2, sort_keys=True) + "\n")
    print(f"wrote {len(payloads)} payloads + probe.json + census.json to {args.output_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
