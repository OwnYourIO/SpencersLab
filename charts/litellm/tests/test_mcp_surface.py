# cf-179 AM-16 (DECISIONS D31, owner rulings 2026-12-10, test-lane authored) —
# the MCP Gateway config surface (89ae5dd4f) and the Postgres PREP package
# (2dcbd77a1). The router's built-in MCP gateway loads config.yaml's top-level
# mcp_servers: MAP (proxy_server.py v1.113.0 :7626 load_servers_from_config,
# unconditional on store_model_in_db; DB-less the file is fully authoritative).
# Three boot/leak laws the ConfigMap merge must survive every render:
#   NO-HYPHEN — validate_mcp_server_name rejects the MCP_TOOL_PREFIX_SEPARATOR
#     '-' at load (mcp_server/utils.py:549-568, the docs' own internal-db
#     example; values.yaml:46-49 carries the shipped law comment) — every seed
#     name is underscored BY LAW, not taste.
#   CREDENTIAL-FREE — all six seeds are auth_type: none, the same posture the
#     OpenCode clients of these endpoints carry (D31); any key/token/secret-
#     bearing key inside the map is the leak class this leg refuses loudly.
#   EMPTY-GATE — templates/configmap-ai-router.yaml merges with
#     deepCopy + `with .Values.mcpServers`, so an empty/null override renders
#     NO mcp_servers key at all, never an empty one (configmap template
#     :16-19).
# Task B (2dcbd77a1) was PREP, not the flip; AM-19 re-pin at 68043c71e (D34
# mint landed): store_model_in_db STILL false (D2 stands, Git remains config
# authority, the DB itself is T2); the salt ES + env legs now ship UNCOMMENTED
# (own LOGIN item, password field, delivered at both D24 homes); the
# DATABASE_URL leg stays Helm-commented until T2 — its mere env presence opens
# a real
# Prisma connection at startup regardless of the flag (v1.113.0
# proxy_server.py:1905-1915; values.yaml:29-34 carries the law comment).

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
                        "values.yaml:46-49): boot refuses the whole config")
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
    """Leg 6, re-pinned at AM-19 (owner mint landed 68043c71e, D34): the
    ExternalSecret is POST-MINT two entries — LITELLM_MASTER_KEY + its own
    LOGIN-item sibling LITELLM_SALT_KEY, both property password — and the
    container env carries both. The DB leg stays PARKED exactly as pre-mint:
    store_model_in_db false, DATABASE_URL Helm-commented (a bare DSN env
    opens a Prisma connection at boot regardless of the flag). The
    custom-values sextet split per D24: key + salt lines UNCOMMENTED with the
    two real item UUIDs at BOTH homes (top-level sentinel pairing + the
    per-app delivery lane in services/gpu/prod/values.yaml, which the D34
    mint landed), database_url still commented. The name keeps its AM-16
    spelling for the cited inventory; the graded truth is post-mint."""
    docs = A.render_docs()
    es = A.one_kind(docs, "ExternalSecret", "D31")
    assert es["metadata"]["name"] == "litellm"
    data = es["spec"]["data"]
    secret_keys = [d["secretKey"] for d in data]
    assert secret_keys == ["LITELLM_MASTER_KEY", "LITELLM_SALT_KEY"], (
        f"ExternalSecret data legs are {secret_keys} — post-mint (68043c71e/D34) exactly the "
        "key+salt pair ships UNCOMMENTED and the DATABASE_URL leg stays Helm-commented "
        "(a rendered DSN leg before T2 would boot-fail against a dead Postgres)")
    for d in data:
        rr = d["remoteRef"]
        assert rr["key"] == "test-uuid" and rr["property"] == "password", (
            f"{d['secretKey']} leg is {rr} — AM-18/AM-19: own LOGIN item, built-in password")

    cfg = A.rendered_config()
    assert cfg["litellm_settings"]["store_model_in_db"] is False, (
        "store_model_in_db flipped — the DB itself is still T2; D2 stands, Git remains "
        "config authority until the Postgres lands")

    env_names = sorted(e["name"] for e in A.main_container(A.deployment(docs))["env"])
    assert env_names == ["LITELLM_LOCAL_MODEL_COST_MAP", "LITELLM_MASTER_KEY",
                         "LITELLM_SALT_KEY", "NO_DOCS", "NO_OPENAPI"], (
        f"container env is {env_names} — post-mint the shipped five: salt arrives WITH the "
        "key (D31 immutability), DATABASE_URL stays PARKED until T2 (v1.113.0 "
        "proxy_server.py:1905-1915)")

    vals_text = (A.CHART_DIR / "values.yaml").read_text()
    assert re.search(r"^[ \t]+LITELLM_SALT_KEY:", vals_text, re.M), (
        "the salt env leg is not shipped-UNCOMMENTED — post-mint (D34) the pod must "
        "consume LITELLM_SALT_KEY from the Secret")
    assert "# DATABASE_URL:" in vals_text, (
        "the commented DATABASE_URL env leg vanished — the T2 owner leg needs it "
        "shipped in place (the parked-state law)")
    assert not re.search(r"^[ \t]+DATABASE_URL:", vals_text, re.M), (
        "DATABASE_URL env UNCOMMENTED — a bare DSN env opens a Prisma connection at "
        "boot regardless of store_model_in_db; T2 only (values.yaml:29-34 law)")

    bw = A.chart_values().get("bitwardenIds") or {}
    assert set(bw) == {"litellm", "litellm_salt_key", "litellm_database_url"} and all(
        v == "OVERRIDE_VIA_CUSTOM_VALUES" for v in bw.values()), (
        f"bitwardenIds is {bw!r} — the chart half stays the three-way placeholder set "
        "even post-mint (UUIDs are custom-values property, D27)")

    UUID_RE = re.compile(r"^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$")

    def leg_grades(cv_text: str) -> list[str]:
        """Pure grader over the custom-values text: key+salt uncommented with
        UUID shape, database_url still commented. Same code real and plants
        run (testlib falsifier law)."""
        errs = []
        for key in ("litellm", "litellm_salt_key"):
            m = re.search(rf"^[ \t]*{key}: (.+)$", cv_text, re.M)
            if not m:
                errs.append(f"{key}: no UNCOMMENTED line (post-mint D34 both-UUID truth)")
            elif not UUID_RE.match(m.group(1).strip()):
                errs.append(f"{key}: value {m.group(1).strip()!r} is not item-UUID shaped")
        if not re.search(r"^[ \t]*#[ \t]*litellm_database_url:", cv_text, re.M):
            errs.append("litellm_database_url lost its COMMENTED pending line (T2 park)")
        if re.search(r"^[ \t]*litellm_database_url: \S", cv_text, re.M):
            errs.append("litellm_database_url uncommented — no DSN item is minted pre-T2")
        return errs

    cv_path = A.REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml"
    cv_text = cv_path.read_text()
    assert not leg_grades(cv_text), f"custom-values post-mint posture broken: {leg_grades(cv_text)}"
    # Teeth (in-memory, same grader): a re-commented salt line reddens, and a
    # placeholder-not-UUID value reddens.
    recommented = re.sub(r"^([ \t]*)(litellm_salt_key: )", r"\1# \2", cv_text, count=1, flags=re.M)
    assert leg_grades(recommented), "teeth: a re-commented salt line would still PASS the leg"
    placeholder = re.sub(r"^[ \t]*litellm: [0-9a-fA-F-]+$", "        litellm: OVERRIDE_VIA_CUSTOM_VALUES",
                         cv_text, count=1, flags=re.M)
    assert leg_grades(placeholder), "teeth: an un-substituted placeholder value would still PASS"

    # D24 both-homes truth (D34 delivery lane): the per-app twin in the gpu
    # appset values carries the SAME two UUIDs and NOTHING for the DSN.
    import yaml as _yaml
    gpu_vals = _yaml.safe_load((A.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml").read_text())
    twin = ((gpu_vals.get("litellm") or {}).get("bitwardenIds")) or {}
    top_ids = (_yaml.safe_load(cv_text).get("bitwardenIds")) or {}
    assert twin == {k: top_ids[k] for k in ("litellm", "litellm_salt_key")}, (
        f"per-app twin {twin!r} != the top-level pair { {k: top_ids.get(k) for k in ('litellm', 'litellm_salt_key')}!r } "
        "— the D24 1:1 law: the appset-charts lane merges ONLY this block into the release")
    assert "litellm_database_url" not in twin, (
        "the per-app twin carries a database_url leg — the DSN stays chart-parked until T2")
