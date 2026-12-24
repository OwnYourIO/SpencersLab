# feat-voice-pipecat-ha C01 AC5 — HA DB credential fill
# (chunks/C01.md AC5; agent-test, 2026-12-23).
#
# All three home-assistant bitwardenIds keys in
# custom-values/dev/prod-values.yaml carry the owner-handed UUID
# (one id serves all three — the chart's ExternalSecrets force the
# username literals and read only the item password). This lives
# in the top-level suite, not under charts/litellm/tests: the
# handed UUID is a custom-values property, and test_render's
# no-hardcoded-UUID law forbids it inside any chart dir.
# DESIGNED-RED until dev fills the three keys.

from __future__ import annotations

from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]
HA_CUSTOM_VALUES = REPO_ROOT / "custom-values" / "dev" / "prod-values.yaml"
HA_UUID = "f850f03a-eeb6-4984-98e6-b529016195b8"
HA_KEYS = ("home-assistant-pg", "mcp-pg-grow-assistant",
           "mcp-pg-grow-assistant-sensors")


def test_c01_ha_custom_values_carry_the_handed_uuid_on_all_three_keys():
    """C01 AC5: all three home-assistant keys in the `home-assistant:`
    slice of custom-values/dev carry the owner-handed UUID verbatim —
    one id serves all three. The stale 'has not been handed off'
    comment must go with the fill (dev's edit, graded by review)."""
    assert HA_CUSTOM_VALUES.is_file(), "C01: custom-values/dev/prod-values.yaml absent"
    cv = yaml.safe_load(HA_CUSTOM_VALUES.read_text())
    ids = ((cv.get("home-assistant") or {}).get("bitwardenIds") or {})
    for key in HA_KEYS:
        assert ids.get(key) == HA_UUID, (
            f"C01 AC5: home-assistant.{key} is {ids.get(key)!r}, want the handed "
            f"UUID {HA_UUID!r} on all three keys (grep -c f850f03a == 3)")
    assert HA_CUSTOM_VALUES.read_text().count(HA_UUID) == 3, (
        "C01 AC5: the handed UUID must appear exactly three times in "
        "custom-values/dev/prod-values.yaml (the three home-assistant keys)")


def test_c01_ha_chart_still_declares_all_three_sentinel_keys():
    """C01 AC5 backstop: the fill only means something if the chart
    still declares the three sentinel keys the UUID replaces."""
    chart_values = yaml.safe_load(
        (REPO_ROOT / "charts" / "home-assistant" / "values.yaml").read_text())
    ids = chart_values.get("bitwardenIds") or {}
    for key in HA_KEYS:
        assert ids.get(key) == "OVERRIDE_VIA_CUSTOM_VALUES", (
            f"C01: charts/home-assistant bitwardenIds.{key} is {ids.get(key)!r}, "
            "want the OVERRIDE_VIA_CUSTOM_VALUES sentinel the custom-values fill resolves")