# AD-437 C08 fetch.sh quoting contract (agent-test, 2026-12-22).
#
# The crash class (owner REWORK ruling, EXPLORE §2): the chart FORM substitutes
# the four lane scalars UNQUOTED, so the placeholder lanes' pack facts —
# `<PLACEHOLDER: …>` text carrying angle brackets, spaces and an apostrophe —
# break the rendered fetch.sh at PARSE (dash "unterminated quoted string" /
# "newline unexpected"), before the `_z` empty-guard can speak. The fix is the
# FORM quoting the four assignments; the VALUES stay marked placeholders (the
# never-a-guessed-digest law binds; staging is owner-gated).
#
# C08 LANDED (bbd16bf27, approved) and C15 LANDED (2980f8f98): every arm is
# green — the placeholder lanes render parse-clean with their values still
# marked, the four assignments are the YAML bytes double-quoted, and the FORM
# is cross-lane identical outside them. The value-stability law grades by resolving each
# expectation from the SERVICE values at test time — a quoted assignment must
# carry the YAML bytes exactly, so a future owner fill moves the value without
# moving this file; re-basing a leg to a looser check stays a test-session act.
#
# Renders run from a /tmp copy of charts/radiance with the cached app-template
# tgz (the REWORK scout's method, EXPLORE §2) — the worktree's dep state is
# never mutated, so the legs work in a fresh worktree too.

from __future__ import annotations

import functools
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

import yaml

import radiance_testlib as R

REPO_ROOT = R.REPO_ROOT
CHART_DIR = REPO_ROOT / "charts" / "radiance"
HELM_CACHE = Path.home() / ".cache" / "helm" / "repository"

# The four FORM substitutions (values.yaml :158–:161 anchors): assignment name
# -> the lane-block key carrying its value.
VARS = {
    "PACK": lambda block: block["app-template"]["modelPath"],
    "LFS_SHA": lambda block: block["app-template"]["radianceFetch"]["lfsSha"],
    "URL": lambda block: block["app-template"]["radianceFetch"]["url"],
    "MARKER": lambda block: block["app-template"]["radianceFetch"]["marker"],
}

# EXPLORE §2's seven-lane census: three placeholder lanes carry the crash class
# (glimmer-q4-tp2 shares q8's exact bytes — the unreported third victim);
# radiance-flash-tp2 is the owner's named working control ("use flash-tp2 for
# work going forward", DECISIONS REWORK).
# [AD-437 C16, dated 2026-12-22: C15 filled the glimmer pair with the
# R2-grounded card oids (DECISIONS :54/:55, RESEARCH R2 [R11][R12]) — the
# remaining placeholder holder is the swift-flash pack-builder leg alone.
# [AD-437 C21b, dated 2026-12-22: the owner ruled FILL + STAY PARKED on the
# wimmmm IQR-V4 pack — swift-flash now carries the grounded sha and stays at
# replicas 0. The glimmer lanes stay in the graded render set (LANES): their
# scripts must ALSO parse — quoting the fill away from the FORM is still the
# law.]
FILLED_LANES = ["radiance-swift-flash-tp2"]
SWIFT_FLASH_LFS_SHA = "c02a01e98a6f1f498f0600f4a64e062f022d3a7555bff16be13ae55da00998f5"
CONTROL_LANE = "radiance-flash-tp2"
LANES = [CONTROL_LANE, *FILLED_LANES]

# The guard + shell census the quoting must not perturb (chunk AC4: the `_z`
# guard block is byte-unchanged; scout: every fetch.sh renders 43 lines).
GUARD_BLOCK = (
    'if [ -z "$PACK" ] || [ -z "$LFS_SHA" ] || [ -z "$URL" ] || [ -z "$MARKER" ]; then\n'
    '  echo "radiance staging: missing pack scalars — the release block must author modelPath '
    'plus radianceFetch lfsSha/url/marker"\n'
    "  exit 1\n"
    "fi\n"
)
LINE_COUNT = 43


@functools.lru_cache(maxsize=None)
def _chart_copy() -> str:
    """A /tmp copy of the chart + the app-template tgz pinned by Chart.lock
    (resolved from the helm cache, the scout's method), so renders work in a
    fresh worktree WITHOUT mutating its dep state. A cache miss falls back to
    `helm dependency build` on the COPY only; a copy that still cannot render
    is a loud harness fault with its reproduction line, never a silent pass."""
    tmp = Path(tempfile.mkdtemp(prefix="ad437-c08-chart-"))
    dest = tmp / "radiance"
    shutil.copytree(CHART_DIR, dest, ignore=shutil.ignore_patterns("tests", "charts"))
    (dest / "charts").mkdir(exist_ok=True)
    lock = yaml.safe_load((CHART_DIR / "Chart.lock").read_text())
    want = next((d["version"] for d in lock.get("dependencies") or [] if d.get("name") == "app-template"), "")
    exact = HELM_CACHE / f"app-template-{want}.tgz"
    tgz = exact if exact.is_file() else (sorted(HELM_CACHE.glob("app-template-*.tgz")) or [None])[0]
    if tgz:
        shutil.copy(tgz, dest / "charts" / Path(tgz).name)
    else:
        out = subprocess.run(["helm", "dependency", "build", str(dest)],
                             capture_output=True, text=True, timeout=300)
        assert out.returncode == 0, (
            f"harness fault: no cached app-template-{want}.tgz under {HELM_CACHE} and dependency build on the "
            f"/tmp copy failed (repro: helm dependency build <copy-of-charts/radiance>):\n{out.stderr}"
        )
    return str(dest)


@functools.lru_cache(maxsize=None)
def _fetch_script(lane: str) -> str:
    block = R.lane_block(lane)
    assert isinstance(block, dict), (
        f"harness fault: services/gpu/prod/values.yaml carries no top-level {lane}: block — "
        "the lane's values moved shape; re-anchor this file (test-session property, EXPLORE §2 line refs)"
    )
    ok, reason = R.helm_ready()
    assert ok, reason
    with tempfile.TemporaryDirectory(prefix=f"ad437-c08-{lane}-") as tmp:
        vals = Path(tmp) / "vals.yaml"
        vals.write_text(yaml.safe_dump(block))
        out = subprocess.run(
            ["helm", "template", f"gpu-{lane}", _chart_copy(), "-f", str(vals),
             "--set", "domain=spencerslab.com", "--set", "clusterName=gpu"],
            capture_output=True, text=True, timeout=300)
        assert out.returncode == 0, f"helm template failed for {lane}:\n{out.stderr}"
        docs = tuple(d for d in yaml.safe_load_all(out.stdout) if d)
    hit = R.init_script_from_render(docs)
    assert hit is not None, f"no chart-owned fetch-script ConfigMap rendered for {lane}"
    return hit[2]


def _n(script: str, shell: str) -> tuple[int, str]:
    with tempfile.NamedTemporaryFile("w", suffix=".sh", delete=False) as fh:
        fh.write(script)
        path = fh.name
    out = subprocess.run([shell, "-n", path], capture_output=True, text=True)
    Path(path).unlink(missing_ok=True)
    return out.returncode, (out.stderr or out.stdout).strip()


def _assign_lines(script: str) -> dict[str, str]:
    out = {}
    for ln in script.splitlines():
        m = re.match(r"^(PACK|LFS_SHA|URL|MARKER)=(.*)$", ln)
        if m:
            out[m.group(1)] = m.group(2)
    return out


# --- AC1: per-lane parse-clean renders (the crash class being fixed) ----------

def test_c08_every_lane_fetch_sh_passes_bash_n():
    for lane in LANES:
        rc, err = _n(_fetch_script(lane), "bash")
        assert rc == 0, f"{lane}: bash -n rejects the rendered fetch.sh — {err}"


def test_c08_every_lane_fetch_sh_passes_posix_sh_n():
    # The pod runs `sh /scripts/fetch.sh` (invocation @:698–:700) on BusyBox
    # ash class shells; the quoting must be POSIX-safe, not bash-only.
    for lane in LANES:
        rc, err = _n(_fetch_script(lane), "sh")
        assert rc == 0, f"{lane}: sh -n rejects the rendered fetch.sh — {err}"


# --- AC2: the four values byte-stable, now double-quoted ----------------------

def test_c08_four_assignments_quoted_with_yaml_exact_bytes():
    for lane in LANES:
        script = _fetch_script(lane)
        block = R.lane_block(lane)
        lines = _assign_lines(script)
        for name, get in VARS.items():
            value = get(block)
            assert name in lines, f"{lane}: assignment {name}= missing from the rendered script"
            assert lines[name] == f'"{value}"', (
                f"{lane}: {name} renders {lines[name]!r}, want the YAML value double-quoted as "
                f"{chr(34)}{value}{chr(34)} — quoting may wrap the assignment but the string inside "
                "must stay the service bytes (chunk AC2)"
            )


def test_c08_swift_flash_fill_carries_the_grounded_sha_and_stays_parked():
    # C21b fill: the grounded wimmmm sha renders quoted in fetch.sh (never a
    # marked hole), and the lane stays parked at replicas 0.
    for lane in FILLED_LANES:
        script = _fetch_script(lane)
        assert f'LFS_SHA="{SWIFT_FLASH_LFS_SHA}"' in script, (
            f"{lane}: rendered fetch.sh lacks the C21b grounded sha assignment")
        assert "<PLACEHOLDER" not in script, (
            f"{lane}: rendered fetch.sh still carries a marked hole after the C21b fill")
        doc = yaml.safe_load((REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml").read_text())
        replicas = doc[lane]["app-template"]["controllers"]["radiance"]["replicas"]
        assert replicas == 0, f"{lane}: C21b fill must stay parked at replicas 0, got {replicas}"


# --- AC4: the FORM's law-bytes are untouched ----------------------------------

def test_c08_guard_block_and_line_shape_stable():
    for lane in LANES:
        script = _fetch_script(lane)
        assert GUARD_BLOCK in script, (
            f"{lane}: the `_z` empty-guard block is not byte-identical — the quoting fixes the "
            "four assignments ONLY (chunk AC4); the guard's "" still-trips law stands"
        )
        assert len(script.rstrip("\n").splitlines()) == LINE_COUNT, (
            f"{lane}: fetch.sh renders {len(script.rstrip(chr(10)).splitlines())} lines, want "
            f"{LINE_COUNT} (the scout census, EXPLORE §2) — a shape move outside the four lines is drift"
        )


def test_c08_form_identical_across_lanes_outside_the_four_assignments():
    # The chart ships ONE generic FORM (D35): every non-assignment byte must
    # agree across the rendered lanes — the quoting lands on the four lines in
    # the shared FORM, so cross-lane equality proves no lane got a bespoke edit.
    def body(script: str) -> str:
        return "\n".join(ln for ln in script.splitlines() if not re.match(r"^(PACK|LFS_SHA|URL|MARKER)=", ln))
    bodies = {lane: body(_fetch_script(lane)) for lane in LANES}
    ref = bodies[CONTROL_LANE]
    moved = [lane for lane, b in bodies.items() if b != ref]
    assert not moved, f"lanes {moved} render FORM bytes that differ from the control outside the four assignments"
