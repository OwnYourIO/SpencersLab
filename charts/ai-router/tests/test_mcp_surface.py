# cf-179 AM-16 (DECISIONS D31, owner rulings 2026-12-10, test-lane authored) —
# the MCP Gateway config surface (89ae5dd4f) and the Postgres PREP package
# (2dcbd77a1). The router's built-in MCP gateway loads config.yaml's top-level
# mcp_servers: MAP (proxy_server.py v1.113.0 :7626 load_servers_from_config,
# unconditional on store_model_in_db; DB-less the file is fully authoritative).
# Three boot/leak laws the ConfigMap merge must survive every render:
#   NO-HYPHEN — validate_mcp_server_name rejects the MCP_TOOL_PREFIX_SEPARATOR
#     '-' at load (mcp_server/utils.py:549-568, the docs' own internal-db
#     example; values.yaml:39-42 carries the shipped law comment) — every seed
#     name is underscored BY LAW, not taste.
#   CREDENTIAL-FREE — all six seeds are auth_type: none, the same posture the
#     OpenCode clients of these endpoints carry (D31); any key/token/secret-
#     bearing key inside the map is the leak class this leg refuses loudly.
#   EMPTY-GATE — templates/configmap-ai-router.yaml merges with
#     deepCopy + `with .Values.mcpServers`, so an empty/null override renders
#     NO mcp_servers key at all, never an empty one (configmap template
#     :16-19).
# Task B (2dcbd77a1) is PREP, not the flip: store_model_in_db STAYS false (D2
# stands, Git remains config authority); the salt/DB ExternalSecret legs and
# env entries ride Helm comments (render NOTHING pre-mint); the DATABASE_URL
# leg is permanently commented until T2 — its mere env presence opens a real
# Prisma connection at startup regardless of the flag (v1.113.0
# proxy_server.py:1905-1915; values.yaml:23-27 carries the law comment).

from __future__ import annotations

import copy
import re

import airouter_testlib as A

# The owner-seeded six (D31): dev fleet + the wuulf pair, urls verbatim from
# the shipped values map — a drifted seed set is a drifted owner ruling.
SEEDS = {
    "dev_playwright": "https://mcp.dev.scifi.farm/playwright/mcp",
    "dev_renovate": "https://mcp.dev.scifi.farm/renovate/mcp",
    "dev_searxng": "https://mcp.dev.scifi.farm/searxng/mcp",
    "dev_boards": "https://mcp.dev.scifi.farm/boards/mcp",
    "home_wuulf_budget": "https://mcp.home-lab.spencerslab.com/wuulf-budget/mcp",
    "home_wuulf_budget_admin": "https://mcp.home-lab.spencerslab.com/wuulf-budget-admin/mcp",
}

CRED_KEY = re.compile(r"(?i)(key|token|authoriz|secret|password|credential|apikey|api_key)")


def _walk_keys(obj, path=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield f"{path}.{k}" if path else str(k), str(k)
            yield from _walk_keys(v, f"{path}.{k}" if path else str(k))
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from _walk_keys(v, f"{path}[{i}]")


def check_mcp(mcp) -> list[str]:
    """Pure grader over the rendered mcp_servers map: exact seed set, the
    shipped url/transport/auth_type shape, the hyphen boot law, and the
    credential-free walk. Proven to fire by the in-memory plants below (F16)."""
    errs = []
    if not isinstance(mcp, dict):
        return [f"mcp_servers is {type(mcp).__name__}, want a MAP name->config "
                "(load_servers_from_config takes dict[str, MCPServerConfig])"]
    missing = sorted(set(SEEDS) - set(mcp))
    extra = sorted(set(mcp) - set(SEEDS))
    if missing or extra:
        errs.append(f"SEED-MISMATCH: missing {missing}, foreign {extra} — the seed set IS the "
                    "owner ruling (D31: dev fleet + wuulf pair, six, exact)")
    for name, cfgm in mcp.items():
        if "-" in name:
            errs.append(f"NO-HYPHEN law violated by {name!r} — validate_mcp_server_name rejects "
                        "the '-' tool-prefix separator at load (mcp_server/utils.py:549-568, "
                        "values.yaml:39-42): boot refuses the whole config")
        if not isinstance(cfgm, dict):
            errs.append(f"{name}: entry is {type(cfgm).__name__}, want a map")
            continue
        if cfgm.get("transport") != "http":
            errs.append(f"{name}: transport {cfgm.get('transport')!r}, want http (Streamable-HTTP)")
        if cfgm.get("auth_type") != "none":
            errs.append(f"{name}: auth_type {cfgm.get('auth_type')!r}, want none (D31 "
                        "credential-free posture; per-server upstream auth is a future card)")
        if name in SEEDS and cfgm.get("url") != SEEDS[name]:
            errs.append(f"{name}: url {cfgm.get('url')!r}, want {SEEDS[name]!r}")
        for path, key in _walk_keys(cfgm):
            if CRED_KEY.search(key):
                errs.append(f"CREDENTIAL-BEARING key {name}.{path} — the map must stay "
                            "credential-free (D31); a per-server secret is an owner+mint+card act")
    return errs


def test_mcp_servers_surface():
    """Legs 1-5: rendered map shape, hyphen law, credential-free walk, both
    teeth directions, and the empty-override with-gate."""
    cfg = A.rendered_config()
    mcp = cfg.get("mcp_servers")
    assert isinstance(mcp, dict), (
        "no top-level mcp_servers map in the render — the ConfigMap deepCopy/with merge "
        "(89ae5dd4f) did not land or the seed values moved")
    errs = check_mcp(mcp)
    assert not errs, f"MCP surface drift (D31): {errs}"
    # Teeth, in-memory (the falsifier law of this testlib's header):
    planted = copy.deepcopy(mcp)
    planted["dev-playwright"] = planted.pop("dev_playwright")
    terr = check_mcp(planted)
    assert any("NO-HYPHEN" in e for e in terr), f"teeth: a hyphenated seed escaped: {terr}"
    planted2 = copy.deepcopy(mcp)
    del planted2["dev_boards"]
    terr2 = check_mcp(planted2)
    assert any("SEED-MISMATCH" in e for e in terr2), f"teeth: a dropped seed escaped: {terr2}"
    planted3 = copy.deepcopy(mcp)
    planted3["dev_searxng"]["api_key"] = "{env:SOME_TOKEN}"
    terr3 = check_mcp(planted3)
    assert any("CREDENTIAL" in e for e in terr3), f"teeth: a planted credential key escaped: {terr3}"
    # Empty-override leg: the template's `with` gate renders NO key at all.
    cfg_empty = A.rendered_config(extra_sets=("mcpServers=null",))
    assert "mcp_servers" not in cfg_empty, (
        "mcpServers=null rendered an mcp_servers key anyway — the with-gate regressed to an "
        "empty-map render (templates/configmap-ai-router.yaml :16-19 law)")


def test_taskb_postgres_prep_is_inert():
    """Leg 6: the D31 Postgres PREP renders NOTHING beyond the shipped master
    key, keeps store_model_in_db false, and the sextet (3 chart placeholders +
    3 commented custom-values sentinels) sits in the pre-mint posture."""
    docs = A.render_docs()
    es = A.one_kind(docs, "ExternalSecret", "D31")
    assert es["metadata"]["name"] == "litellm"
    secret_keys = [d["secretKey"] for d in es["spec"]["data"]]
    assert secret_keys == ["LITELLM_MASTER_KEY"], (
        f"ExternalSecret data legs are {secret_keys} — the salt/DB entries are Helm-comment "
        "gated and must render NOTHING pre-mint (uncommenting them unresolved would leak "
        "placeholders into the manifest, the template's AC2 note)")
    remote = es["spec"]["data"][0]["remoteRef"]
    assert remote["key"] == "test-uuid" and remote["property"] == "api_key"

    cfg = A.rendered_config()
    assert cfg["litellm_settings"]["store_model_in_db"] is False, (
        "store_model_in_db flipped — D31 is PREP only; D2 stands, Git remains config "
        "authority until T2 provisions the DB")

    env_names = sorted(e["name"] for e in A.main_container(A.deployment(docs))["env"])
    assert env_names == ["LITELLM_LOCAL_MODEL_COST_MAP", "LITELLM_MASTER_KEY", "NO_DOCS", "NO_OPENAPI"], (
        f"container env is {env_names} — the T2 package stays COMMENTED (the shipped four "
        "only): a bare DATABASE_URL env opens a Prisma connection at boot regardless of "
        "store_model_in_db (v1.113.0 proxy_server.py:1905-1915)")

    vals_text = (A.CHART_DIR / "values.yaml").read_text()
    assert "# LITELLM_SALT_KEY:" in vals_text and "# DATABASE_URL:" in vals_text, (
        "the commented mint-package env legs vanished — the owner's as-one-package "
        "uncomment (D31) needs them shipped in place")

    bw = A.chart_values().get("bitwardenIds") or {}
    assert set(bw) == {"litellm", "litellm_salt_key", "litellm_database_url"} and all(
        v == "OVERRIDE_VIA_CUSTOM_VALUES" for v in bw.values()), (
        f"bitwardenIds is {bw!r} — the sextet's chart half is the three-way placeholder pair set (D31)")
    cv_text = (A.REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml").read_text()
    for key in ("litellm", "litellm_salt_key", "litellm_database_url"):
        assert re.search(rf"^[ \t]*#[ \t]*{key}:", cv_text, re.M), (
            f"custom-values sentinel line '#  {key}:' missing — the sextet's custom-values half "
            "pairs the OVERRIDE_VIA_CUSTOM_VALUES placeholders 1:1 in the pre-mint posture "
            "(D24/D27/AM-14: commented lines, UUIDs land at mint)")
        assert not re.search(rf"^[ \t]*{key}:", cv_text, re.M), (
            f"custom-values carries an UNCOMMENTED {key} leg — pre-mint the UUIDs do not "
            "exist; an uncommented leg without a minted item is a sync-crash, not a prep")
