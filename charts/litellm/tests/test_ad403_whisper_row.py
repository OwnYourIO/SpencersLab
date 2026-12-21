# AD-403 C02 contract (litellm side): the whisper-large-v3 model_list row.
# Ruling Q5 fixes the shape — `openai/whisper-large-v3` on the in-cluster
# gpu-llama-swap hop, no api_key on the internal leg — so MinusPod can reach
# transcription through this front with its virtual key. Written before the
# dev edit: the whisper arm is designed-red until C02 lands.
#
# The preservation arm compares against the C02 golden (parity contract
# test_config_golden.py owns): a pre-existing model_name lost in the C02 edit
# reddens here by name — AC 2's "additions only inside model_list".

from __future__ import annotations

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

WHISPER_MODEL = "openai/whisper-large-v3"
WHISPER_API_BASE = "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"
GOLDEN = A.GOLDEN_DIR / "config.yaml"


def _whisper_rows(cfg):
    return [r for r in A.model_list(cfg)
            if str(r.get("litellm_params", {}).get("model", "")) == WHISPER_MODEL]


def test_whisper_row_present_and_shaped():
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    cfg = A.rendered_config()
    rows = _whisper_rows(cfg)
    assert len(rows) == 1, (
        f"expected exactly one {WHISPER_MODEL} row in model_list, got {len(rows)} "
        "— the C02 whisper row has not landed")
    row = rows[0]
    assert row.get("model_name") == "whisper-large-v3", (
        f"whisper row model_name is {row.get('model_name')!r}; clients address "
        "it through that key (Q5 spelling)")
    params = row["litellm_params"]
    assert params.get("api_base") == WHISPER_API_BASE, (
        f"api_base {params.get('api_base')!r} is not the ruled in-cluster "
        f"gpu-llama-swap hop ({WHISPER_API_BASE})")
    assert str(params.get("api_key", "")) in ("none", ""), (
        "the internal litellm→llama-swap leg must carry no api_key (Q5)")


def test_existing_rows_survive_the_landing():
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    if not GOLDEN.is_file():
        pytest.skip("golden not captured (test_config_golden.py owns it)")
    golden = yaml.safe_load(GOLDEN.read_text())
    lost = ({r.get("model_name") for r in A.model_list(golden)}
            - {r.get("model_name") for r in A.model_list(A.rendered_config())})
    assert not lost, f"pre-existing model_list rows lost vs the golden: {sorted(lost)}"