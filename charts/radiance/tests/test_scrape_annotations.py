# cf-145 C01 — the k8s.grafana.com/* scrape-annotation pair on the radiance
# ENGINE pod (chunks/C01.md; AC1/AC4 + the T5 preserve pins). The owner-ruled
# mechanism (batched OQ-1 answer, DECISIONS D-8) is the charts/vllm D8 idiom:
# a `monitoring.annotations: true` gate inside the `app-template:` subtree +
# exactly two ternary-templated keys in the existing defaultPodOptions block.
# Consumed by gpu-ai's k8s-monitoring annotationAutodiscovery: portNumber ->
# podIP:8000, absent metrics.path -> /metrics, absent job annotation -> the
# `app.kubernetes.io/name` label fallback fills job `radiance` for BOTH
# releases (plan R5b). Live proof on the cluster is OWNER leg OE-2 (R5a —
# enabled-but-unproven on gpu-ai); these legs stop at the render contract.
#
# Exactness law (owner-verify A1, post ConfigMap-carrier refactor): the
# ruled pair is pinned as the EXACT k8s.grafana.com/* subset, and the full
# pod map is pinned against the known-complete key set — pair ∪
# {checksum/configMaps} — so any NEW annotation reddens too. T4 is a
# single-path ABSENCE guard — green before and after (it exists so the retired
# draft-1 ServiceMonitor path can never sneak in beside the annotations). T5
# preserve legs are green and must STAY green: the pair lands beside a
# byte-stable digest ledger (LEDGER_REGION_LINES) and no reloader annotation.
#
# Run per-directory: PATH=$HOME/.local/bin:$PATH python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re
from pathlib import Path

import pytest

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

# The ruled pair (charts/vllm values.yaml:262-264 verbatim in shape). Values
# are STRINGS by k8s annotation law; the ternary renders "true"/"8000".
PAIR = {
    "k8s.grafana.com/scrape": "true",
    "k8s.grafana.com/metrics.portNumber": "8000",
}

# D35/D43 ConfigMap-carrier roll: the chart owns the fetch.sh/serve.sh ConfigMaps and app-template hashes them onto the pod — the one non-ruled key the map may carry, outside the k8s.grafana.com namespace (value is a rolling content hash, so the legs pin KEY-SET membership).
CHECKSUM_KEY = "checksum/configMaps"

# The keys the D8/Q5 exactly-two law deliberately leaves UNSHIPPED (plan R5b):
# metrics.path -> the autodiscovery default /metrics; metrics.scrapeInterval ->
# cadence rides the GLOBAL default, not the annotation — k8s-monitoring 4.5.5
# upstream default is 60 s, gpu-ai's EFFECTIVE cadence 15 s since the owner
# directive 2026-11-25 via the umbrella k8s-monitoring valuesObject
# scrapeInterval override; job -> the label fallback `radiance`.
BANNED_ANNOTATION_KEYS = (
    "k8s.grafana.com/job",
    "k8s.grafana.com/metrics.path",
    "k8s.grafana.com/metrics.scheme",
    "k8s.grafana.com/metrics.jobLabel",
    "k8s.grafana.com/metrics.scrapeInterval",
)

GPU_AI_TEMPLATES = R.REPO_ROOT / "services" / "gpu-ai" / "prod" / "templates"
GPU_TEMPLATES = R.REPO_ROOT / "services" / "gpu" / "prod" / "templates"


def _pod_annotations(render_result) -> dict:
    docs, _raw = render_result
    return ((R.deployment(docs)["spec"]["template"].get("metadata") or {}).get("annotations") or {})


# --- T1 (AC1): the chart-default (fn) render carries EXACTLY the pair ---------


@helm_skip
def test_t1_fn_render_carries_exactly_the_pair():
    """The gate+pair ship in the CHART defaults, so the fn release inherits
    them without any overlay help. Exactly-two is the D8 law over the
    k8s.grafana.com/* namespace — no third ruled-namespace key, no legacy
    flavor — and the full map is pinned to the known-complete key set (pair +
    the D35/D43 checksum roll), so an unruled new annotation reddens too."""
    ann = _pod_annotations(R.render(service=False))
    assert ann, (
        "cf-145 C01: the fn pod annotation map is absent/EMPTY — neither the ruled pair nor the "
        "D35/D43 checksum roll reached pod metadata.annotations at all; the pair-missing case this "
        "guard fronts, with the key-by-key detail on the subset assertion below"
    )
    assert {k: v for k, v in ann.items() if k.startswith("k8s.grafana.com/")} == PAIR, (
        f"cf-145 C01 AC1: the ruled k8s.grafana.com/* subset of {ann} is not the pair — "
        "the vllm D8 pair, gate-resolved to \"true\"/\"8000\" (a missing key, a renamed "
        "key, or a non-string value each break the autodiscovery contract, plan R5b)"
    )
    assert set(ann) == set(PAIR) | {CHECKSUM_KEY}, (
        f"cf-145 C01 AC1: the full pod annotation map {sorted(ann)} is not the known-complete set "
        "(ruled pair ∪ checksum/configMaps) — any NEW annotation rides the engine pod only with a "
        "DECISIONS line behind it"
    )


@helm_skip
def test_t1_legacy_prometheus_io_flavor_absent():
    """prometheus.io/scrape etc. is a DIFFERENT discovery flavor this fleet's
    alloy chain does not read; shipping it beside the ruled pair is the
    double-wire class the exactly-two law blocks (plan Out-of-scope/T4 spirit)."""
    _docs, raw = R.render(service=False)
    _docs_q, raw_q = R.render_q27()
    for name, text in (("fn", raw), ("q27", raw_q)):
        assert "prometheus.io/" not in text, (
            f"cf-145 C01 AC1: a prometheus.io/* annotation reached the {name} render — "
            "the ruled path is k8s.grafana.com/* only (charts/vllm D8 precedent)"
        )


# --- T2 (AC1): the q27 overlay inherits the same pair (unified coverage) ------


@helm_skip
def test_t2_q27_render_inherits_pair():
    """One chart dir, releases deep-merge over the chart defaults and remove
    nothing (D26/D56), so q27's pod carries the identical ruled subset AND the
    same known-complete full-map pin as fn — the owner's unified-coverage
    intent made checkable. job identity stays `radiance` for BOTH (same
    app.kubernetes.io/name label fallback, R5b)."""
    ann = _pod_annotations(R.render_q27())
    assert {k: v for k, v in ann.items() if k.startswith("k8s.grafana.com/")} == PAIR, (
        f"cf-145 C01 AC1: the q27 ruled k8s.grafana.com/* subset of {ann} is not the pair — "
        "the pair must inherit through the overlay (if fn went green and this stayed "
        "red, the overlay would be stripping defaultPodOptions — a scope bug)"
    )
    assert set(ann) == set(PAIR) | {CHECKSUM_KEY}, (
        f"cf-145 C01 AC1: the q27 full pod annotation map {sorted(ann)} is not the known-complete set "
        "(ruled pair ∪ checksum/configMaps)"
    )
    docs, _raw = R.render_q27()
    labels = ((R.deployment(docs)["spec"]["template"].get("metadata") or {}).get("labels") or {})
    assert labels.get("app.kubernetes.io/name") == "radiance", (
        f"cf-145 C01 R5b: q27 pod label app.kubernetes.io/name is {labels.get('app.kubernetes.io/name')!r} "
        "— the job-`radiance` fallback identity reads THIS label; a rename silently renames the Prometheus job"
    )


# --- T3 (AC1): gate-OFF keeps the keys with inert EMPTY values ----------------


@helm_skip
def test_t3_gate_off_yields_inert_empty_pair():
    """The whole-map tpl law (app-template 5.0.1): `--set
    app-template.monitoring.annotations=false` keeps both ruled keys with empty
    values — an empty value is what disables the scrape (vllm comment law).
    Pinned so a future gate flip disables the scrape the DOCUMENTED way rather
    than the map disappearing and the contract drifting. The checksum roll
    keeps riding the map with the gate off (it is a different concern), so the
    empty-value law scopes the k8s.grafana.com/* subset while the full map
    stays the known-complete set."""
    ann = _pod_annotations(
        R.render(service=False, extra_set="--set app-template.monitoring.annotations=false")
    )
    ruled = {k: v for k, v in ann.items() if k.startswith("k8s.grafana.com/")}
    assert set(ruled) == set(PAIR), (
        f"cf-145 C01 AC1 (gate leg): with monitoring.annotations=false the render carries {sorted(ann)} — "
        "the ternary shape keeps the KEYS and empties the VALUES (keys vanishing means the "
        "pair is not ternary-templated; keys absent entirely means it has not landed at all)"
    )
    assert all(v == "" for v in ruled.values()), (
        f"cf-145 C01 AC1 (gate leg): gate-OFF ruled values {ruled} — both must be the EMPTY string "
        "(ternary \"\" branch); a non-empty value with the gate off is the flip the pin exists to catch"
    )
    assert set(ann) == set(PAIR) | {CHECKSUM_KEY}, (
        f"cf-145 C01 AC1: the gate-OFF full pod annotation map {sorted(ann)} is not the known-complete set "
        "(ruled pair keys ∪ checksum/configMaps)"
    )


# --- T4 (AC4): single-path guards — the retired monitor path stays dead -------


@helm_skip
def test_t4_no_banned_autodiscovery_annotations():
    """job/interval/path identity stays the GROUNDED fallback chain (R5b): the
    absence of k8s.grafana.com/job is what makes the Prometheus job `radiance`.
    Any addition beyond the pair needs a DECISIONS line (chunk Notes)."""
    for name, ann in (("fn", _pod_annotations(R.render(service=False))),
                      ("q27", _pod_annotations(R.render_q27()))):
        banned = [k for k in ann if k in BANNED_ANNOTATION_KEYS]
        assert not banned, (
            f"cf-145 C01 AC4: {name} render carries {banned} — the D8/Q5 exactly-two law "
            "leaves job and path to the documented fallback chain (job `radiance`, /metrics) and "
            "the cadence to the global default — upstream 60 s, gpu-ai EFFECTIVE 15 s per the "
            "umbrella scrapeInterval override (owner directive 2026-11-25); "
            "an annotation override key is a ruling, not a tweak"
        )


@helm_skip
def test_t4_charts_radiance_renders_carry_no_monitor_objects():
    """The annotation path and a raw monitor object are mutually exclusive
    wiring routes (double-scrape risk): the radiance chart renders neither
    ServiceMonitor nor PodMonitor in any release shape."""
    for name, (_docs, raw) in (("fn", R.render(service=False)), ("q27", R.render_q27())):
        for kind in ("ServiceMonitor", "PodMonitor"):
            assert not re.search(rf"kind:\s*{kind}\b", raw), (
                f"cf-145 C01 AC4: a kind: {kind} appeared in the {name} charts/radiance render — "
                "the owner ruled the annotations path (OQ-1 answer); a monitor object double-wires the scrape"
            )


def test_t4_gpu_ai_templates_have_no_monitor_objects():
    """The draft-1 alternative (a raw ServiceMonitor under the gpu-ai umbrella)
    is RETIRED (DECISIONS D-8): the umbrella templates stay monitor-free so the
    two paths can never coexist. Pure file walk — no helm needed, so this guard
    runs even where the binary is absent. cf-160 C02 widens the walk to the gpu
    umbrella: the lanes' new home inherits the same ban (a raw monitor under
    services/gpu would double-wire exactly where the relocated pods now run)."""
    hits = []
    for root in (GPU_AI_TEMPLATES, GPU_TEMPLATES):
        assert root.is_dir(), f"cf-145 C01 / cf-160 C02: {root} missing — the guard's host surface vanished"
        for f in sorted(root.rglob("*")):
            if not f.is_file():
                continue
            text = f.read_text()
            for kind in ("ServiceMonitor", "PodMonitor"):
                if re.search(rf"kind:\s*{kind}\b", text):
                    hits.append(f"{f.relative_to(R.REPO_ROOT)}: kind {kind}")
    assert not hits, (
        f"cf-145 C01 AC4 / cf-160 C02: raw monitor object(s) {hits} under services/{{gpu-ai,gpu}}/prod/templates/ — "
        "the ruled scrape path is the k8s.grafana.com/* annotation pair IN charts/radiance only; "
        "both surfaces at once is the double-wire this leg exists to block"
    )


# --- T5 (AC3/AC4 preserve pins): green today, green after ----------------------

# values.yaml:224-242 captured verbatim at plan-approval (branch @7219bf5) —
# the digest-ledger + renovate-pin region the zero-diff lift for C01 explicitly
# does NOT touch (plan Out-of-scope; DECISIONS D-8 "PRESERVE" law) — WITH the
# cf-161 C02 exception, dated: the wave RETARGETS the pin trio, so the version-
# bearing bytes are now FORMATTED FROM THE TESTLIB CONSTANTS (tag + the two
# full digests): a retarget must move all three together or this guard reddens.
# The surrounding prose keeps its byte-stable label lines; free commentary that
# quotes the version stays dev's to rewrite (the renovate-ledger leg owns the
# digest SEMANTICS; this leg owns the region's SHAPE and the pin comment).
LEDGER_STABLE_LINES = [
    "          image:",
    "            repository: docker.io/stilldeadcode/radiance",
    "            # renovate: datasource=docker depName=docker.io/stilldeadcode/radiance",
    "            pullPolicy: IfNotPresent",
    "            # DIGEST LEDGER (D2 — tag pin + digests-in-comment, NO digest",
    "            #   amd64 IMAGE MANIFEST:",
    "            #   tag INDEX (manifest-list wrapper — what `radiance:",
]
LEDGER_VALUE_LINES = (
    f'            tag: "{R.IMAGE_TAG}"',
    f"            #     {R.AMD64_IMAGE_MANIFEST}",
    f"            #     {R.INDEX_DIGEST}",
)


def test_t5_digest_ledger_region_byte_stable():
    """Read-text grep is the one authority for the ledger (chunk T5): the
    image/digest region keeps its SHAPE — the renovate docker pin byte-directly
    above the (constant-derived) tag line in particular (a broken comment
    silently untracks the image bump) — and the constant-derived value lines
    (tag, manifest digest, index digest) must all be present: the cf-161
    retarget moves them TOGETHER or this leg reddens. The retired 1.17.0
    digests must be gone."""
    lines = R.chart_values_text().splitlines()
    joined = "\n".join(lines)
    missing = []
    for ln in LEDGER_STABLE_LINES:
        if ln.lstrip().startswith("#   tag INDEX"):
            # prefix guard: this line's suffix quotes the version, which the
            # retarget legitimately rewrites — the opener stays byte-stable.
            if not any(l.startswith(ln) for l in lines):
                missing.append(ln)
        elif ln not in joined:
            missing.append(ln)
    assert not missing, (
        "cf-145 C01 AC4 (preserve) / cf-161 C02: the digest-ledger/renovate region lost a "
        f"guarded byte-line: {missing} — locate with: git diff -- charts/radiance/values.yaml"
    )
    absent = [ln for ln in LEDGER_VALUE_LINES if ln not in joined]
    assert not absent, (
        "cf-161 C02: the pin trio is not fully retargeted in the ledger region — missing "
        f"{absent} (tag + BOTH digests move as one ruling; a half-moved ledger is the drift "
        "the region guard exists to catch; designed-red naming C02)"
    )
    for prefix in R.REFUSED_IMAGE_DIGESTS:
        assert prefix not in joined, (
            f"cf-161 C02: the retired 1.17.0 digest {prefix}… still rides the ledger region"
        )


@helm_skip
def test_t5_reloader_annotation_still_absent():
    """Complements the existing 46-green leg (test_render.test_reloader_annotation_absent)
    on the post-C01 annotation map: the scrape pair lands beside — never
    replacing — the on-purpose absence of reloader.stakater.com. The chart DOES
    mount one ConfigMap since the carrier refactor (radiance-fetch holding the
    fetch.sh/serve.sh FORMs, values.yaml:131-136, mounted :528-533), and the
    no-reloader rationale moved with it (values.yaml:325-329): the restart the
    carrier needs is already driven by the CHECKSUM_KEY roll (D35), the pod
    mounts no Secret surface at all, and a reloader would only add a second
    restart path. Green with the ruled pair + checksum roll on the map, must
    stay green."""
    ann = _pod_annotations(R.render(service=False))
    stale = [k for k in ann if "reloader.stakater.com" in k]
    assert not stale, f"cf-145 C01 AC3 (preserve): reloader annotation(s) {stale} reached the pod template"


# =============================================================================
# cf-161 C07 — the gpu umbrella scrape-cadence override. The owner directive
# (2026-11-25 on gpu-ai, this chunk carries it to gpu with the relocated
# radiance fleet) becomes machine-visible: the cadence rides the GLOBAL
# umbrella default via the per-cluster top-level k8s-monitoring block (the
# merge law: only the contents of the top-level <appName>: key reach the
# release), and radiance keeps shipping EXACTLY the two annotation keys — the
# per-pod cadence route stays banned three times over (cf-143 Q5; the ban
# lists; skills/helm-chart-creation). gpu-ai's measured cost (+7.4% central
# ingest, 0.7 → 3 GB/7d) is the budget note; this leg asserts the SHAPE.
# =============================================================================

import shutil  # noqa: E402
import subprocess  # noqa: E402
import yaml as _yaml  # noqa: E402

GPU_VALUES = R.REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
GPU_AI_VALUES = R.REPO_ROOT / "services" / "gpu-ai" / "prod" / "values.yaml"
WANTED_INTERVAL = "15s"


def _umbrella_interval(path) -> dict:
    doc = _yaml.safe_load(path.read_text())
    outer = doc.get("k8s-monitoring") or {}
    inner = outer.get("k8s-monitoring") or {}
    return {"present": bool(outer),
            "interval": ((inner.get("global") or {}).get("scrapeInterval"))}


def test_c07_gpu_carries_the_umbrella_15s_override():
    """C07 AC1: the top-level k8s-monitoring block whose inner alias path
    carries global.scrapeInterval == 15s, byte-identical IN SHAPE to gpu-ai
    (the double-key merge law shape), and gpu-ai itself still reads 15s
    (this chunk touches no other cluster). Designed-red until C07 lands."""
    gpu = _umbrella_interval(GPU_VALUES)
    assert gpu["present"], (
        "C07 AC1: services/gpu/prod/values.yaml has no top-level k8s-monitoring block — "
        "the relocated fleet still rides the upstream 60s default (the cf-160 config regression)"
    )
    assert gpu["interval"] == WANTED_INTERVAL, \
        f"C07 AC1: gpu umbrella interval is {gpu['interval']!r}, want {WANTED_INTERVAL!r}"
    ai = _umbrella_interval(GPU_AI_VALUES)
    assert ai["present"] and ai["interval"] == WANTED_INTERVAL, \
        f"C07 AC3: the gpu-ai precedent block moved ({ai}) — C07 mirrors it, never edits it"


def test_c07_planted_60s_reddens_the_reader():
    """AC5's 60s tooth on a parsed copy (the reader the legs above use must
    refuse the upstream default — a leg that accepts any figure is a print)."""
    planted = GPU_VALUES.read_text().replace(f"scrapeInterval: {WANTED_INTERVAL}",
                                             "scrapeInterval: 60s")
    tmp = GPU_VALUES.parent / (GPU_VALUES.name + ".plant-tmp")
    tmp.write_text(planted)
    try:
        got = _umbrella_interval(tmp)
        assert got["interval"] != WANTED_INTERVAL, \
            "the planted 60s read back as 15s — the reader is not reading the file"
    finally:
        tmp.unlink()


@helm_skip
def test_c07_no_other_cluster_moves_and_bans_stay():
    """AC3 (the leg-able half) + AC2's annotation half: gpu-ai and gpu are the
    ONLY clusters carrying a global scrapeInterval override (a third cluster
    drifting cadence per-cluster is not this directive), and every lane's
    rendered pod still carries EXACTLY the two annotation keys — no
    metrics.scrapeInterval (the ban lists hold; the cadence rides the global
    default by ruling)."""
    # raw-text scan, not a yaml parse: several cluster values files carry
    # anchor shapes safe_load refuses (duplicate anchors), and the question
    # here is one token wide.
    for values in sorted((R.REPO_ROOT / "services").glob("*/prod/values.yaml")):
        if values.parent.parent.name not in ("gpu", "gpu-ai"):
            body = [ln for ln in values.read_text().splitlines()
                    if "scrapeInterval" in ln and not ln.lstrip().startswith("#")]
            assert not body, (
                f"C07 AC3: {values} gained a per-cluster scrapeInterval line — "
                "the directive names gpu and gpu-ai only: " + body[0][:120]
            )
    for name in R.ALL_LANE_NAMES:
        ann = _pod_annotations(R.render_lane(name) if name not in ("radiance", R.Q27_APP_NAME)
                               else (R.render(service=False)[0], ""))
        cadence = [k for k in ann if "scrapeInterval" in k]
        assert not cadence, f"C07 AC2: {name} renders cadence annotation(s) {cadence}"


@helm_skip
def test_c07_merge_law_override_reaches_the_release():
    """C07 AC2's demonstration, RE-AIMED at the doc wave's landing round
    (2026-12-01, coord-adjudicated exoneration): per-app Applications are NOT
    rendered artifacts — ArgoCD's applicationset controller GENERATES them at
    generation time from the ApplicationSet the base render actually carries.
    Correction recorded honestly: the committed baseline filtered
    kind == "Application" named gpu-k8s-monitoring and failed AT its :413
    `assert apps` in every pre-wave state (charts/base emits ZERO Application
    docs in any state — "failed one assert later" was never true).
    The re-aimed view: walk spec.generators[].matrix.generators[].list.elements,
    take appName == k8s-monitoring, and read 15s AT the inner alias path of the
    element's values — the top-level umbrella block surviving to the element IS
    the merge law working. Strictness kept where the law actually lives: the
    templatePatch must still carry the valuesObject: line fed from the element's
    .values, so removing the merge law reddens this leg instead of passing it
    silently. The planted-60s tooth bites on the re-aimed view, proved in-leg.
    Designed-red until C07 lands; green at C07 close."""
    if shutil.which("helm") is None:
        pytest.skip("helm missing")

    def render(values_path):
        out = subprocess.run(
            ["helm", "template", str(R.REPO_ROOT / "charts" / "base"),
             "-f", str(values_path), "--set", "domain=example.com", "--set", "clusterName=gpu"],
            capture_output=True, text=True, timeout=600,
        )
        assert out.returncode == 0, f"base render failed: {out.stderr[:400]}"
        return [d for d in _yaml.safe_load_all(out.stdout) if d]

    def element_and_patches(docs):
        hit, patches = None, []
        for d in docs:
            if d.get("kind") != "ApplicationSet":
                continue
            spec = d.get("spec") or {}
            # spec-level first (the shipped shape), generator-level kept for
            # robustness — whichever carries the patch, the law must be in it.
            if spec.get("templatePatch"):
                patches.append(spec["templatePatch"])
            for gen in spec.get("generators", []):
                if gen.get("templatePatch"):
                    patches.append(gen["templatePatch"])
                for sub in (gen.get("matrix") or {}).get("generators", []):
                    if sub.get("templatePatch"):
                        patches.append(sub["templatePatch"])
                    for el in (sub.get("list") or {}).get("elements", []):
                        if el.get("appName") == "k8s-monitoring":
                            hit = el
        return hit, patches

    def interval_of(el):
        return ((((el.get("values") or {}).get("k8s-monitoring") or {})
                 .get("global") or {}).get("scrapeInterval")) if el else None

    el, patches = element_and_patches(render(GPU_VALUES))
    assert el is not None, (
        "C07 AC2: no ApplicationSet matrix list element with appName k8s-monitoring — "
        "the charts appset no longer generates this release"
    )
    got = interval_of(el)
    assert got == WANTED_INTERVAL, (
        f"C07 AC2: the k8s-monitoring list element carries scrapeInterval {got!r} at the "
        f"inner alias path, want {WANTED_INTERVAL!r} — the top-level umbrella block did not "
        "survive into the element the generated Application is fed from"
    )
    blob = "\n".join(patches)
    assert "valuesObject:" in blob, (
        "C07 AC2: the appset templatePatch lost its valuesObject: line — the element's "
        "values would reach no generated Application (the merge law removed)"
    )
    assert "$baseValues = .values" in blob, (
        "C07 AC2: the templatePatch merge no longer feeds $mergedValues from the list "
        "element's .values field — the element is decoration again, not the channel"
    )
    # The planted-60s tooth on the RE-AIMED view: the upstream default must
    # read back through exactly this walk (a re-aimed leg that cannot see a
    # moved interval is a print).
    planted = GPU_VALUES.read_text().replace(f"scrapeInterval: {WANTED_INTERVAL}",
                                             "scrapeInterval: 60s")
    tmp = GPU_VALUES.parent / (GPU_VALUES.name + ".merge-plant-tmp")
    tmp.write_text(planted)
    try:
        pel, _ = element_and_patches(render(tmp))
        assert interval_of(pel) == "60s", (
            f"the planted 60s reached the element as {interval_of(pel)!r} — the re-aimed "
            "walk no longer tracks the values file"
        )
    finally:
        tmp.unlink()
