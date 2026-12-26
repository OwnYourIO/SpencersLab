# C02 golden — normalized-YAML equality of the rendered LiteLLM config
# (chunks/C02.md AC8; TEST_SPEC §1 law: goldens are ConfigMap DATA compared as
# parsed YAML, NEVER bytes — toYaml emits no comments and re-wraps strings, so
# only the semantic tree is stable).
#
# Golden capture is a C02-completion act (the chunk pins it "captured at this
# commit"); until charts/litellm/tests/golden/config.yaml exists this suite
# is DESIGNED-RED and its message names the capture recipe. The comparator is
# self-proven against a mutation on every run, so the day the golden lands the
# equality arm is already known to fire.
#
# Live re-probes backing this ticket's contracts: airouter_testlib.py header
# (agent-test, 2026-12-09).

from __future__ import annotations

import copy

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

GOLDEN = A.GOLDEN_DIR / "config.yaml"

CAPTURE = """\
export PATH=$HOME/.local/bin:$PATH
helm dependency update charts/litellm
# Extract the ConfigMap DATA through the testlib's own lookup (name-agnostic,
# the same render every C02 suite reads), normalize, write, commit:
python3 - <<'PY'
import sys; sys.path.insert(0, "charts/litellm/tests")
import airouter_testlib as A
import yaml
cfg = A.rendered_config()
A.GOLDEN_DIR.mkdir(exist_ok=True)
(A.GOLDEN_DIR / "config.yaml").write_text(yaml.safe_dump(cfg, sort_keys=True))
print("captured", A.GOLDEN_DIR / "config.yaml")
PY
"""

# [2026-12-21 AD-403 C02, dated: the whisper row (Q5) landed in values at
# e08b32762 (after the AD-388 embedding row — list-order sensitive), and the
# golden was re-captured through the CAPTURE recipe above at the close-out
# round, so the equality arm grades the post-C02 config again. The cf-255
# flow above stays the law for the NEXT re-capture: a test-session act,
# coord-routed, never a silent rehash.]


def _diff_paths(a, b, path="$"):
    """First few differing paths (diagnosability beats a boolean — a 40-key
    config must say WHERE it moved)."""
    out = []
    if type(a) is not type(b):
        return [f"{path}: {type(a).__name__} != {type(b).__name__}"]
    if isinstance(a, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a or k not in b:
                out.append(f"{path}.{k}: present in only one side ({'golden' if k in a else 'render'})")
            else:
                out += _diff_paths(a[k], b[k], f"{path}.{k}")
            if len(out) >= 8:
                break
    elif isinstance(a, list):
        if len(a) != len(b):
            out.append(f"{path}: list lengths {len(a)} != {len(b)}")
        for i, (x, y) in enumerate(zip(a, b)):
            out += _diff_paths(x, y, f"{path}[{i}]")
            if len(out) >= 8:
                break
    elif a != b:
        out.append(f"{path}: {a!r} != {b!r}")
    return out


def test_golden_fixture_present():
    """AC8: the golden was captured at the C02 commit (designed-red until
    then — capture recipe below, run it exactly once and commit the file)."""
    A.require_chart("C02")
    assert GOLDEN.is_file(), (
        "charts/litellm/tests/golden/config.yaml is absent — capture it at C02 completion:\n" + CAPTURE
    )


def test_golden_normalized_equality():
    """Normalized-YAML equality of fresh render vs golden (the parity bar
    review re-runs; any drift must name its paths)."""
    A.require_chart("C02")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    assert GOLDEN.is_file(), "golden not captured (see test_golden_fixture_present)"
    golden = yaml.safe_load(GOLDEN.read_text())
    fresh = A.rendered_config()
    diffs = _diff_paths(golden, fresh)
    assert not diffs, "rendered config diverged from the golden:\n  " + "\n  ".join(diffs)


def test_comparator_self_proof():
    """The equality arm is only as good as its ability to fire: mutate one
    deep value in memory and prove _diff_paths names it — runs whether or not
    the golden exists yet (works off the starter config once C01 lands)."""
    base = {"litellm_settings": {"request_timeout": 7200}, "model_list": [{"model_name": "x"}]}
    assert _diff_paths(base, copy.deepcopy(base)) == [], "self-equality broken"
    mutant = copy.deepcopy(base)
    mutant["litellm_settings"]["request_timeout"] = 600
    hits = _diff_paths(base, mutant)
    assert hits and "request_timeout" in hits[0], f"the comparator cannot see a timeout mutation: {hits}"
    grown = copy.deepcopy(base)
    grown["model_list"].append({"model_name": "y"})
    assert any("lengths" in h for h in _diff_paths(base, grown)), "list-length drift invisible"


# [2026-12-12 cf-255 C02, dated: the golden re-capture is a TEST-SESSION act via
# the CAPTURE recipe above (coord routes it after C02's values land) — this leg is
# the pin that makes the re-capture's Swift content an explicit assertion, never an
# incidental one. It reads the GOLDEN (not the render): the captured config must
# carry both Swift lane rows and both public-id aliases, so a stale golden (or a
# re-capture that dropped them) reddens here by name. Designed-red until the
# re-capture lands the Swift rows; the equality arm above is the generic backstop.
# Resolved ENGINE-KEYED through the lib SNAPSHOT (cf-205 C13): the pair's names moved
# into the three-slot grammar, its wire ids never move.]
SWIFT_GOLDEN_ROWS = {A.lane_name("swift-qwen4-35b-tp1"): "swift-qwen4-35b-tp1",
                     A.lane_name("swift-qwen4-35b-tp2"): "swift-qwen4-35b-tp2"}
SWIFT_GOLDEN_ALIASES = {"swift-qwen4-35b-tp1": A.lane_name("swift-qwen4-35b-tp1"),
                        "swift-qwen4-35b-tp2": A.lane_name("swift-qwen4-35b-tp2")}


def test_golden_carries_the_quick_row():
    """AD-503 C03: the re-captured golden carries exactly one Quick row
    on the Small backend with the reasoning_effort: "none" default and
    the full swift level set. Reads the GOLDEN (not the render), so a
    stale golden that predates the Quick row reddens here by name —
    the re-capture via the CAPTURE recipe above is the only fix."""
    A.require_chart("C03")
    assert GOLDEN.is_file(), "golden not captured (see test_golden_fixture_present)"
    golden = yaml.safe_load(GOLDEN.read_text())
    rows = [e for e in (golden.get("model_list") or [])
            if str(e.get("model_name")) == "Quick"]
    assert len(rows) == 1, f"golden carries Quick ×{len(rows)}, want ×1 (re-capture after C03 lands)"
    row = rows[0]
    params = row.get("litellm_params") or {}
    assert params.get("model") == "hosted_vllm/swift-qwen4-35b-tp1", f"golden Quick model {params.get('model')!r}"
    assert params.get("reasoning_effort") == "none", \
        f"golden Quick reasoning_effort is {params.get('reasoning_effort')!r}, want \"none\""
    info = row.get("model_info") or {}
    assert info.get("reasoning_effort_levels") == ["none", "low", "high", "xhigh"], \
        f"golden Quick levels {info.get('reasoning_effort_levels')!r}, want the full swift set"
    assert "id" not in info, "golden Quick must not carry a model_info.id (single row)"


def test_golden_carries_the_swift_pair():
    """cf-255 C02: the captured golden carries the Swift PAIR — both lane rows at
    their hosted_vllm wire ids and both model_group_alias mappings. The pin reads
    the golden file directly (the re-capture's committed bytes), so it is the
    explicit statement of what the render must contain. The row names resolve
    ENGINE-KEYED through the lib SNAPSHOT, so from cf-205 C13 this arm is
    designed-red naming C13 until the golden re-capture carries the finals."""
    A.require_chart("C02")
    assert GOLDEN.is_file(), "golden not captured (see test_golden_fixture_present)"
    golden = yaml.safe_load(GOLDEN.read_text())
    rows = {str(e.get("model_name")): e for e in (golden.get("model_list") or [])}
    for name, wire in SWIFT_GOLDEN_ROWS.items():
        entry = rows.get(name)
        assert entry is not None, (
            f"cf-255 C02: the golden's model_list has no {name!r} row — re-capture it "
            "through the CAPTURE recipe (designed-red naming cf-205 C13 once the lane "
            "renames land; a stale golden blesses a Swift-less router)")
        assert str((entry.get("litellm_params") or {}).get("model", "")).endswith(wire), (
            f"cf-255 C02: golden {name} model is {(entry.get('litellm_params') or {}).get('model')!r}, "
            f"want the hosted_vllm/{wire} wire id")
    aliases = (golden.get("router_settings") or {}).get("model_group_alias") or {}
    for public, lane in SWIFT_GOLDEN_ALIASES.items():
        assert aliases.get(public) == lane, (
            f"cf-255 C02: the golden's model_group_alias[{public!r}] is {aliases.get(public)!r}, "
            f"want {lane!r} — the re-capture must carry the pair's aliases")
