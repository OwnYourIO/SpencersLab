# Shared helpers for the charts/amd-gpu render-contract suite
# (2026-11-cf-143-feat-radiance-replaces-strata, C07; re-authored for the
# C08 T-A FIRST-PARTY conversion — DECISIONS D22 item 5 / D23, RESEARCH §R7).
#
# charts/amd-gpu was the D19 vendored fork of upstream 0.22.0 (+ the ~10-line
# args hook the released chart lacked). C08 converts it to a first-party
# app-template 5.0.1 chart: templates/ emptied (no _helpers.tpl, no NOTES.txt,
# no vendored DS), the pod expressed entirely from the app-template: values
# subtree, object-name byte-identity traded for a one-sync DS swap inside the
# flip wave (D23 strain). The shipped pod facts are UNCHANGED — the parity
# oracle is evidence/pre-c08-deviceplugin-ds.yaml (the vendored render,
# captured pre-conversion); the law is "parity, not improvement" (chunks/C08.md).

from __future__ import annotations

import functools
import json
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import yaml

# ---------------------------------------------------------------------------
# GPU RESOURCE-NAME CONSTANTS — 2026-11-feat-radiance-multi-instance C01 RE-PIN
# (owner ruling D21; DECISIONS D24's suffixed pool is SUPERSEDED — the `-1`
# suffix retires, the pool keeps the product-derived stem). Three name tiers,
# ONE edit site:
#   LIVE        gpu-r9700 — derived, never typed from thin air: the ids-table
#               PRODUCT FIELD is exactly the bare model token, the sanitizer
#               port prefixes gpu- unconditionally, and the amd.com namespace
#               is a CODE constant (§R7-Q1). A product carrying the pool name
#               would derive gpu-gpu-...; the marketing string derives the
#               HISTORICAL tier instead — the derivation witness below.
#   RETIRED     the D24 suffixed pool (this ticket's rename victim), held ONLY
#               ASSEMBLED below. AC4 zero-stale sweeps charts/, services/,
#               tests/ and .agents/notes/, and the carrier law this suite
#               states (tests/services/amd-gpu-naming.sh) makes a contiguous
#               needle itself the residue the sweep hunts — so neither this
#               header nor any constant may carry the retired string whole;
#               the history lives in pipeline records and in git instead.
#   HISTORICAL  the pre-C08 baked name, assembled on the same law (the
#               vllm_testlib LEGACY_REF precedent).
# APU pool UNCHANGED; the overlay/peers/catalog/strata surfaces untouched by
# the ruling.
# This block + the marked blocks at tests/services/amd-gpu-naming.sh,
# tests/notes/radiance-runbook.sh and tests/notes/radiance-tp2.sh's tops are
# the ONLY name needles ticket-wide: any future lane change edits HERE, never
# needle archaeology. charts/radiance/tests/radiance_testlib.py and
# charts/llama-swap/tests/test_cf143_naming_flip.py resolve THIS module (the
# ledger's home chart is the names' single source).
GPU_RESOURCE_PREFIX = "amd.com/"                       # code constant (§R7-Q1)
R9700_POOL_NAME = "gpu-r9700"                          # THE ruling (D21); patched-table row
APU_POOL_NAME = "gpu-8060s"                            # frozen by the ruling scope
BARE_GPU_CLAIM = "amd.com/gpu"                         # gpu-cluster claim; C10/D26 moved the carrier to
#                                                        the gpu OVERLAY ADD (chart default claim-less);
#                                                        cf-160 C01 (2026-11-28) RETIRES that ADD by block
#                                                        deletion — the name is now advertised by the
#                                                        external-era plugin but claimed by NO pod (the gpu
#                                                        router renders claim-less; nulls stay inert, D26).
#                                                        The NAME never renames.
R9700_CLAIM = GPU_RESOURCE_PREFIX + R9700_POOL_NAME
APU_CLAIM = GPU_RESOURCE_PREFIX + APU_POOL_NAME
# D24's suffixed pool, retired by D21, assembled so no AC4-swept file carries it whole:
RETIRED_R9700_POOL_NAME = "gpu-r9700" + "-1"           # superseded pool tier (C01 wave)
# Pre-C08 pool name, assembled on the same law (the derivation witness):
HISTORICAL_R9700_POOL_NAME = "gpu-ai-pro-" + "r9700"
# The plugin's const IDsPath the patched table mounts over (§R7-Q2; the
# Dockerfile COPY law is what makes the ConfigMap overlay effective):
IDS_PATH = "/usr/share/libdrm/amdgpu.ids"
IDS_TABLE_KEY = "amdgpu.ids"
# The ids-table PRODUCT FIELD for the 7551/C0 row (D21): EXACTLY the bare model
# token — the sanitizer adds gpu-, so this is the product, never the pool:
R9700_PRODUCT_STRING = "r9700"
# cf-161 C04 (owner Q5 ruling 2026-11-30, compute-and-go): the node's THIRD
# patched-table card — PCI 7448 revision 00, product token `w7900`. The ruling
# ASSUMES 7448/00 without a pre-landed lspci paste; the 744A/744B variants are
# NOT this row (their product strings differ per RESEARCH §6 — never guess),
# so the table leg refuses those sibling devices by name. The pool name is
# DERIVED through the sanitizer (gpu- prefix is the code constant, §R7-Q1),
# never transcribed. Pool count is receipt/boot-advertised (owner expects 1);
# the repo only ever authors the claim side.
W7900_DEVICE = "7448"
W7900_REVISION = "00"
W7900_PRODUCT_STRING = "w7900"
W7900_POOL_NAME = "gpu-" + W7900_PRODUCT_STRING
W7900_CLAIM = GPU_RESOURCE_PREFIX + W7900_POOL_NAME
# ---------------------------------------------------------------------------

# The vendored upstream identity (D23: HISTORY only — the conversion ends the
# refresh debt; the blob-identity legs (chart index digest, fork tag) died
# with the C08 re-author and are deliberately NOT asserted anymore).
PLUGIN_TAG = "1.31.0.12"
PLUGIN_REPO = "docker.io/rocm/k8s-device-plugin"
PLUGIN_AMD64_DIGEST_PREFIX = "sha256:6437c74f"        # §R6-Q5/§R6-S13 (amd64 manifest)

# The four plain args (§R7-Q5 ship facts): restated image CMD trio + the
# strategy arg. C09/D25 correction: the image CMD is FOUR items — BINARY +
# the flag trio — and the image has NO ENTRYPOINT (§D1.5, evidence
# image-config-1.31.0.12.json); declaring args without command made args[0]
# the exec path (the live crashloop). CMD_RESTATED's name is the historical
# misreading it encodes — it is the FLAG TRIO half of the image CMD; the
# binary half rides PLUGIN_COMMAND below. ARGS_CONTRACT itself stays the
# exact render-side list (the C09 fix is ADDITIVE — args do not move).
CMD_RESTATED = ["-logtostderr=true", "-stderrthreshold=INFO", "-v=5"]
STRATEGY_FLAG = "-resource_naming_strategy=product"
ARGS_CONTRACT = CMD_RESTATED + [STRATEGY_FLAG]
# C09 AC5 one-edit-site command constants, DERIVED from the AC3 evidence (the
# leg re-derives them from the file — these constants carry the citation):
# registry WorkingDir "/root/" + Dockerfile@v1.31.0.12 WORKDIR/COPY → the
# absolute binary; the relative "./k8s-device-plugin" CMD form kept the
# WORKDIR dependency, the absolute path drops it (D25 form decision).
PLUGIN_BINARY = "/root/k8s-device-plugin"
PLUGIN_COMMAND = [PLUGIN_BINARY]
IMAGE_CONFIG_EVIDENCE = Path(__file__).resolve().parent / "evidence" / "image-config-1.31.0.12.json"


def image_config_authority() -> dict:
    """The C09 command-parity authority (test-session registry fetch, never
    hand-retyped): asserts its own shape so a fixture edit cannot silently
    bless a wrong command — Entrypoint ABSENT, Cmd = binary + the trio (the
    binary-first fact the args-only render turned into the crashloop),
    WorkingDir /root/, and the manifest digest EQUAL to the values ledger
    (the config IS the pinned bytes)."""
    assert IMAGE_CONFIG_EVIDENCE.is_file(), (
        f"C09: command-parity authority {IMAGE_CONFIG_EVIDENCE.name} missing — fixture "
        "breakage, not a code red (test-session capture, AC3)"
    )
    import json as _json

    doc = _json.loads(IMAGE_CONFIG_EVIDENCE.read_text())
    cfg = (doc.get("image_config") or {}).get("config") or {}
    assert "Entrypoint" not in cfg or not cfg.get("Entrypoint"), (
        "C09: the evidence's Entrypoint-absence fact changed — re-fetch the registry config; "
        "the command leg's derivation authority is broken"
    )
    cmd = cfg.get("Cmd") or []
    assert cmd[:1] == ["./k8s-device-plugin"], f"C09: evidence Cmd lost its binary-first shape: {cmd}"
    assert cmd[1:] == CMD_RESTATED, f"C09: evidence Cmd flag trio diverges from ARGS_CONTRACT's trio: {cmd[1:]}"
    assert cfg.get("WorkingDir") == "/root/", f"C09: evidence WorkingDir {cfg.get('WorkingDir')!r}"
    assert "/root/" + cmd[0].lstrip("./") == PLUGIN_BINARY, (
        "C09: PLUGIN_BINARY no longer matches the evidence derivation (WorkingDir + CMD[0]) — "
        "the constants block and the AC3 authority moved apart"
    )
    cap = doc.get("_capture") or {}
    assert cap.get("manifest_digest", "").startswith(PLUGIN_AMD64_DIGEST_PREFIX), (
        "C09: the evidence manifest digest is not the values-ledger 6437c74f… — the config "
        "captured is not the pinned bytes (AC3 cross-check broken)"
    )
    return doc

# Name-targeting (D23 strain 1): either the live names are reproduced byte-
# identical (nameOverride + identifier where cheap), or the rename-set is
# enumerated in the values ledger. The oracle fixture carries the live truth.
# The selector value is historical-documentation only: app-template
# hardcodes the app.kubernetes.io triple (§R7-Q5), so no render ever
# reproduces it again — the coherence leg asserts selector SELF-coherence.
LIVE_DS_NAME = "amd-gpu-device-plugin-daemonset"
LIVE_SELECTOR_VALUE = "amd-gpu-dp-ds"          # historical (library-unreachable now)
LIVE_CONTAINER_NAME = "amd-gpu-dp-cntr"

# The expected-names ledger rows the values comment must carry (§R6-Q1).
# Same-line row form is the parse anchor n4 and amd_gpu_ledger_names() read —
# C08 T-A MOVES the block within values.yaml but KEEPS these anchors.
EXPECTED_NAME_LEDGER = [
    ("7551", "C0", R9700_POOL_NAME),
    ("1586", None, APU_POOL_NAME),   # revisions C1/C3/C6/D1 — one row suffices
]

CHART_DIR = Path(__file__).resolve().parent.parent      # charts/amd-gpu
TESTS_DIR = CHART_DIR / "tests"
REPO_ROOT = CHART_DIR.parent.parent
ORACLE = TESTS_DIR / "evidence" / "pre-c08-deviceplugin-ds.yaml"
TABLE_AUTHORITY = TESTS_DIR / "evidence" / "pre-c08-amdgpu-ids-rows.txt"


def table_authority() -> tuple[list, list, list]:
    """The fetched baked-table extract: (header_lines, version_line, rows).
    Fixture breakage is loud (test-session property); rows are byte-verbatim
    with their tabs — the parity legs compare exact strings, never fields."""
    assert TABLE_AUTHORITY.is_file(), (
        f"C08: table authority {TABLE_AUTHORITY} missing — fixture breakage, not a code red"
    )
    lines = TABLE_AUTHORITY.read_text().splitlines(keepends=True)
    start = next((i for i, ln in enumerate(lines) if ln.startswith("# List of AMDGPU IDs")), None)
    assert start is not None, "table authority lacks the format header ('# List of AMDGPU IDs')"
    content = lines[start:]

    def is_data(ln: str) -> bool:
        head = ln.split(",", 1)[0].strip()
        return len(head) == 4 and all(c in "0123456789abcdefABCDEF" for c in head)

    head = []
    version: list[str] = []
    rows = []
    for ln in content:
        if ln.startswith("#") or (ln.strip() == "" and not version):
            head.append(ln)
        elif is_data(ln):
            rows.append(ln)
        elif not version:
            version.append(ln)          # the bare "1.0.0" format-version line
    return head, version, rows


def sanitize_product(marketing: str) -> str:
    """Faithful mini-port of the plugin sanitizer (§R6-Q1/§R7-Q2 naming.go +
    products.go, the rules the JS port reproduced against upstream fixtures):
    strings.Fields on the marketing name, each token lowercased with
    non-[a-z0-9.-] -> '-', filler words {amd, ati, instinct, radeon,
    graphics, series} dropped (`pro`/`rx` deliberately KEPT — they are why
    the HISTORICAL constant above was derived), joined with '-', prefixed
    'gpu-', '--' collapsed, truncate at 63 after 'amd.com/'. This is the
    derivation engine the table legs run: rows are asserted by what the
    BINARY would advertise, not by string presence."""
    filler = {"amd", "ati", "instinct", "radeon", "graphics", "series"}
    kept = []
    for tok in marketing.split():
        t = tok.lower()
        t = "".join(ch if (ch.isalnum() or ch in ".-") else "-" for ch in t)
        if t and t not in filler:
            kept.append(t)
    out = "gpu-" + "-".join(kept)
    while "--" in out:
        out = out.replace("--", "-")
    out = out.strip("-.")
    return out[:63]


def helm_ready() -> tuple[bool, str]:
    # Binary check ONLY (the vllm_testlib law): a missing chart/dependency is
    # implementation state — the render legs must RED naming C08, not skip
    # (repo mass-skip trap, EXPLORE §4; the app-template tgz is asserted by
    # test_provenance, and the fresh-tree dep trap is the FRICTION §12 law).
    if shutil.which("helm") is None:
        return False, ("helm binary not on PATH (~/.local/bin/helm — export PATH; "
                       "without it the helm-guarded tests skip silently, EXPLORE §4)")
    return True, ""


def chart_values_text() -> str:
    path = CHART_DIR / "values.yaml"
    assert path.is_file(), (
        "C08: charts/amd-gpu/values.yaml missing — the chart values are not on this tree"
    )
    return path.read_text()


def chart_values() -> dict:
    return yaml.safe_load(chart_values_text())


def chart_meta() -> dict:
    path = CHART_DIR / "Chart.yaml"
    assert path.is_file(), "C08: charts/amd-gpu/Chart.yaml missing"
    return yaml.safe_load(path.read_text())


def chart_meta_text() -> str:
    path = CHART_DIR / "Chart.yaml"
    assert path.is_file(), "C08: charts/amd-gpu/Chart.yaml missing"
    return path.read_text()


# --- the parity oracle (pre-c08 vendored render; test-session capture) ----------


def _load_oracle() -> tuple[dict, list]:
    assert ORACLE.is_file(), (
        f"C08: parity oracle {ORACLE} missing — fixture breakage, not a code red "
        "(test-session property, captured at eef04f9c3 before the conversion)"
    )
    docs = [d for d in yaml.safe_load_all(ORACLE.read_text()) if d]
    assert len(docs) == 2 and isinstance(docs[0].get("observed_kinds"), list) \
        and docs[1].get("kind") == "DaemonSet", \
        f"C08: parity oracle {ORACLE} malformed (want kinds-projection doc + DaemonSet doc), got {[type(d) for d in docs]}"
    return docs[1], docs[0]["observed_kinds"]


def oracle_ds() -> dict:
    ds, _ = _load_oracle()
    return ds


def oracle_kinds() -> list:
    _, kinds = _load_oracle()
    return kinds


# --- rendering -------------------------------------------------------------------


@functools.lru_cache(maxsize=None)
def _render_cached(overlay_json: str) -> tuple:
    """(docs, raw stdout) of `helm template amd-gpu charts/amd-gpu` with an
    optional -f overlay file written from the JSON-packed YAML string."""
    import json

    cmd = ["helm", "template", "amd-gpu", str(CHART_DIR),
           "--set", "domain=spencerslab.com", "--set", "clusterName=gpu-ai"]
    with tempfile.TemporaryDirectory(prefix="amdgpu-test-") as tmp:
        if overlay_json:
            ov = Path(tmp) / "ov.yaml"
            ov.write_text(json.loads(overlay_json))
            cmd += ["-f", str(ov)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if out.returncode != 0:
            raise AssertionError(
                "C08: helm template charts/amd-gpu failed (a missing app-template "
                f"dependency means `helm dependency update charts/amd-gpu` — fresh-tree "
                f"law):\n{out.stderr}"
            )
        docs = tuple(d for d in yaml.safe_load_all(out.stdout) if d)
        return docs, out.stdout


def render(overlay_yaml: str = "") -> tuple:
    """docs, raw stdout. overlay_yaml (when given) is written as a -f file —
    the values-level experiment surface (e.g. app-template toggles)."""
    return _render_cached(json.dumps(overlay_yaml) if overlay_yaml else "")


# --- extraction (name-agnostic post-conversion; the name legs are separate) ------


def docs_kinds(docs) -> list:
    return sorted(f"{d['kind']}/{d['metadata']['name']}" for d in docs)


def daemonset(docs) -> dict:
    dss = [d for d in docs if d.get("kind") == "DaemonSet"]
    assert len(dss) == 1, f"C08: expected exactly one DaemonSet rendered, got {[d['metadata']['name'] for d in dss]}"
    return dss[0]


def dp_container(docs) -> dict:
    """The plugin container, found by the SINGLE-container invariant (the
    name is a D23 strain target — legs that care about the name assert it
    separately via test_live_names_coherent)."""
    spec = daemonset(docs)["spec"]["template"]["spec"]
    ctrs = spec["containers"]
    assert len(ctrs) == 1, f"C08: expected one plugin container, got {[c.get('name') for c in ctrs]}"
    return ctrs[0]


def pod_spec(docs) -> dict:
    return daemonset(docs)["spec"]["template"]["spec"]


def amd_gpu_ledger_names() -> dict:
    """The device->pool map from the chart's expected-names ledger comment
    (C07 authority, C08 T-A: SAME strings, file structure may move — the
    read is line-scoped so the app-template rewrite cannot break it).
    Returns {device-id: sanitized-name-without-prefix} for comment lines
    pairing 7551/1586 with a gpu-* token."""
    out: dict[str, str] = {}
    for ln in chart_values_text().splitlines():
        if not ln.lstrip().startswith("#"):
            continue
        m = re.search(r"(amd\.com/)?(gpu-[a-z0-9][a-z0-9.-]*)", ln)
        if not m:
            continue
        for device in ("7551", "1586"):
            if device in ln and device not in out:
                out[device] = m.group(2)
    return out
