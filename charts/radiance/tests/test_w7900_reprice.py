# cf-161 C04 Tests bullet 4 — the memory re-price guard (Q6 "compute and go"
# ruling 2026-11-30). The two TP1 lanes repoint onto the 48 GB W7900; every
# memory/receipt number for them ships COMPUTED, with the lane's first boot on
# target as the receipt (RESEARCH §6 confidence 2/10 — NO throughput figure
# may be encoded into a profile or NOTES, so this suite encodes none either).
# What it guards is the VALUE SHAPE, both directions:
#   - the receipt-gate M bar exists per repointed lane and resolves through the
#     gate's own two-part law (chart FORM fallback + lane env override) — an
#     unresolvable bar is a refusal, never a pass-on-absence (D49);
#   - each lane's authored kv (i8, authored by C02) survives untouched: C04's
#     M-bar derivation CONSUMES the passed-in kv, it does not re-decide it;
#   - each repointed lane's memory-shape bytes carry a stated W7900 / 48 GB
#     host premise (the cf-160 Q9 host-premise restatement C04 owes). While a
#     lane silently carries its 32 GB / R9700-era figures with no restated
#     premise, the premise legs stay RED — designed-reds naming C04-dev; if a
#     premise appears WITHOUT the pool move, the identity suite's claim legs
#     refuse the other way. A dated keep-with-rationale sentence naming the
#     W7900 satisfies the premise without moving a value (the ruling prices by
#     first boot, so a computed-unchanged figure is legal when it says so).
#
# Run per-directory: python3 -m pytest charts/radiance/tests -v

from __future__ import annotations

import re

import pytest
import yaml

import radiance_testlib as R
import receipt_gate as RG

_ok, _reason = R.helm_ready()
helm_skip = pytest.mark.skipif(not _ok, reason=_reason)

# The W7900 host-premise pair every repointed lane's region must carry once
# C04 lands: the pool token (case-insensitive, word-bounded) and the 48 GB
# card figure. Deliberately loose on PROSE (dev words the restate), strict on
# the two facts being NAMED beside the lane's own bytes.
_PREMISE_POOL = re.compile(r"(?i)\bw7900\b")
_PREMISE_CARD = re.compile(r"(?i)48\s*(?:GB|GiB|GDDR6?)\b")


def _services_doc() -> dict:
    return yaml.safe_load(R.SERVICE_VALUES.read_text())


@helm_skip
def test_c04_receipt_gate_bars_cover_both_repointed_lanes():
    """C04 AC4 (bar-present half): every repointed TP1 lane is a gate lane and
    its M bar resolves as a positive integer through the gate's own law (the
    chart FORM fallback, the lane's RADIANCE_MAX_NUM_SEQS env as override).
    GREEN today and it must STAY green through C04: the bar is seqs-shaped,
    so the card swap must not silently drop a lane from the gate or poison a
    bar (an unverified bar is the pass-on-absence class, D49). The M figure
    ITSELF is boot-printed — this leg never encodes a capacity number."""
    assert set(R.TP1_LANE_NAMES) <= set(RG.LANES), (
        f"C04 AC4: the receipt gate's lane tuple {RG.LANES} does not cover both repointed "
        f"TP1 lanes {R.TP1_LANE_NAMES} — a lane outside the gate has no M bar at all"
    )
    chart_text = R.chart_values_text()
    doc = _services_doc()
    for lane in R.TP1_LANE_NAMES:
        bar, err = RG.lane_max_num_seqs(lane, chart_text, doc)
        assert err is None and isinstance(bar, int) and bar > 0, (
            f"C04 AC4: the M bar for repointed lane {lane} does not resolve (bar={bar!r}, "
            f"refusal={err!r}) — the first-boot receipt has no machine-decided threshold "
            "to be judged against (D49: absence is not a pass)"
        )


@helm_skip
def test_c04_repointed_lanes_still_author_their_kv_input_as_given():
    """C04 KV INTERACTION NOTE (owner 2026-11-30): the TP1 lanes take their kv
    as the passed-in input authored by C02 (i8); C04 does NOT touch or
    re-decide it — the M-bar derivation consumes the value as given. GREEN
    today; a re-freeze that drifts the lane's rendered kv dtype while
    repricing memory reddens HERE with a named reason (kv stays C02's law)."""
    for lane in R.TP1_LANE_NAMES:
        leaves, _ = R.config_walk(R.lane_rendered_config(lane)["cfg"])
        hits = leaves.get("kv-cache-dtype", [])
        want = R.LANE_KV_AUTHORED[lane]
        assert len(hits) == 1 and hits[0][1] == want, (
            f"C04 kv-interaction note: {lane} renders kv-cache-dtype {hits!r}, want the single "
            f"C02-authored input {want!r} — C04 reprices MEMORY for the W7900; the kv channel "
            "stays exactly as C02 authored it"
        )


def test_c04_q27_lane_restates_the_w7900_host_premise():
    """C04 Tasks (memory re-pricing / cf-160 Q9 host-premise restatement) for
    radiance-q27. Designed-RED at authoring: the lane region still speaks its
    memory shape on the R9700 premise and never names the W7900 or the 48 GB
    card — the restated premise (and with it, the computed re-price or a dated
    keep-with-rationale) is C04-dev's byte. The lane's Guaranteed memory pair
    must survive the restatement (re-prices may reshape figures, never drop
    the request==limit pair).
    [2026-12-07 cf-161 D39-B, dated: owner ruling B ("Do 20GB") REPLACED the
    uniform reading for q27 — requests 20Gi / limits 40Gi, the fleet's first
    ruled SPLIT (Burstable by ruling; the trio-scope amendment moves -tp2/-i4r
    the same way in a follow-on DEV micro-lane — their uniform cells re-pin on
    the next test-lane touch). This leg stays symmetry-aware and DERIVED: each
    side is pinned to its OWN Q9_PAIR_TABLE column, so a re-price may still
    reshape figures only through the table — and the q27 trio siblings hold
    uniform pairs until the amendment lands, each through its own row.]"""
    text = R.lane_region_text(R.Q27_APP_NAME)
    assert _PREMISE_POOL.search(text) and _PREMISE_CARD.search(text), (
        "cf-161 C04 AC4: radiance-q27's lane region carries no W7900 / 48 GB host premise — "
        "the memory numbers still ride the 32 GB R9700 framing silently. C04-dev re-states the "
        "cf-160 Q9 host-premise lines for the W7900 (computed per Q6; the first boot prints "
        "the receipt). This leg reads only that the NEW premise is NAMED beside the lane; "
        "which figure the re-derive lands on is dev's computed call, not pinned here."
    )
    block = R.lane_block(R.Q27_APP_NAME)
    res_maps = []

    def _find(node):
        if isinstance(node, dict):
            for k, v in node.items():
                if k in ("requests", "limits") and isinstance(v, dict):
                    res_maps.append((k, v))
                else:
                    _find(v)
        elif isinstance(node, list):
            for item in node:
                _find(item)

    _find(block)
    # [2026-12-07 D39-B, dated: the uniformity law `len(set(pairs)) == 1` named
    # the PRE-split pair; the table now spells q27 (20Gi, 40Gi) — per side.]
    ruled_req, ruled_lim = R.Q9_PAIR_TABLE[R.Q27_APP_NAME]
    req_mem = {v.get("memory") for k, v in res_maps if k == "requests" and v.get("memory")}
    lim_mem = {v.get("memory") for k, v in res_maps if k == "limits" and v.get("memory")}
    assert req_mem == {ruled_req} and lim_mem == {ruled_lim}, (
        f"C04 AC4: radiance-q27's authored memory sides {sorted(req_mem | lim_mem)} do not "
        f"resolve to the ruled pair {ruled_req!r}/{ruled_lim!r} (Q9_PAIR_TABLE, the single source "
        "the roster T2 binds) — [2026-12-07 D39-B] the pair is a ruled SPLIT, requests 20Gi beside "
        "the 40Gi cgroup ceiling; a figure moved off its own column is drift, re-prices reshape "
        "the TABLE (with its ruling), never a silent byte"
    )


@helm_skip
def test_c04_flash_tp1_memory_shape_is_repriced_not_silent():
    """C04 Tasks (memory re-pricing) for radiance-flash-tp1, the lane that
    SHIPS card-shaped memory bytes (kv-resident mirror, expert host pool —
    radiance-q27 ships neither; its premise is prose-only). Two arms:
    (a) the shipped numbers stay PRESENT and integer — a re-price may reshape
    them, silently dropping one is the pass-on-absence class (D49);
    (b) the lane region names the W7900 / 48 GB premise, so it can never
    silently carry the 32 GB-era figures (kv-resident 32768 is the 32 GB card
    era's number, the values comment says so in terms). Designed-RED at
    authoring on arm (b): the premise byte is C04-dev's."""
    text = R.lane_region_text(R.FLASH_TP1_APP_NAME)
    assert _PREMISE_POOL.search(text) and _PREMISE_CARD.search(text), (
        "cf-161 C04 AC4: radiance-flash-tp1's lane region carries no W7900 / 48 GB host premise "
        "— its shipped memory bytes (kv-resident mirror, expert host pool) still ride the 32 GB "
        "R9700 single-card framing SILENTLY. C04-dev re-prices them for the 48 GB W7900 (Q6 "
        "computed) or keeps a figure with a dated, W7900-named rationale; either way the new "
        "card premise must be named beside the bytes. No capacity/throughput figure is pinned "
        "here — the first boot prints that receipt (RESEARCH §6, confidence 2/10)."
    )
    leaves, _ = R.config_walk(R.lane_rendered_config(R.FLASH_TP1_APP_NAME)["cfg"])
    for key in ("kv-resident", "host-pool-mib"):
        hits = leaves.get(key, [])
        assert len(hits) == 1 and str(hits[0][1]).isdigit() and int(hits[0][1]) > 0, (
            f"C04 AC4: {R.FLASH_TP1_APP_NAME}'s rendered config lost its {key} figure "
            f"({hits!r}) — the re-price reshapes memory numbers for the W7900, it never drops "
            "them into engine default by silence (absence is not a pass, D49)"
        )


def test_c04_no_lane_marked_up_for_the_w7900_move():
    """C04 Tasks / AC4 (last clause): NO W7900 lane comes UP in this commit —
    UP is a separate owner Deployment step after the accepted receipt print.
    Both repointed lanes must still render RESTING (replicas 0 in the shipped
    block). GREEN today (both lanes rest); if C04's values edit flips a
    replica, this refuses the commit's shape.
    [2026-12-08 cf-161 D40, dated rider — the admitted exception is the RULED
    default, derived, never named: the eighth lane (radiance-q435) ships at
    replicas 1 by the owner's dated BOOT-NOW ruling (DECISIONS D40), and the
    single authority for "which lanes boot" is R.D29_DEFAULT_REPLICAS — the same
    table the render-replicas law (test_c03_generic_shell) and the resting-lane
    battery read. So each TP1 lane must ship at its OWN ruled default: a lane
    whose ruling says 0 that arrives at 1 is exactly the drift this leg was
    written to refuse (a hand-flipped replica riding a re-price commit), and it
    still reddens. What changed is only that one lane's ruling is now 1.]
    [2026-12-08 cf-161 D42, dated: that lane's ruling is 1 no longer — the park put
    radiance-q435 back to replicas 0, so the table admits NO exception today and the
    leg refuses any W7900 lane that arrives UP. The derivation is what makes that
    true without an edit here: re-booting any of the three is a row in
    D29_DEFAULT_REPLICAS first, never a value in this file.]
    [2026-12-08 cf-161 D46 owner ruling, dated: the ruled row is 1 again for
    radiance-q435 ("set the scale for q435 to 1"), so this leg admits exactly that
    one W7900 exception and still refuses any OTHER lane arriving UP — including the
    two rows that must keep resting. No byte here moves: the derivation is the
    point.]"""
    for lane in R.TP1_LANE_NAMES:
        block = R.lane_block(lane)
        assert isinstance(block, dict), f"C04: no {lane}: block to read the resting bit"
        raw = yaml.safe_dump(block)
        doc = block.get("app-template") or {}
        controllers = doc.get("controllers") or {}
        replicas = [c.get("replicas") for c in controllers.values() if isinstance(c, dict)]
        ruled = R.D29_DEFAULT_REPLICAS.get(lane, 0)
        assert all(r in (ruled, 0, None) for r in replicas), (
            f"C04 AC4: {lane} ships replicas {replicas!r} with the W7900 move, its ruled default "
            f"being {ruled!r} (raw hint: {raw[:120]!r}); a W7900 lane may ship UP only where the "
            "owner's ruled-defaults table says so (D29/D40 boot-now) — lane-UP otherwise waits for "
            "the owner's first-boot receipt (Q6 compute-and-go posture)"
        )
