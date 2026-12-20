# AD-382 tier indirection via YAML anchors — authoring-layer arms
# (2026/2026-12-ad-376-feat-mcp-board-coord-batch, C07; chunks/C07.md
# "## Tests" + AC1-AC3). The dedup is at the AUTHORING layer only: YAML
# anchors/merge keys in values.yaml, resolved by Helm's values parse, so the
# rendered config.yaml keeps today's plain-row shape (RESEARCH verdict:
# feasible-with-config-sharing; golden parity passes with ZERO golden
# updates — that parity is the EXISTING test_config_golden.py suite, re-run
# unmodified; these arms pin the authoring layer and the rider).
#
#   T1[AC1] values.yaml carries the tier anchors (authored once, merged with
#          `<<:`) — designed-red until C07 dev lands the refactor.
#   T2[AC1] the render leaks NO anchor syntax (Helm's values parse resolves
#          anchors at load; a rendered row showing `&`/`<<` means the design
#          leaked into the template) — a green-today guard by construction.
#   T3[AC2/rider Q7] Chart.yaml appVersion syncs to 1.114.0 (the image pin
#          is already 1.114.0 via Renovate PR #372; metadata sync, NOT a
#          version/tag bump — the chart `version:` stays, CI mints).
#
# The census/alias-surface/uniqueness/golden suites re-run UNMODIFIED and must
# pass (AC4) — no arm here re-pins them.

from __future__ import annotations

import re

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

VALUES = A.CHART_DIR / "values.yaml"
CHART = A.CHART_DIR / "Chart.yaml"


def test_values_carry_tier_anchors():
    """T1[AC1]: the authoring layer carries the shared tier backend+params —
    at least one anchor definition (`&name`) and one merge key (`<<:`) in
    values.yaml (designed-red until C07 dev lands the refactor)."""
    text = VALUES.read_text()
    anchors = re.findall(r"(?m)&[A-Za-z_][A-Za-z0-9_-]*", text)
    merges = re.findall(r"(?m)^\s*<<:", text)
    assert anchors and merges, (
        f"values.yaml carries no tier anchors (found {len(anchors)} anchors, {len(merges)} merge keys) — "
        "C07's authoring-time tier sharing has not landed")


def test_render_leaks_no_anchor_syntax():
    """T2[AC1]: Helm's values parse resolves anchors at load and toYaml emits
    concrete rows — a rendered row ever showing `&`/`<<` means the design
    leaked (the chunk's leak test). Green-today: the plain render has no
    anchors; the arm keeps it that way after the refactor."""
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