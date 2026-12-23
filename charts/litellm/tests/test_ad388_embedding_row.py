# AD-388 C04 contract: the LiteLLM embedding row. The owner ruling (DECISIONS
# 2026-12-19) seats the rung on the gpu box; this chart gains ONE model_list
# row in the documented OpenAI-Compatible-Embeddings shape — `model:
# openai/<served-id>` + `api_base` at the gpu llama-swap front — coexisting
# with the chat rows as its own routing group, no model_info marker required
# (RESEARCH finding 3). Row NAMING is the dev-time pick (ruling: bare
# served-id vs lane:/emb: grammar), so the assertions are shape-based: the
# suffix behind the prefix is the enabled rung's id, the api_base is the gpu
# llama-swap front, and the chat surface is untouched.
#
# The chat-preservation arm compares against the C02 golden (the parity
# contract test_config_golden.py owns): green at test-write time, and the
# golden re-capture that accompanies the landing must keep every hosted_vllm
# row — a chat row lost in the re-capture reddens here by name.

from __future__ import annotations

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

EMBED_ID = "qwen3-embedding-0.6b"
GOLDEN = A.GOLDEN_DIR / "config.yaml"


def _embedding_rows(cfg):
    return [r for r in A.model_list(cfg)
            if str(r.get("litellm_params", {}).get("model", "")).startswith("openai/")]


def test_embedding_row_present_and_shaped():
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    cfg = A.rendered_config()
    rows = _embedding_rows(cfg)
    # AD-403 C02 (Q5, dated): the openai/-prefixed surface is keyed on the
    # SANCTIONED identities (the C04 embedding row + the AD-403 whisper row,
    # shape owned by test_ad403_whisper_row.py), never the bare prefix — and
    # any row on that prefix outside the two identities still reddens here.
    embeds = [r for r in rows if A.is_c04_embedding(r)]
    assert len(embeds) == 1, (
        f"expected exactly one C04 embedding row, got {len(embeds)} — the "
        "embedding row has not landed or its identity moved")
    unaccounted = [r for r in rows
                   if not A.is_c04_embedding(r) and not A.is_ad403_whisper(r)
                   and not A.is_c26_fleet_bare_row(r)
                   and not A.is_c31_tier_group_row(r)]
    assert not unaccounted, (
        f"unaccounted openai/-prefixed rows: "
        f"{[r.get('model_name') for r in unaccounted]} — the sanctioned surface "
        "is the embedding + AD-403 whisper + AD-437 C26 fleet bare + C31 "
        "tier-group identities, nothing else")
    row = embeds[0]
    params = row["litellm_params"]
    served = str(params["model"]).removeprefix("openai/")
    assert served == EMBED_ID, (
        f"the embedding row serves {served!r}; the ruled seat is the "
        f"{EMBED_ID} rung on the gpu box")
    assert isinstance(row.get("model_name"), str) and row["model_name"], (
        "the row has no model_name — clients address it through that key")
    api_base = str(params.get("api_base", ""))
    assert api_base.endswith("/v1") and "llama" in api_base, (
        f"api_base {api_base!r} is not the gpu llama-swap front (…/v1)")


def test_chat_rows_survive_the_landing():
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    if not GOLDEN.is_file():
        pytest.skip("golden not captured (test_config_golden.py owns it)")
    golden = yaml.safe_load(GOLDEN.read_text())
    def hosted(cfg):
        return {r.get("model_name") for r in A.model_list(cfg)
                if str(r.get("litellm_params", {}).get("model", "")).startswith("hosted_vllm/")}
    lost = hosted(golden) - hosted(A.rendered_config())
    assert not lost, f"hosted_vllm chat rows lost vs the golden: {sorted(lost)}"