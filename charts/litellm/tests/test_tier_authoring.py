# AD-441 C01 tier authoring — anchor-free authoring arms
# (chunks/C01.md "## Tests", DECISIONS D27 / Q-V3). The AD-382 anchor
# dedup is retired with the 77 route rows: every surviving model_list
# row is literal, so the authoring layer carries no anchor definition
# and no merge key, and the rendered config.yaml keeps today's
# plain-row shape (Helm's values parse resolves nothing here because
# there is nothing to resolve).
#
#   T1[AC2] the model_list authoring carries ZERO anchor definitions
#          (`&name`) and ZERO merge keys (`<<:`) — designed-red until
#          C01 dev lands the de-anchoring.
#   T2[AC1] the render leaks NO anchor syntax — a green-today guard by
#          construction, kept so a future anchor never reaches
#          config.yaml.
#   T3[rider] Chart.yaml appVersion syncs to 1.114.0 (unchanged from
#          the AD-382 era; the chart `version:` stays, CI mints).
#
# The root &litellm* anchors outside the model_list block feed the
# defaultPodOptions checksum source and are out of this chunk's scope;
# T1 grades the model_list block only, non-comment lines only (dated
# history in comments may keep old anchor names).

from __future__ import annotations

import re

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

VALUES = A.CHART_DIR / "values.yaml"
CHART = A.CHART_DIR / "Chart.yaml"


def _model_list_lines():
    lines = VALUES.read_text().splitlines()
    start = next(i for i, ln in enumerate(lines) if ln.strip() == "model_list:")
    end = next((i for i in range(start + 1, len(lines))
                if re.match(r"^[A-Za-z][\w-]*:", lines[i])), len(lines))
    return [ln for ln in lines[start:end] if not ln.lstrip().startswith("#")]


def test_values_carry_no_tier_anchors():
    """T1[AC2]: the model_list authoring is anchor-free — no `&name`
    definition, no `<<:` merge key, no `*name` alias back-ref anywhere
    in the block (designed-red until C01 dev lands the de-anchoring)."""
    body = "\n".join(_model_list_lines())
    anchors = re.findall(r"&[A-Za-z_][A-Za-z0-9_-]*", body)
    merges = re.findall(r"(?m)^\s*<<:", body)
    refs = re.findall(r":\s*\*[A-Za-z_][A-Za-z0-9_-]*", body)
    assert not anchors and not merges and not refs, (
        f"model_list authoring carries anchors ({len(anchors)} definitions), "
        f"merge keys ({len(merges)}) or alias back-refs ({len(refs)}) — "
        "Q-V3 zero anchors: every surviving row is literal")


def test_render_leaks_no_anchor_syntax():
    """T2[AC1]: Helm's values parse resolves anchors at load and toYaml emits
    concrete rows — a rendered row ever showing `&`/`<<` means the design
    leaked (the chunk's leak test). Green-today: the plain render has no
    anchors; the arm keeps it that way."""
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    raw = A.render_raw()
    anchor_defs = re.findall(r"(?m)^\s*[^#\n]*&[A-Za-z_][A-Za-z0-9_-]*", raw)
    merge_keys = re.findall(r"(?m)^\s*<<:", raw)
    assert not anchor_defs and not merge_keys, (
        f"the rendered config leaks anchor syntax ({len(anchor_defs)} anchor defs, {len(merge_keys)} merge keys) — "
        "anchors must never reach config.yaml")


def test_appversion_rider():
    """T3[rider Q7, AC2]: appVersion syncs to 1.114.0 — the image pin already
    moved there via Renovate PR #372; the chart version: stays (CI mints it),
    so this arm reads appVersion only (designed-red until the rider lands)."""
    doc = yaml.safe_load(CHART.read_text())
    assert str(doc.get("appVersion")) == "1.114.0", (
        f"Chart.yaml appVersion is {doc.get('appVersion')!r}, want '1.114.0' (the Q7 metadata-sync rider)")