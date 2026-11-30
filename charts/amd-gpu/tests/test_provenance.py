# charts/amd-gpu provenance contract — RE-AUTHORED for the C08 T-A conversion:
# the D19 vendored-fork story (fork point 0.22.0, tag amd-gpu-helm-0.22.0,
# index digest, refresh policy) becomes the D23 FIRST-PARTY note — the chart
# is repo-owned, the app-template 5.0.1 dep is its only upstream, and the
# moved facts are line-for-line traceable (§R7-Q5). The blob-identity legs
# die with the vendored files, honestly: a first-party chart has no fork
# point to record, and the refresh debt the governance line carried no longer
# exists (renovate tracks the app-template dep; PR #122 staleness became
# irrelevant the day the templates went away).
#
# Red state at handoff (designed-red until C08): Chart.yaml dependency floor,
# Chart.lock + vendored tgz, .helmignore, the first-party header tokens and
# the vendored-text ABSENT arms all fail on today's vendored files; the
# renovate/docker-pin, digest-ledger, strategy-arg and ledger-block arms are
# PARITY witnesses — the conversion moves them (files change; facts don't).
#
# Pure file reads — no helm, no skip. Window joins use the flattened replay
# form (§12 law), compiled for Python 3.14 flag position (§12.5 law).

from __future__ import annotations

import re

import yaml

import amd_gpu_testlib as A

CHART_DIR = A.CHART_DIR


# --- Chart.yaml floors (T-A) ------------------------------------------------


def test_chart_yaml_first_party_floors():
    meta = A.chart_meta()
    assert meta.get("name") == "amd-gpu", (
        f"C08 T-A: Chart.yaml name is {meta.get('name')!r}, want amd-gpu — the name now holds appset-"
        "derivation meaning (Application gpu-ai-amd-gpu), not the D19 template-hardcode pin"
    )
    assert str(meta.get("version")) == "1.0.0", (
        f"C08 T-A: Chart.yaml version is {meta.get('version')!r} — an EXISTING chart: the no-hand-bump law "
        "stands (release.yaml owns the next bump; conversion is not a bump)"
    )
    assert str(meta.get("appVersion")) == A.PLUGIN_TAG, (
        f"C08: appVersion {meta.get('appVersion')!r}, want {A.PLUGIN_TAG} (keeps its image-pairing meaning)"
    )
    deps = meta.get("dependencies") or []
    assert deps == [{"name": "app-template", "version": "5.0.1",
                     "repository": "https://bjw-s-labs.github.io/helm-charts/"}], (
        "C08 T-A: Chart.yaml must carry EXACTLY the app-template 5.0.1 dependency (mirror "
        f"charts/radiance — first-party idiom, zero parent loader); deps: {deps}"
    )


def test_chart_lock_and_vendored_tgz():
    """The FRICTION §12 fresh-tree law extends to this chart with C08: the
    lock is the committed artifact, the tgz gitignored, and every render run
    follows `helm dependency update charts/amd-gpu`."""
    lock = CHART_DIR / "Chart.lock"
    assert lock.is_file(), "C08 T-A: charts/amd-gpu/Chart.lock missing (helm dependency update output, committed)"
    deps = yaml.safe_load(lock.read_text()).get("dependencies", [])
    assert len(deps) == 1 and deps[0].get("name") == "app-template" and str(deps[0].get("version")) == "5.0.1", (
        f"C08 T-A: Chart.lock must pin EXACTLY app-template 5.0.1, got {deps}"
    )
    assert list(CHART_DIR.glob("charts/app-template-5.0.1.tgz")), (
        "C08 T-A: the vendored charts/app-template-5.0.1.tgz is missing (run helm dependency update "
        "charts/amd-gpu before rendering — the fresh-tree trap, FRICTION §12)"
    )


def test_helmignore_present():
    """Repo standard (coder/llama-swap/radiance carry one); the two
    external-chart-era files didn't — C08 T-A adds it."""
    assert (CHART_DIR / ".helmignore").is_file(), "C08 T-A: charts/amd-gpu/.helmignore missing"


# --- the first-party header (D23 replaces D19) --------------------------------


def test_header_first_party_note_and_moved_facts():
    """The governance header rewrite is line-for-line traceable: the args
    trio / -v=5 law → values.yaml comment; the RBAC fact → "labeller-gated,
    renders NOTHING today; when the labeller returns, app-template
    serviceAccount/rbac.roles/rbac.bindings are the expression (§R7-Q5)";
    the name strain + one-sync swap pointer. Asserted across Chart.yaml +
    values.yaml header comments (where dev lands the prose is its choice;
    the TOKENS are the contract)."""
    blob = A.chart_meta_text() + "\n" + A.chart_values_text()
    flat = " ".join(blob.split())
    assert re.search(r"(?i)first[- ]party", flat), (
        "C08/D23: no first-party provenance note — the D19 vendored story must be replaced, not deleted silently"
    )
    for token, why in (
        ("serviceAccount", "the future-labeller RBAC route (§R7-Q5 expression keys)"),
        ("rbac", "the same — roles/bindings named as the expression"),
        ("R7", "the §R7-Q5 citation the T-A header mandates"),
        ("v=5", "the -v=5 runbook-log law, moved to the values comment"),
    ):
        assert token in flat, f"C08 T-A header: the moved-fact token {token!r} ({why}) is absent ticket-side"
    low = flat.lower()
    assert "nothing today" in low or "renders nothing" in low, (
        "C08 §R7-Q5: the RBAC zero-ship fact ('renders NOTHING today') is not recorded where the reader looks"
    )


def test_header_vendored_fork_text_absent():
    """The flip side of the rewrite: the refresh-debt prose DIES with the
    vendored files (D23). A stale 're-copy on upstream ≥0.23' instruction in
    a first-party chart is a lie the next contributor would obey."""
    text = A.chart_meta_text()
    low = text.lower()
    for dead in ("vendored", "vendor", "fork", "refresh", "0.22.0", "amd-gpu-helm", "791ada88", "pr #122"):
        assert dead not in low, (
            f"C08/D23: Chart.yaml header still carries the vendored-fork token {dead!r} — "
            "the fork/refresh-policy story must be GONE from the governance header (history lives in DECISIONS)"
        )


# --- values: the moved ship facts (parity witnesses) ---------------------------


def test_image_tag_renovate_pin_parses():
    """D19's pin migration FINALIZED here: the docker datasource comment sits
    above the tag wherever the app-template image block moved it (flattened
    window join, §12 law — the established replay form)."""
    lines = A.chart_values_text().splitlines()
    tag_idx = [i for i, ln in enumerate(lines)
               if re.match(r"^\s*tag:\s*[\"']?1\.31\.0\.12[\"']?\s*(#.*)?$", ln)]
    assert tag_idx, (
        f"C08: values.yaml carries no image tag line 1.31.0.12 — the pin the product naming ships on "
        "(§R6-Q2) must survive the rewrite inside the app-template image block"
    )
    window = " ".join(ln for i in tag_idx for ln in lines[max(0, i - 6):i + 1])
    assert re.search(
        r"#\s*renovate:\s*datasource=docker\s+depName=docker\.io/rocm/k8s-device-plugin", window
    ), (
        f"C08 AC6/D23: no `# renovate: datasource=docker depName=docker.io/rocm/k8s-device-plugin` "
        f"above the tag (window: {window[:200]!r}) — the pin moved out of services/ with C07 and "
        "must move WITH the values rewrite, not be rewritten away"
    )


def test_digest_ledger_moved_and_labeled():
    """D2 posture unchanged: tag + 64-hex amd64 manifest digest in a COMMENT,
    no digest field (the render leg asserts the field's absence)."""
    text = A.chart_values_text()
    digests = re.findall(r"sha256:[0-9a-f]{64}", text)
    assert digests, "C08: values.yaml lost the full 64-hex digest ledger through the rewrite (D2 posture holds)"
    assert any(d.startswith(A.PLUGIN_AMD64_DIGEST_PREFIX) for d in digests), (
        f"C08: no digest starting with {A.PLUGIN_AMD64_DIGEST_PREFIX} — the 6437c74f… ledger must move VERBATIM (D23)"
    )
    flat = " ".join(text.split())
    assert re.search(r"(?i)(amd64|image[- ]?manifest)", flat), (
        "C08: the digest comment lost its which-is-which label through the move"
    )


def test_strategy_arg_is_plain_and_plumbing_dead():
    """The dp.extraArgs plumbing dies with the vendored values (D23): the
    strategy must be a literal arg token in the app-template subtree — not a
    splice key (per-cluster override = the service-block law)."""
    text = A.chart_values_text()
    assert A.STRATEGY_FLAG in text, (
        f"C08 T-A: {A.STRATEGY_FLAG!r} absent from values.yaml — the product strategy must be an explicit arg now"
    )
    assert not re.search(r"^\s*extraArgs\s*:", text, re.M), (
        "C08 T-A/D23: an extraArgs plumbing key survived the rewrite — the hook belongs to the deleted templates "
        "(the dp.* namespace dies; service-block overrides carry any future per-cluster change)"
    )


def test_c09_why_comment_rewrites_the_misreading():
    """AC2 (C09): the 105-block comment must tell the TRUE command story at
    the values key — the image ships NO ENTRYPOINT; its CMD = binary + the
    flag trio (so the old 'CMD trio restated in full' sentence encoded a
    misreading — its binary half was silently dropped); declaring args alone
    REPLACES CMD, hence the explicit command. Citations (registry + the tag
    Dockerfile), the never-live-provenance sentence (the bug born in the C07
    vendored args hook; gpu-ai ran the EXTERNAL chart until C08 landed the
    shape), and the surviving verbatim lines (-v=5 law, strategy-plain).
    Designed-RED until dev rewrites the block."""
    text = A.chart_values_text()
    flat = " ".join(text.split())
    low = flat.lower()
    assert re.search(r"(?i)no[ \t]+entrypoint|without[ \t]+an?[ \t]+entrypoint|entrypoint[ \t]*[:=]?[ \t]*(absent|none)", flat), (
        "C09 AC2: the values comment never states the ENTRYPOINT-absence fact — the reader "
        "must learn why command is mandatory HERE"
    )
    assert "/root/k8s-device-plugin" in text, "C09 AC2: the absolute binary path is not named at the key"
    assert re.search(r"(?i)cmd[^.\n]{0,120}binary|binary[^.\n]{0,120}cmd", flat), (
        "C09 AC2: the CMD-carries-the-binary correction (CMD = binary + trio) is missing"
    )
    for cite in ("Dockerfile", "v1.31.0.12"):
        assert cite in flat, f"C09 AC2: the {cite} citation the fix derives from is absent"
    assert re.search(r"(?i)(registry|image-config|image config)", flat), (
        "C09 AC2: no pointer to the registry image-config authority (tests/evidence/"
        "image-config-1.31.0.12.json — the command-parity authority, NOT the pre-c08 oracle)"
    )
    assert re.search(r"(?i)never (been )?(live|test)|never live-tested|not live-tested|external chart[^.\n]{0,160}", flat), (
        "C09 AC2: the never-live-provenance sentence (how the defect survived parity) is missing"
    )
    assert "trio restated in full" not in low, (
        "C09 AC2: the historical MISREADING sentence ('CMD trio restated in full') survived — "
        "the block must be rewritten, not appended to"
    )
    for survive in ("-v=5", "-resource_naming_strategy=product"):
        assert survive in text, f"C09 AC2: the verbatim-survival line for {survive!r} was lost"


def test_accepted_gaps_and_off_pairs_documented():
    """The conversion's documented concessions, each a comment where the
    values live: the updateStrategy gap (k8s default == today), the would-be
    nodeSelector pair recorded not shipped."""
    text = " ".join(A.chart_values_text().split())
    assert re.search(r"(?i)updateStrategy|update strategy", text) and re.search(r"(?i)default", text), (
        "C08 T-A: the accepted updateStrategy gap (app-template renders none; k8s default equals today's "
        "RollingUpdate/maxUnavailable 1) is not recorded in the values comment"
    )
    assert "feature.node.kubernetes.io/pci-0300_1002.present" in text and "amd64" in text, (
        "C08 T-A: the would-be nodeSelector pair must be recorded as a COMMENT (gated-off state preserved; "
        "the today's-values 89-91 fact carries)"
    )


def test_expected_names_ledger_block_survives():
    """AC3 (amendment): the ledger survives in charts/amd-gpu/values.yaml in
    the n4/testlib-readable form with the RULED names — 7551/C0 -> the
    R9700_POOL_NAME constant (patched-table provenance), 1586 -> the APU
    constant (carried-rows note), same-line row form, the fallback-trap word,
    AND the image-IDs-path WATCH line (mount-stops-applying ⇒ baked name
    returns ⇒ claim Pending; runbook receipts (a)-(c) catch it)."""
    text = A.chart_values_text()
    flat = " ".join(text.split())
    for device, revision, name in A.EXPECTED_NAME_LEDGER:
        if revision:
            ok = any((device in ln and revision in ln and name in ln) for ln in text.splitlines())
            assert ok or (device in flat and name in flat), (
                f"C08 AC3: the ledger row ({device},{revision}) -> {name} no longer parses from the same-line "
                "comment form the n4/testlib anchors read — the block may MOVE, the anchors may not die"
            )
        else:
            assert device in flat and name in flat, f"C08 AC3: ledger lost the {device} -> {name} pairing"
    assert f"amd.com/{A.R9700_POOL_NAME}" in text and f"amd.com/{A.APU_POOL_NAME}" in text, (
        "C08 AC3: the full amd.com/-prefixed names must appear verbatim (C02's cross-chart identity needle reads them here)"
    )
    assert re.search(r"(?i)fallback", text), "C08 AC3: the fallback trap left the ledger with the rewrite"
    low = text.lower()
    assert "watch" in low and re.search(r"(?i)(ids[ _-]?path|loadproductindex|mount)", low), (
        "C08 AC3(amendment): the WATCH line is missing — if the image moves its IDs lookup path the mount "
        "silently stops applying, the BAKED name returns, and radiance's claim goes Pending-forever; "
        "the ledger is where the next reader learns it (runbook receipts a-c catch it)"
    )
    assert re.search(r"(?i)superseded", low) or re.search(r"(?i)patched", low), (
        "C08/D24: the ledger never marks provenance (patched-table now; the baked-table name is superseded-by-mount)"
    )


# --- T-B leg (ii): table content parity vs the fetched authority -----------------


def _shipped_table_text() -> str:
    vals = A.chart_values()
    cms = ((vals.get("app-template") or {}).get("configMaps") or {})
    assert "amdgpu-ids" in cms, (
        "C08 T-B(ii): app-template.configMaps.amdgpu-ids missing — the patched table is not "
        f"in the values (keys: {sorted(cms)})"
    )
    data = (cms["amdgpu-ids"].get("data") or {})
    assert A.IDS_TABLE_KEY in data, (
        f"C08 T-B(ii): configMaps.amdgpu-ids.data lacks the {A.IDS_TABLE_KEY!r} key (keys: {sorted(data)})"
    )
    return data[A.IDS_TABLE_KEY]


def _row_fields(ln: str) -> tuple[str, str, str]:
    parts = ln.rstrip("\n").split(",")
    dev = parts[0].strip()
    rev = parts[1].strip() if len(parts) > 1 else ""
    prod = ",".join(parts[2:]).strip() if len(parts) > 2 else ""
    return dev, rev, prod


def _is_data_row(ln: str) -> bool:
    if ln.startswith("#") or not ln.strip():
        return False
    dev = ln.split(",")[0].strip()
    return len(dev) == 4 and all(c in "0123456789abcdefABCDEF" for c in dev)


def test_table_rows_match_the_fetched_authority():
    """AC7/T-B(ii), the grave-case enforcement: EVERY 1586 row of the fetched
    v1.31.0.12 baked table byte-equal (dropping any of them silently drops
    that SKU to bare amd.com/gpu — the C1/C3/C6/D1 rows carry the LIVE gpu-ai
    overlay consumer's pool, D21/B1: llama-swap would be Pending-forever on
    its next restart). Header/version lines present per the format; the 7551
    side is exactly the renamed C0 row; no other-device rows smuggled."""
    head_a, ver_a, rows_a = A.table_authority()
    a_1586 = sorted(ln for ln in rows_a if ln.split(",")[0].strip() == "1586")
    a_1586_revs = {_row_fields(ln)[1] for ln in a_1586}
    assert {"C1", "C3", "C6", "D1"} <= a_1586_revs, (
        f"C08 fixture drift: the authority lacks the 8060S revisions (have {sorted(a_1586_revs)})"
    )

    table = _shipped_table_text()
    lines = table.splitlines(keepends=True)
    assert any(ln.startswith("# List of AMDGPU IDs") for ln in lines), (
        "C08 AC7: the shipped table lacks the format header — LoadProductIndex/the table tooling "
        "parse against it (the fetched authority's header block is the model)"
    )
    data_rows = [ln for ln in lines if _is_data_row(ln)]
    s_1586 = sorted(ln for ln in data_rows if ln.split(",")[0].strip() == "1586")
    assert s_1586 == a_1586, (
        "C08 AC7/T-B THE APU-ROWS-MUST-CARRY LAW: the shipped 1586 rows diverge from the fetched "
        f"baked authority — dropped: {sorted(set(a_1586) - set(s_1586))}, added: "
        f"{sorted(set(s_1586) - set(a_1586))}, altered: {sorted((set(a_1586) & set(s_1586)) ^ set(a_1586) ^ set(s_1586))[:2]}. "
        "Every 1586 revision copies VERBATIM (byte-equal, tabs included); the C1/C3/C6/D1 rows "
        "derive the LIVE overlay pool — a drop strands gpu-ai llama-swap."
    )
    rows_7551 = [ln for ln in data_rows if ln.split(",")[0].strip() == "7551"]
    assert len(rows_7551) == 1, (
        f"C08 AC7: the 7551 side is {len(rows_7551)} rows, want exactly the ONE renamed C0 row "
        "(the R9700S/R9600D siblings are not this node's hardware — minimality)"
    )
    dev, rev, prod = _row_fields(rows_7551[0])
    assert (dev, rev) == ("7551", "C0"), f"C08 AC7: the 7551 row is {rows_7551[0]!r}, want device 7551 revision C0"
    assert prod == A.R9700_PRODUCT_STRING, (
        f"C08 AC7/T-B: the 7551/C0 product string is {prod!r}, want EXACTLY {A.R9700_PRODUCT_STRING!r} "
        "— the sanitizer-traced value the ruling picked"
    )
    assert A.sanitize_product(prod) == A.R9700_POOL_NAME, (
        f"C08/D24: sanitize({prod!r}) = {A.sanitize_product(prod)!r}, want {A.R9700_POOL_NAME!r} — "
        "the derivation (§R7-Q2) is the mechanism; a marketing string that sanitizes elsewhere is a silent rename"
    )
    assert A.sanitize_product("AMD Radeon AI PRO R9700") == A.HISTORICAL_R9700_POOL_NAME, (
        "C08: the sanitizer port no longer reproduces the pre-C08 baked name from the baked marketing "
        "string — the port that pins THIS lane's derivation rotted (fixture-trust leg)"
    )
    # cf-161 C04 co-move (dated): the node grows its THIRD card (7448 W7900,
    # Q5 ruling), so the minimal-device set widens by exactly that one device
    # — the law itself is unchanged: any device beyond the node's cards is a
    # smuggled row. Landing this before dev keeps the sanctioned 7448 row
    # from false-reddening the minimality guard it joins.
    smuggled = [ln.rstrip() for ln in data_rows
                if ln.split(",")[0].strip() not in ("7551", "1586", A.W7900_DEVICE)]
    assert not smuggled, (
        f"C08 AC7 minimality: rows beyond the node's cards are in the table: {smuggled} — every absent "
        "pair falls to bare amd.com/gpu (fallback trap) and a wide table is a maintenance surface, not a safety margin"
    )


def test_minimality_note_and_no_impossible_literal():
    """D24/T-B: the table is minimal BY DOCUMENTATION (values comment beside the
    data): absent pairs fall to bare amd.com/gpu (the C06 step-0 gate-(a)
    decision tree), the node is bounded by two cards, TP2 needs re-verification
    (rides the TP2 doc's law, T-E). And the unreachable string — amd.com/ +
    the product without the code-constant 'gpu-' prefix — must appear NOWHERE
    as anything claim-shaped (the literal is a code impossibility, §R7-Q1)."""
    text = A.chart_values_text()
    flat = " ".join(text.lower().split())
    assert "minimal" in flat and ("fallback" in flat or "bare" in flat), (
        "C08 T-B: the minimality note (patched table = the node's two cards; absent pairs "
        "take the already-shipped bare-fallback path) is not recorded beside the data"
    )
    impossible = "amd.com/" + "r9700-1"   # assembled: the rejected string, never present
    assert impossible not in text, (
        f"C08/D24: {impossible!r} shipped — the plugin's code constants make it UNREACHABLE; "
        "only the gpu-prefixed pool exists (the retired tier's -1 suffix carried no scheduling meaning)"
    )


# --- cf-161 C04: the W7900 row joins the patched table (Q5 compute-and-go) ---------


def test_c04_w7900_row_joins_the_patched_table():
    """cf-161 C04 Tests bullet 1 / AC1 (Q5 ruling 2026-11-30, compute-and-go):
    the patched table grows EXACTLY ONE row for the node's third card —
    `7448,\\t00,\\tw7900` — and nothing else moves. Designed-RED at authoring:
    the row is C04-dev's byte (absent device row, never a skip). Falsifiable
    both ways: a 744A/744B sibling row (the never-guessed variants, RESEARCH
    §6 — refused by the smuggled-row arm beside this leg), a doubled 7448 row,
    a product string that sanitizes anywhere other than gpu-w7900, a dropped
    or altered 7551/C0 row or 1586 APU row, and a missing ledger COMMENT row
    (the same-line authority n4 and the radiance cross-chart identity leg
    read) each redden a named arm. The minimality and hot-reload (subPath)
    laws survive the addition via their own established legs, which must stay
    green as this row lands."""
    head_a, _ver_a, rows_a = A.table_authority()
    a_1586 = sorted(ln for ln in rows_a if ln.split(",")[0].strip() == "1586")

    table = _shipped_table_text()
    data_rows = [ln for ln in table.splitlines(keepends=True) if _is_data_row(ln)]

    rows_7448 = [ln for ln in data_rows if ln.split(",")[0].strip() == A.W7900_DEVICE]
    assert len(rows_7448) == 1, (
        f"cf-161 C04 AC1: the patched table carries {len(rows_7448)} rows for device "
        f"{A.W7900_DEVICE}, want exactly ONE — the Q5 ruling row ({A.W7900_DEVICE},"
        f"{A.W7900_REVISION} -> {A.W7900_PRODUCT_STRING}); 0 means the row has not landed "
        "(designed-red naming C04-dev), 2+ means a doubled card"
    )
    dev, rev, prod = _row_fields(rows_7448[0])
    assert (dev, rev, prod) == (A.W7900_DEVICE, A.W7900_REVISION, A.W7900_PRODUCT_STRING), (
        f"cf-161 C04 AC1: the 7448 row is {rows_7448[0].rstrip()!r}, want device "
        f"{A.W7900_DEVICE} revision {A.W7900_REVISION} product EXACTLY {A.W7900_PRODUCT_STRING!r} "
        "— the Q5 ruling token, never a guessed 744A/744B marketing string (RESEARCH §6)"
    )
    assert A.sanitize_product(prod) == A.W7900_POOL_NAME, (
        f"cf-161 C04: sanitize({prod!r}) = {A.sanitize_product(prod)!r}, want "
        f"{A.W7900_POOL_NAME!r} — the §R7-Q2 derivation is the mechanism; the advertised pool "
        "name is whatever the BINARY sanitizes, and the TP1 lanes claim exactly that string"
    )

    rows_7551 = [ln for ln in data_rows if ln.split(",")[0].strip() == "7551"]
    assert len(rows_7551) == 1 and _row_fields(rows_7551[0]) == ("7551", "C0", A.R9700_PRODUCT_STRING), (
        f"cf-161 C04 AC1: the 7551/C0 -> {A.R9700_PRODUCT_STRING!r} row moved or multiplied while "
        f"the W7900 row was added (have {rows_7551!r}) — the R9700 pool the three TP2 lanes claim "
        "derives from this exact row; C04 ADDS a card, it never reprices the existing ones"
    )
    s_1586 = sorted(ln for ln in data_rows if ln.split(",")[0].strip() == "1586")
    assert s_1586 == a_1586, (
        "cf-161 C04 AC1: the 1586 APU rows diverge from the fetched baked authority while the "
        f"table was edited — dropped: {sorted(set(a_1586) - set(s_1586))}, added: "
        f"{sorted(set(s_1586) - set(a_1586))}. Every 1586 row carries byte-equal (the APU pool's "
        "live consumer is the gpu-ai llama-swap overlay; a drop strands it Pending-forever)."
    )

    text = A.chart_values_text()
    ledger_rows = [ln.strip() for ln in text.splitlines()
                   if ln.lstrip().startswith("#") and A.W7900_DEVICE in ln and A.W7900_POOL_NAME in ln]
    assert ledger_rows, (
        f"cf-161 C04: no ledger COMMENT row mapping {A.W7900_DEVICE} (W7900) to {A.W7900_POOL_NAME} "
        "— the expected-names comment block is the single authority BOTH charts' suites read (n4 "
        "grammar: device, revision and pool token on the same line); the radiance cross-chart "
        "identity leg reads ledger['7448'] and has nothing to pair against until this row lands"
    )
    impossible_w = "amd.com/" + "w7900"   # assembled: the §R7-Q1 impossibility for the NEW pool too
    assert impossible_w not in text, (
        f"cf-161 C04: {impossible_w!r} shipped — same §R7-Q1 code-constant law as the r9700 arm: "
        "the plugin advertises only the gpu-prefixed pool, a bare-product claim is Pending-forever bait"
    )


# --- AC4: zero-stale sweep + new-name placement -----------------------------------


_SCAN_SCOPES = ("charts", "services", "tests", ".agents/notes")
_NEW_NAME_ALLOW = (
    "charts/amd-gpu/",              # table + ledger + comments (D24 home)
    "charts/radiance/",             # claim + comments + NOTES
    "charts/llama-swap/values.yaml",  # T-B comment-only carve site
    "charts/llama-swap/tests/",       # TEST-RECORD exemption (C08 dev round): the
    #                                   suites' TEST_SPEC ledger names the ruling
    #                                   string AS ITS SUBJECT, exactly like root
    #                                   tests/**; the stray guard stays sharp for
    #                                   every NON-test path under charts/.
    "services/gpu-ai/prod/values.yaml",  # T-B comment-only carve site; cf-160 C02
    #                                   ADJUDICATION (validation round 2): kept,
    #                                   not pruned. The scans are SUBSTRING-based
    #                                   (placement law, not claim-existence law)
    #                                   and C02 left this file as pure annotated
    #                                   pool-name history (D17 rationale + dated
    #                                   cf-160 pointers) — pruning the entry
    #                                   would red legitimate history and tempt
    #                                   deletions that break annotate-never-
    #                                   rewrite. Claim-existence is policed by
    #                                   the naming suite's gpu-ai multiset leg.
    "services/gpu/prod/values.yaml",     # cf-160 C02: the relocated lanes' claim
    #                                   home — the file the naming suite's
    #                                   transfer check moved the claims INTO.
    ".agents/notes/radiance-",      # the radiance-* notes, prefix-matched so a
    #                                   new note (the C06 roster doc included)
    #                                   needs no edit here (T-E sweep)
    "tests/",                       # bash suite constants + this test file's variables
)


def name_scope_violations(root):
    """The AC4 scan body — factored so the teeth probe below exercises the
    RED branch on a synthetic tree without touching the repo. Returns
    (old_hits, stray_hits) as rel-paths."""
    old = A.HISTORICAL_R9700_POOL_NAME
    new_pool = A.R9700_POOL_NAME
    old_hits, stray_hits = [], []
    for scope in _SCAN_SCOPES:
        base = root / scope
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if not path.is_file() or "__pycache__" in path.parts:
                continue
            rel = str(path.relative_to(root))
            if rel.endswith((".tgz", ".pyc", ".png", ".ico")):
                continue
            try:
                body = path.read_text(errors="ignore")
            except OSError:
                continue
            if old in body:
                old_hits.append(rel)
            if new_pool in body and not rel.startswith(_NEW_NAME_ALLOW):
                stray_hits.append(rel)
    return old_hits, stray_hits


def test_zero_stale_name_and_new_name_placement():
    """AC4 (amendment): the pre-C08 pool name survives in NO file under
    charts/ services/ tests/ .agents/notes/ (history lives in
    DECISIONS/plan/TEST_SPEC/RESEARCH/git — outside this scan); the new pool
    name appears ONLY in the allowed sites. This file names the old string by
    ASSEMBLY (HISTORICAL_R9700_POOL_NAME) so the scan cannot trip its own
    needle — the vllm_testlib LEGACY_REF precedent. C08 dev-round re-pin:
    the false-positive was the scan's OWN test records (the llama-swap
    TEST_SPEC §12.x ledgers legitimately name the ruling pool; root tests/**
    was already admitted) — admitted via the test-record exemption above,
    teeth re-proven by the synthetic-tree leg below."""
    old_hits, stray_hits = name_scope_violations(A.REPO_ROOT)
    assert not old_hits, (
        "C08 AC4 zero-stale: the pre-C08 pool name survives in current surfaces "
        f"{old_hits} — the D24 sweep (T-B dev side + T-E docs) must land them all; "
        "assembled-literal scans prove the needle itself stays clean"
    )
    assert not stray_hits, (
        f"C08 AC4 placement: the renamed pool string appears OUTSIDE its sanctioned sites: {stray_hits} "
        "(allowed: amd-gpu, radiance, the two comment-only carve files incl. llama-swap TEST-RECORDS, "
        "the notes docs, tests/; BOTH service values files since "
        "cf-160 C02 — gpu holds the claims, gpu-ai the annotated history)"
    )


def test_placement_guard_teeth_on_synthetic_tree(tmp_path):
    """The allow list must remain a PLACEMENT rule, not an always-pass: a
    synthetic tree with the new name once in an admitted home and once in a
    NON-admitted charts/ path must yield exactly the stray. (C08 dev-round
    probe per the §12.5 class law — exercise green-time branches now, not at
    the next round.)"""
    root = tmp_path
    (root / "charts" / "amd-gpu").mkdir(parents=True)
    (root / "charts" / "other-chart").mkdir(parents=True)
    (root / "charts" / "amd-gpu" / "values.yaml").write_text(
        f"# sanctioned home\nclaim: {A.R9700_CLAIM}\n")
    (root / "charts" / "other-chart" / "values.yaml").write_text(
        f"# stray placement\nclaim: {A.R9700_CLAIM}\n")
    old_hits, stray = name_scope_violations(root)
    assert not old_hits, f"probe tree itself must be stale-clean: {old_hits}"
    assert stray == ["charts/other-chart/values.yaml"], (
        f"C08 AC4 teeth probe: expected exactly the one stray placement, got {stray} — "
        "the allow list has become an always-pass (or an over-broad admit)"
    )


# --- AC4, third tier: the 2026-11-feat-radiance-multi-instance pool rename ------
#
# D21 settles the 7551/C0 product field to EXACTLY `r9700`, which makes the name
# space three-tiered: the HISTORICAL pool (`gpu-ai-pro-` + the product, what the
# marketing string derives — the sanitizer leg above is its proof), the RETIRED
# pool (the cf-143 name, assembled below, what every claim carried until this
# ticket), and the LIVE pool. R-Q5 is why the sweep is absolute: after the roll
# the retired name advertises capacity 0 permanently, so a pod spec still
# claiming it PENDINGs forever and bare `amd.com/gpu` (at 0) catches nothing.
#
# Every literal below is ASSEMBLED except the ruling strings themselves: a test
# file naming the retired pool whole would be the residue AC4 exists to find
# (the vllm_testlib LEGACY_REF precedent this file already follows — and the
# reason the pre-existing impossible-literal message above no longer spells it).


RETIRED_R9700_POOL = "gpu-r9700" + "-1"
RETIRED_R9700_CLAIM = A.GPU_RESOURCE_PREFIX + RETIRED_R9700_POOL
NEW_R9700_PRODUCT = "r9700"                    # the ids-table PRODUCT FIELD (D21)
NEW_R9700_POOL = "gpu-" + NEW_R9700_PRODUCT    # pool == sanitizer prefix + product — the derivation, spelled
NEW_R9700_CLAIM = A.GPU_RESOURCE_PREFIX + NEW_R9700_POOL
# `gpu-r9700` is a PREFIX of the retired name, so a needle without a trailing
# boundary cannot tell a live claim from a straggler. Every pattern here carries
# one; the word-boundary leg below plants both spellings to prove it.
NEW_CLAIM_RX = re.compile(r"amd\.com/gpu-r9700(?![0-9-])")


def retired_tier_hits(root):
    """Paths under the AC4 scopes still carrying the retired pool name (chunk
    C01 AC1: zero hits across charts/, services/, tests/, .agents/notes/ —
    history lives in plan folders and git, outside these scopes)."""
    hits = []
    for scope in _SCAN_SCOPES:
        base = root / scope
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if not path.is_file() or "__pycache__" in path.parts:
                continue
            rel = str(path.relative_to(root))
            if rel.endswith((".tgz", ".pyc", ".png", ".ico")):
                continue
            try:
                body = path.read_text(errors="ignore")
            except OSError:
                continue
            if RETIRED_R9700_POOL in body:
                hits.append(rel)
    return hits


def test_r9700_rename_ruling_strings():
    """C01 AC1/AC4: the constants carry the ruling strings — product field exactly
    `r9700`, pool `gpu-r9700`, and a retired-tier constant ASSEMBLED (never a
    whole literal) so the sweep has a needle that cannot trip itself. The C01
    re-pin landed with the naming wave: green-at-C01-review, and the bar that
    keeps the constants block from rotting back or carrying the retired string
    whole."""
    assert A.R9700_PRODUCT_STRING == NEW_R9700_PRODUCT, (
        f"the 7551/C0 product field is {A.R9700_PRODUCT_STRING!r}, want EXACTLY {NEW_R9700_PRODUCT!r} "
        "(owner ruling D21: the ids-table PRODUCT FIELD, not the marketing string and not the pool — "
        "the sanitizer prefixes gpu- unconditionally, so product==pool would derive gpu-gpu-r9700 and "
        "'AMD Radeon AI PRO R9700' derives the HISTORICAL pool; test_table_rows_match_the_fetched_"
        "authority enforces the same derivation against the shipped row)"
    )
    assert A.R9700_POOL_NAME == NEW_R9700_POOL, (
        f"the R9700 pool constant is {A.R9700_POOL_NAME!r}, want {NEW_R9700_POOL!r} — the rename's "
        "single edit site (the whole tree resolves through this block)"
    )
    assert A.R9700_CLAIM == NEW_R9700_CLAIM, (
        f"the R9700 claim constant is {A.R9700_CLAIM!r}, want {NEW_R9700_CLAIM!r} — prefix and pool move together"
    )
    retired = getattr(A, "RETIRED_R9700_POOL_NAME", None)
    assert retired == RETIRED_R9700_POOL, (
        f"amd_gpu_testlib.RETIRED_R9700_POOL_NAME is {retired!r}, want the assembled {RETIRED_R9700_POOL!r} "
        "— C01 adds the retired tier to the canonical constants block (assembled, exactly like the "
        "historical one above it, so the AC4 sweep cannot false-red on its own needle)"
    )
    assert A.HISTORICAL_R9700_POOL_NAME == "gpu-ai-pro-" + "r9700", (
        "the historical tier moved — D21 keeps it as the derivation witness: the marketing string "
        "sanitizes to this name, which is the evidence that the product field is NOT the marketing string"
    )


def test_sanitizer_port_reaches_the_new_pool():
    """C01 AC4: the reachability proof — the patched product field must sanitize to
    the pool the claims ask for, and the marketing string must STILL derive the
    historical tier (that leg is what makes the marketing-identity annotation a
    comment and not a row)."""
    assert A.sanitize_product("r9700") == NEW_R9700_POOL, (
        f"sanitize('r9700') = {A.sanitize_product('r9700')!r}, want {NEW_R9700_POOL!r} — if the port "
        "does not reach the new pool, the rename never advertises and every claim PENDINGs (R-Q5)"
    )
    assert A.sanitize_product("AMD Radeon AI PRO R9700") == A.HISTORICAL_R9700_POOL_NAME, (
        "the marketing string must keep deriving the historical pool — D21 records it as the row's "
        "MARKETING IDENTITY in the ledger comment precisely because it is not the product field"
    )


def test_marketing_identity_annotation_in_the_ledger():
    """C01 AC1 (D21): the ledger comment beside the 7551/C0 row records the marketing
    name as an IDENTITY ANNOTATION — the row itself stays the sanitized field, the
    comment is where `AMD Radeon AI PRO R9700` lives."""
    text = A.chart_values_text()
    assert "AMD Radeon AI PRO R9700" in text, (
        "the amd-gpu values ledger never names the row's marketing identity — D21 settled the product "
        "field to `r9700` and requires the marketing string to be RECORDED, as a ledger comment"
    )


def test_zero_stale_renamed_pool_and_placement():
    """C01 AC1/AC2 (re-authored AC4): NEITHER retired tier survives in the scanned
    scopes — the pre-C08 derived pool (the existing arm) and the cf-143 pool this
    ticket retires (assembled constant, so the sweep's own needle stays clean) —
    and the live name sits only in its sanctioned homes."""
    old_hits, stray_hits = name_scope_violations(A.REPO_ROOT)
    assert not old_hits, (
        f"AC4 zero-stale (historical tier): {old_hits[:8]} still carry it — the sweep stays absolute"
    )
    retired = retired_tier_hits(A.REPO_ROOT)
    assert not retired, (
        f"C01 AC1 zero-stale (retired tier): {len(retired)} file(s) still name the retired pool, e.g. "
        f"{retired[:8]} — after the roll that name advertises capacity 0 forever, so a surviving claim "
        "is a pod that PENDINGs with no fallback under it (R-Q5); the wave is one commit for exactly this"
    )
    assert not stray_hits, (
        f"AC4 placement: the pool string appears OUTSIDE its sanctioned sites: {stray_hits[:8]} "
        "(allowed: amd-gpu, radiance, the two comment-only carve files incl. llama-swap TEST-RECORDS, "
        "the notes docs, tests/; BOTH service values files since "
        "cf-160 C02 — gpu holds the claims, gpu-ai the annotated history)"
    )


def test_new_claim_placement_is_word_boundary_safe():
    """C01 AC1's second half: `grep -rnE 'amd\\.com/gpu-r9700([^-]|$)'` finds ONLY
    sanctioned sites. Same law, boundary-aware regex, so a retired straggler can
    neither satisfy nor hide this placement check."""
    offenders = []
    for scope in _SCAN_SCOPES:
        base = A.REPO_ROOT / scope
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if not path.is_file() or "__pycache__" in path.parts:
                continue
            rel = str(path.relative_to(A.REPO_ROOT))
            if rel.endswith((".tgz", ".pyc", ".png", ".ico")):
                continue
            try:
                body = path.read_text(errors="ignore")
            except OSError:
                continue
            if NEW_CLAIM_RX.search(body) and not rel.startswith(_NEW_NAME_ALLOW):
                offenders.append(rel)
    assert not offenders, (
        f"C01 AC1: the live claim appears outside its sanctioned homes: {offenders[:8]}"
    )


def test_impossible_claim_shapes_barred_repo_wide():
    """C01 AC4 (extends the chart-only arm above): the two code-impossible strings —
    amd.com/ + the bare product, and amd.com/ + the retired pool's bare product —
    appear NOWHERE in the scanned scopes. The plugin builds every pool name as
    amd.com/ + 'gpu-' + the sanitized product, so a claim without the 'gpu-'
    prefix is a string no mechanism can serve (§R7-Q1)."""
    impossible = ["amd.com/" + "r9700", "amd.com/" + "r9700-1"]
    for scope in _SCAN_SCOPES:
        base = A.REPO_ROOT / scope
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if not path.is_file() or "__pycache__" in path.parts:
                continue
            rel = str(path.relative_to(A.REPO_ROOT))
            if rel.endswith((".tgz", ".pyc", ".png", ".ico")):
                continue
            try:
                body = path.read_text(errors="ignore")
            except OSError:
                continue
            for bad in impossible:
                assert bad not in body, (
                    f"C01 AC4: {rel} carries the impossible claim string {bad!r} — unreachable through "
                    "the plugin's code constants, so it can only ever mislead a reader or a grep"
                )


def test_retired_tier_scan_teeth(tmp_path):
    """The retired-tier arm must be a real guard: a straggler planted INSIDE a
    sanctioned home (placement would wave it through) must be caught, and a tree
    carrying only the live claim must read clean — the prefix relationship is
    exactly where a false-green would come from."""
    home = tmp_path / "charts" / "amd-gpu"
    other = tmp_path / "charts" / "other-chart"
    home.mkdir(parents=True)
    other.mkdir(parents=True)
    (home / "values.yaml").write_text(
        f"# sanctioned placement, retired straggler inside it\nclaims: [{RETIRED_R9700_CLAIM}: \"2\"]\n")
    (other / "values.yaml").write_text(
        f"# clean live claim only\nclaims: [{NEW_R9700_CLAIM}: \"1\"]\n")
    hits = retired_tier_hits(tmp_path)
    assert hits == ["charts/amd-gpu/values.yaml"], (
        f"retired-tier teeth probe got {hits} — want the planted straggler in the sanctioned home and "
        "nothing from the live-claim-only file (either the arm is blind inside admitted paths, or the "
        "prefix of the live name is tripping it)"
    )
