# AD-437 C26 fleet build (agent-test): the voice/embed entries in the
# radiance-swift-tp1 release's `models:` list (W7900-only, embed 4B).
#
# Grades chunks/C26.md AC1/AC3 from the parsed services values and the
# rendered fleet config: four entries in order (swift pin first, then
# ASR/breeze/embed-4B flex — [AD-437 C29/C30, dated 2026-12-23: ming
# moved off this fleet to glimmer-q4-tp2 and breeze fills priority 80],
# every entry TP1/bf16 with its ruled window and seqs, all four lfsSha
# pins, the single 1-W7900 claim, and the rendered fetch/serve FORMs
# carrying all four packs. The LiteLLM bare rows are graded in
# charts/litellm/tests/test_ad437_c26_bare_rows.py.

from __future__ import annotations

import pytest
import yaml

import radiance_testlib as R

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

LANE = R.SWIFT_APP_NAME
REQUIRED = ("RADIANCE_MODEL_PATH", "RADIANCE_SERVED_ID", "RADIANCE_TP",
            "RADIANCE_MAX_MODEL_LEN", "RADIANCE_KV_CACHE_DTYPE")


def test_c26_fleet_entries_are_four_in_order_with_the_required_five():
    """AC1: exactly four entries — swift pin first (priority 100), then
    the three flex entries at 90/80/70 — each carrying the five required
    fields plus a fetch sub-map."""
    entries = R.fleet_entries(LANE)
    assert entries is not None and len(entries) == 4, (
        f"{LANE} carries {entries!r}, want the four-entry fleet")
    assert [e["RADIANCE_SERVED_ID"] for e in entries] == [
        R.SWIFT_SERVED_ID, "qwen3-asr-1.7b", "breeze-tts-2", "qwen3-embedding-4b"], (
        f"fleet order {[e.get('RADIANCE_SERVED_ID') for e in entries]}, want swift first, then ASR/breeze/embed-4B (C30)")
    assert entries[0].get("pin") is True and entries[0].get("priority") == 100 \
        and "flex" not in entries[0], f"swift entry knob drifted: {entries[0]}"
    for entry, want in zip(entries[1:], R.FLEET_FLEX_ENTRIES):
        assert entry.get("flex") is True and entry.get("priority") == want["priority"] \
            and "pin" not in entry, f"flex entry knob drifted: {entry}"
    for entry in entries:
        assert all(k in entry for k in REQUIRED), (
            f"entry {entry.get('RADIANCE_SERVED_ID')!r} lacks required fields: {sorted(set(REQUIRED) - set(entry))}")
        assert set(entry["fetch"]) == {"lfsSha", "url", "marker"}, (
            f"entry {entry.get('RADIANCE_SERVED_ID')!r} fetch shape drifted: {entry.get('fetch')!r}")


def test_c26_flex_entries_carry_the_ruled_bytes():
    """AC1: the three flex entries carry their R6-grounded pack facts —
    TP1, bf16, windows 4096/2048/40960, seqs 8/8/32, lfsSha pins
    (C30: breeze window 2048, seqs 8 directly per owner ruling OQ3)."""
    entries = R.fleet_entries(LANE)[1:]
    for entry, want in zip(entries, R.FLEET_FLEX_ENTRIES):
        assert entry["RADIANCE_MODEL_PATH"] == want["model_path"], (
            f"{want['served_id']} pack path {entry['RADIANCE_MODEL_PATH']!r}")
        assert entry["RADIANCE_TP"] == "1", f"{want['served_id']} is TP1-only"
        assert entry["RADIANCE_KV_CACHE_DTYPE"] == "bf16", (
            f"{want['served_id']} first-boot dtype is bf16 (plugin refuses i4r/i6r)")
        assert entry["RADIANCE_MAX_MODEL_LEN"] == want["max_model_len"], (
            f"{want['served_id']} window {entry['RADIANCE_MAX_MODEL_LEN']!r}, want {want['max_model_len']!r}")
        assert entry["RADIANCE_MAX_NUM_SEQS"] == want["max_num_seqs"], (
            f"{want['served_id']} seqs {entry['RADIANCE_MAX_NUM_SEQS']!r}, want {want['max_num_seqs']!r}")
        assert entry["fetch"]["lfsSha"] == want["lfs_sha"], (
            f"{want['served_id']} lfsSha pin drifted: {entry['fetch']['lfsSha']!r}")
        assert entry["fetch"]["url"] == want["url"], (
            f"{want['served_id']} fetch url drifted: {entry['fetch']['url']!r}")


def test_c26_swift_entry_preserves_its_prior_bytes():
    """AC1: the swift entry keeps the fourteen fields its env list
    formerly carried (the profile's projection), plus pin/priority."""
    entry = R.fleet_entries(LANE)[0]
    assert entry["RADIANCE_MODEL_PATH"] == R.SWIFT_MODEL_PATH
    assert entry["RADIANCE_TP"] == R.SWIFT_TP
    assert entry["RADIANCE_MAX_MODEL_LEN"] == str(R.SWIFT_CTX)
    assert entry["RADIANCE_KV_CACHE_DTYPE"] == R.SWIFT_KV_DTYPE
    assert entry["RADIANCE_MAX_NUM_SEQS"] == R.SWIFT_MAX_NUM_SEQS
    assert entry["RADIANCE_PREFIX_CACHE_MIB"] == R.SWIFT_PREFIX_CACHE_MIB
    assert entry["RADIANCE_PREFIX_CACHE_TTL"] == R.SWIFT_PREFIX_CACHE_TTL
    assert entry["RADIANCE_NGRAM_PLACEMENT"] == R.SWIFT_NGRAM_PLACEMENT
    assert entry["RADIANCE_NUM_SPECULATIVE_TOKENS"] == R.SWIFT_NUM_SPECULATIVE_TOKENS
    assert entry["fetch"]["lfsSha"] == R.SWIFT_PACK_LFS_SHA
    assert entry["fetch"]["url"] == R.SWIFT_PACK_URL
    # Absences stay contract: no TP wire, rope, placement, or host pool.
    for absent in ("RADIANCE_TP_WIRE", "RADIANCE_ROPE_SCALING", "RADIANCE_PLACEMENT",
                   "RADIANCE_HOST_POOL_MIB", "RADIANCE_KV_RESIDENT"):
        assert absent not in entry, f"swift entry gained {absent} — an inert lever, not a ruling"


@helm_skip
def test_c26_rendered_fleet_config_and_fetch():
    """AC1 render: the composed config carries all four entries with
    pin/flex/priority, and the fetch FORM stages all four packs."""
    rendered = R.lane_rendered_config(LANE)
    res = R.fleet_config_check(LANE, rendered)
    assert not res["missing"] and not res["extra"] and not res["dupes"], (
        f"fleet render diverges from its authored entries: {res}")
    docs, _raw = R.render_lane(LANE)
    hit = R.init_script_from_render(docs)
    assert hit is not None, "no fetch FORM in the fleet render"
    script = hit[2]
    for entry in R.fleet_entries(LANE):
        assert f'PACK="{entry["RADIANCE_MODEL_PATH"]}"' in script, (
            f"fetch FORM never stages {entry['RADIANCE_SERVED_ID']}")
        assert entry["fetch"]["lfsSha"] in script, (
            f"fetch FORM never verifies {entry['RADIANCE_SERVED_ID']} against its lfsSha")


def test_c26_single_w7900_claim_and_replicas():
    """AC3: the fleet release still claims exactly 1 W7900 (request =
    limit) and runs 1 replica — co-residency is one pod, not two."""
    block = R.lane_block(LANE)
    controller = block["app-template"]["controllers"]["radiance"]
    assert controller["replicas"] == 1, f"fleet replicas {controller['replicas']}, want 1"
    resources = controller["containers"]["radiance"]["resources"]
    assert resources["requests"]["amd.com/gpu-w7900"] == "1", (
        f"W7900 request {resources['requests']}, want exactly 1")
    assert resources["limits"]["amd.com/gpu-w7900"] == "1", (
        f"W7900 limit {resources['limits']}, want exactly 1 (kubelet rejects requests != limits)")


def test_c30_breeze_is_the_priority_80_flex_entry_between_asr_and_embed():
    """AD-437 C30 AC1: breeze-tts-2 sits third in the swift fleet —
    flex 80, TP1, window 2048, seqs 8, bf16, nuvoid clone-pack oid
    87aad170… — the receipt-probe shape, not a guaranteed load."""
    entries = R.fleet_entries(LANE)
    assert len(entries) == 4, f"{LANE} carries {len(entries)} entries, want 4"
    breeze = entries[2]
    assert breeze.get("RADIANCE_SERVED_ID") == "breeze-tts-2"
    assert breeze.get("flex") is True and breeze.get("priority") == 80 \
        and "pin" not in breeze, f"breeze knob drifted: {breeze}"
    assert breeze.get("RADIANCE_MODEL_PATH") == "/models/radiance/breeze-tts2-bf16-clone.rad"
    assert breeze.get("RADIANCE_TP") == "1"
    assert breeze.get("RADIANCE_MAX_MODEL_LEN") == "2048"
    assert breeze.get("RADIANCE_MAX_NUM_SEQS") == "8"
    assert breeze.get("RADIANCE_KV_CACHE_DTYPE") == "bf16"
    fetch = breeze.get("fetch") or {}
    assert fetch.get("lfsSha") == \
        "87aad17099a1acef241a7c2633109d918f01db879ad7de6b7d23a681860d1a75", \
        f"breeze fetch oid drifted: {fetch!r}"
    assert fetch.get("url") == \
        "https://huggingface.co/nuvoid/radiance-breeze-tts2-bf16-clone/resolve/main/breeze-tts2-bf16-clone.rad"
    assert fetch.get("marker") == "/models/radiance/.staged-$LFS_SHA"
    # Ming is gone from this fleet — it lives on glimmer-q4-tp2 (C29).
    assert "ming3-tts-0.5b" not in [e.get("RADIANCE_SERVED_ID") for e in entries]