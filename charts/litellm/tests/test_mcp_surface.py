# cf-179 AM-16 (DECISIONS D31, owner rulings 2026-12-10, test-lane authored) —
# the MCP Gateway config surface (89ae5dd4f) and the Postgres PREP package
# (2dcbd77a1). The router's built-in MCP gateway loads config.yaml's top-level
# mcp_servers: MAP (proxy_server.py v1.113.0 :7626 load_servers_from_config,
# unconditional on store_model_in_db).
# Three boot/leak laws the ConfigMap merge must survive every render:
#   NO-HYPHEN — validate_mcp_server_name rejects the MCP_TOOL_PREFIX_SEPARATOR
#     '-' at load (mcp_server/utils.py:549-568, the docs' own internal-db
#     example; values.yaml:69-72 carries the shipped law comment) — every seed
#     name is underscored BY LAW, not taste.
#   CREDENTIAL-FREE — all six seeds are auth_type: none, the same posture the
#     OpenCode clients of these endpoints carry (D31); any key/token/secret-
#     bearing key inside the map is the leak class this leg refuses loudly.
#   EMPTY-GATE — templates/configmap-ai-router.yaml merges with
#     deepCopy + `with .Values.mcpServers`, so an empty/null override renders
#     NO mcp_servers key at all, never an empty one (configmap template
#     :16-19).
# Task B rode three eras: PREP (2dcbd77a1) -> mint (68043c71e/D34, AM-19) ->
# the D38+D39 wave (7b3fff9c0 CNPG gpu-pg-litellm + c390367d4 DB flip +
# ef2fcf486 native OIDC, AM-22). The root database.enabled gate (chart default
# FALSE, gpu seat TRUE) now owns the whole DB leg: composed DSN, the
# litellm_pg password, and the general_settings.store_model_in_db flip land
# together (the D31 DATABASE_URL-at-boot law is what the gate structurally
# honours — no DSN renders without the live CR beside it). The retired
# litellm_database_url slot is gone; the SSO client is the litellm_sso LOGIN
# item (username = client id, password = secret) with the realm endpoints +
# PROXY_BASE_URL composed parent-side under the Secret's mergePolicy: Merge.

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
                        "values.yaml:69-72): boot refuses the whole config")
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
    """Leg 6, re-pinned at AM-22 for the D38+D39 wave (7b3fff9c0 CNPG rail,
    c390367d4 DB flip, ef2fcf486 native OIDC): the chart DEFAULT stays the
    honest gate-off posture (database.enabled false -> no pg_password leg, no
    composed DSN, store_model_in_db false); the gate-on SEAT truths are graded
    with an explicit overlay. Gate-off ES direct legs: MASTER + SALT +
    GENERIC_CLIENT_ID (the litellm_sso item's USERNAME) + GENERIC_CLIENT_SECRET
    (its password) — the AM-18 grammar throughout. The SSO endpoint rows +
    PROXY_BASE_URL compose in the Secret template under mergePolicy Merge (the
    template ADDS rows; the direct legs survive); the pod env is the shipped
    twelve rows (D40 grew the nine with the three GENERIC_ROLE_MAPPINGS_*
    rows, 9e85f9f06) + envFrom; the D31-era commented '# DATABASE_URL:' env
    row is
    RETIRED (D38 composes the DSN from the litellm_pg password under the
    gate). custom-values carries FOUR uncommented pairwise-DISTINCT item UUIDs
    at both D24 homes; the litellm_database_url slot is retired with a dated
    comment. The function name predates two eras; the graded truth is the
    shipped one."""
    docs = A.render_docs()
    es = A.one_kind(docs, "ExternalSecret", "D31")
    assert es["metadata"]["name"] == "litellm"
    data = es["spec"]["data"]
    secret_keys = [d["secretKey"] for d in data]
    assert secret_keys == ["LITELLM_MASTER_KEY", "LITELLM_SALT_KEY",
                           "GENERIC_CLIENT_ID", "GENERIC_CLIENT_SECRET"], (
        f"gate-off ES data legs are {secret_keys} — the chart default ships the four direct LOGIN "
        "legs; the pg_password leg rides the database.enabled gate and the DSN composes under it (D38)")
    want_prop = {"LITELLM_MASTER_KEY": "password", "LITELLM_SALT_KEY": "password",
                 "GENERIC_CLIENT_ID": "username", "GENERIC_CLIENT_SECRET": "password"}
    for d in data:
        rr = d["remoteRef"]
        assert rr["key"] == "test-uuid" and rr["property"] == want_prop[d["secretKey"]], (
            f"{d['secretKey']} leg is {rr} — own LOGIN item, property {want_prop[d['secretKey']]!r} "
            "(AM-18 grammar; the client id rides the item's username field, D39)")
    t = es["spec"]["target"]
    tmpl = t.get("template") or {}
    assert tmpl.get("mergePolicy") == "Merge", (
        f"target.template mergePolicy is {tmpl.get('mergePolicy')!r}, want Merge — Replace would "
        "delete the direct legs the template block does not itself own")
    trows = set((tmpl.get("data") or {}))
    assert trows == {"GENERIC_AUTHORIZATION_ENDPOINT", "GENERIC_TOKEN_ENDPOINT",
                     "GENERIC_USERINFO_ENDPOINT", "PROXY_BASE_URL"}, (
        f"gate-off composed rows are {sorted(trows)} — the three realm endpoints + the single "
        "UI origin (D39: ai-router owns the session cookie; the alias keeps serving the API)")
    assert (tmpl.get("data") or {}).get("PROXY_BASE_URL") == "https://ai-router.spencerslab.com", (
        "PROXY_BASE_URL must pin the one session-cookie origin (D39 Valid-redirect law)")

    # Gate-on overlay (the SEAT posture, services/gpu litellm: block): the
    # fifth leg + the composed DSN row appear, nothing else changes shape.
    docs_on = A.render_docs(extra_sets=("database.enabled=true",))
    es_on = A.one_kind(docs_on, "ExternalSecret", "D38")
    legs_on = [d["secretKey"] for d in es_on["spec"]["data"]]
    assert legs_on == ["LITELLM_MASTER_KEY", "LITELLM_SALT_KEY", "GENERIC_CLIENT_ID",
                       "GENERIC_CLIENT_SECRET", "pg_password"], (
        f"gate-on ES legs are {legs_on} — the D38 pg_password leg (litellm_pg password) must ride "
        "the same gate as the composed DSN and the store_model_in_db flip")
    assert es_on["spec"]["data"][-1]["remoteRef"]["property"] == "password", \
        "the pg_password leg must read the litellm_pg item's password"
    dsn = ((es_on["spec"]["target"].get("template") or {}).get("data") or {}).get("DATABASE_URL", "")
    assert "postgresql://litellm:" in dsn and \
        "gpu-pg-litellm-rw.default.svc.cluster.local:5432/litellm" in dsn, (
        f"composed DATABASE_URL is {dsn!r} — must address the CNPG rw Service with the "
        "pg_password part VERBATIM (D38: URL-safe mint law, user = initdb owner literal)")
    cfg_on = A.rendered_config(extra_sets=("database.enabled=true",))
    assert cfg_on["general_settings"]["store_model_in_db"] is True, (
        "gate-on store_model_in_db is not true — the ConfigMap template's parent-side override "
        "(the D36 general_settings-only read) regressed")

    cfg = A.rendered_config()
    assert cfg["general_settings"]["store_model_in_db"] is False, (
        "gate-off DEFAULT general_settings.store_model_in_db is not false — a standalone chart "
        "render must stay fully DB-less (D38 gate default)")
    assert "store_model_in_db" not in (cfg.get("litellm_settings") or {}), (
        "litellm_settings carries store_model_in_db again — the D36 landmine's inert copy")

    ctr = A.main_container(A.deployment(docs))
    env_rows = {e["name"]: e.get("value") for e in ctr["env"]}
    assert sorted(env_rows) == ["GENERIC_CLIENT_ID", "GENERIC_CLIENT_SECRET",
                                "GENERIC_ROLE_MAPPINGS_DEFAULT_ROLE",
                                "GENERIC_ROLE_MAPPINGS_GROUP_CLAIM",
                                "GENERIC_ROLE_MAPPINGS_ROLES", "GENERIC_SCOPE",
                                "GENERIC_USER_ID_ATTRIBUTE", "LITELLM_LOCAL_MODEL_COST_MAP",
                                "LITELLM_MASTER_KEY", "LITELLM_SALT_KEY", "NO_DOCS", "NO_OPENAPI"], (
        f"container env rows are {sorted(env_rows)} — the shipped twelve (D40 grew the nine: the "
        "three GENERIC_ROLE_MAPPINGS_* rows); the composed rows (DSN + SSO endpoints + "
        "PROXY_BASE_URL) arrive via envFrom, not rows (D38/D39 parent-side compose)")
    assert ctr.get("envFrom") == [{"secretRef": {"name": "litellm"}}], (
        f"envFrom is {ctr.get('envFrom')} — must be the litellm Secret envFrom carrying the "
        "composed rows (an explicit row still wins on collision, the shipped values note)")

    # D40 group-claim mapping (9e85f9f06): env rows are the role AUTHORITY —
    # a valid claim rewrites the DB user role at EVERY login (RESEARCH-SSO
    # §9.1; manual promotions of mapped users die on the next sign-in), so
    # the exact strings below are owner-grammar, not taste: the roles dict
    # parses via ast.literal_eval and every group value must BYTE-MATCH the
    # realm groups (flat names, Full-group-path OFF), the claim rides the
    # ACCESS TOKEN (Keycloak UserInfo carries no groups, §9.2), and no-match
    # users land on DEFAULT_ROLE. Teeth plant the two drift classes.
    def grade_mapping(rows: dict) -> list[str]:
        import ast
        errs = []
        raw = rows.get("GENERIC_ROLE_MAPPINGS_ROLES")
        want = {"proxy_admin": ["litellm-admins"], "internal_user": ["litellm-user"]}
        try:
            got = ast.literal_eval(raw)
        except Exception as ex:
            got = None
            errs.append(f"ROLES row does not literal_eval ({ex!r}) — LiteLLM parses it with "
                        "ast.literal_eval; an unparseable string drops the whole mapping (§9.2)")
        if got is not None and got != want:
            errs.append(f"ROLES mapping is {got!r}, want {want!r} — group values must BYTE-MATCH "
                        "the realm groups (litellm-admins / litellm-user, flat names, D40)")
        if rows.get("GENERIC_ROLE_MAPPINGS_GROUP_CLAIM") != "groups":
            errs.append(f"GROUP_CLAIM is {rows.get('GENERIC_ROLE_MAPPINGS_GROUP_CLAIM')!r}, want "
                        "'groups' — the Keycloak Group-Membership mapper emits exactly this claim "
                        "on the ACCESS TOKEN (D40 access-token law)")
        if rows.get("GENERIC_ROLE_MAPPINGS_DEFAULT_ROLE") != "internal_user":
            errs.append(f"DEFAULT_ROLE is {rows.get('GENERIC_ROLE_MAPPINGS_DEFAULT_ROLE')!r}, want "
                        "internal_user — no-match users get own-keys; the absent-rows fallback is "
                        "the DEPRECATED internal_user_viewer (§9.0 [S1:3001-3002])")
        return errs

    errs = grade_mapping(env_rows)
    assert not errs, f"D40 mapping drift: {errs}"
    # Teeth (in-memory, same grader): claim-name drift and role-name mismatch.
    drift = dict(env_rows, GENERIC_ROLE_MAPPINGS_GROUP_CLAIM="group_roles")
    assert any("GROUP_CLAIM" in e for e in grade_mapping(drift)), \
        "teeth: the planted claim-name drift would still PASS — the mapper/claim bond is ungraded"
    mismatch = dict(env_rows,
                    GENERIC_ROLE_MAPPINGS_ROLES='{"proxy_admin": ["litellm-admin"], "internal_user": ["litellm-user"]}')
    assert any("BYTE-MATCH" in e for e in grade_mapping(mismatch)), \
        "teeth: the planted realm-group mismatch would still PASS"

    vals_text = (A.CHART_DIR / "values.yaml").read_text()
    assert re.search(r"^[ \t]+LITELLM_SALT_KEY:", vals_text, re.M), (
        "the salt env leg is not shipped-UNCOMMENTED (D34)")
    assert "DATABASE_URL:" not in vals_text, (
        "a static DATABASE_URL env row is back (commented or live) — D38 RETIRED it; the DSN "
        "composes in the Secret template from the litellm_pg password under the gate")

    bw = A.chart_values().get("bitwardenIds") or {}
    assert set(bw) == {"litellm", "litellm_salt_key", "litellm_pg", "litellm_sso"} and all(
        v == "OVERRIDE_VIA_CUSTOM_VALUES" for v in bw.values()), (
        f"bitwardenIds is {bw!r} — the chart half is the FOUR-way placeholder set (the "
        "litellm_database_url slot retired with D38 compose-from-parts; UUIDs stay "
        "custom-values property, D27)")

    UUID_RE = re.compile(r"^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$")
    FOUR = ("litellm", "litellm_salt_key", "litellm_pg", "litellm_sso")

    def leg_grades(cv_text: str) -> list[str]:
        """Pure grader over the custom-values text (AM-22 four-item posture):
        all FOUR keys uncommented, UUID-shaped, PAIRWISE DISTINCT (MV7's
        distinctness widened to the era: a twin paste renders two consumers off
        one LOGIN item — boot-legal, functionally broken), and the retired
        litellm_database_url slot survives only as dated comment history. Same
        code real and plants run (testlib falsifier law)."""
        errs = []
        vals = {}
        for key in FOUR:
            m = re.search(rf"^[ \t]*{key}: (.+)$", cv_text, re.M)
            if not m:
                errs.append(f"{key}: no UNCOMMENTED line (D38/D39 four-live-item truth)")
            elif not UUID_RE.match(m.group(1).strip()):
                errs.append(f"{key}: value {m.group(1).strip()!r} is not item-UUID shaped")
            else:
                vals[key] = m.group(1).strip()
        if len(set(vals.values())) != len(vals):
            errs.append("two bitwardenIds share an item id — the era mints SEPARATE LOGIN items "
                        "per secret (D31/D34 law, MINOR-R5-1 widened to the four at AM-22)")
        if re.search(r"^[ \t]*litellm_database_url: \S", cv_text, re.M):
            errs.append("litellm_database_url uncommented — the whole-DSN slot was RETIRED by "
                        "D38 (compose-from-parts); a re-added leg resurrects a parked landmine")
        if not re.search(r"^[ \t]*#.*litellm_database_url", cv_text, re.M):
            errs.append("the litellm_database_url retirement lost its dated comment — the "
                        "compose-from-parts law needs its provenance trail (AM-22)")
        return errs

    cv_text = (A.REPO_ROOT / "custom-values" / "gpu" / "prod-values.yaml").read_text()
    errs = leg_grades(cv_text)
    assert not errs, f"custom-values four-item posture broken: {errs}"
    # Teeth (in-memory, same grader): re-comment, placeholder, twin-paste and
    # the retired-slot resurrection all must redden.
    recommented = re.sub(r"^([ \t]*)(litellm_sso: )", r"\1# \2", cv_text, count=1, flags=re.M)
    assert any("litellm_sso" in e for e in leg_grades(recommented)), \
        "teeth: a re-commented sso line would still PASS"
    placeholder = re.sub(r"^[ \t]*litellm: [0-9a-fA-F-]+$", "  litellm: OVERRIDE_VIA_CUSTOM_VALUES",
                         cv_text, count=1, flags=re.M)
    assert any("litellm:" in e for e in leg_grades(placeholder)), \
        "teeth: an un-substituted placeholder value would still PASS"
    salt_uuid = re.search(r"^[ \t]*litellm_salt_key: ([0-9a-fA-F-]+)$", cv_text, re.M).group(1)
    twinpaste = re.sub(r"^[ \t]*litellm: [0-9a-fA-F-]+$", f"  litellm: {salt_uuid}",
                       cv_text, count=1, flags=re.M)
    assert any("share an item id" in e for e in leg_grades(twinpaste)), \
        "teeth: the twin-pasted SAME-UUID plant would still PASS"
    pg_uuid = re.search(r"^[ \t]*litellm_pg: ([0-9a-fA-F-]+)$", cv_text, re.M).group(1)
    fake_dsn_uuid = "e" + pg_uuid[1:] if pg_uuid[0] != "e" else "f" + pg_uuid[1:]
    resurrected = re.sub(r"^[ \t]*(litellm_sso: [0-9a-fA-F-]+)$",
                         rf"\1\n  litellm_database_url: {fake_dsn_uuid}",
                         cv_text, count=1, flags=re.M)
    assert any("RETIRED" in e for e in leg_grades(resurrected)), \
        "teeth: a re-added litellm_database_url leg would still PASS the retirement law"

    # D24 both-homes truth (the D38/D39 delivery lane): the per-app twin in the
    # gpu appset values carries the SAME four UUIDs, NOTHING for the retired
    # slot, and the seat's database.enabled TRUE (CR + flip land together).
    import yaml as _yaml
    gpu_vals = _yaml.safe_load((A.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml").read_text())
    twin_block = gpu_vals.get("litellm") or {}
    twin = twin_block.get("bitwardenIds") or {}
    top_ids = (_yaml.safe_load(cv_text).get("bitwardenIds")) or {}
    assert twin == {k: top_ids[k] for k in FOUR}, (
        f"per-app twin {twin!r} != the top-level four — the D24 1:1 law: appset-charts merges "
        "ONLY this block into the release")
    assert (twin_block.get("database") or {}).get("enabled") is True, (
        "the gpu SEAT does not ship database.enabled true — D38 ruled CR + flip land together")
    assert "litellm_database_url" not in twin, (
        "the per-app twin carries a database_url leg — the slot is retired (D38)")
