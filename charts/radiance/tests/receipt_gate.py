"""D8 pre-authored receipt gate — bug-radiance-27b-context-window (2026-11-23).

ONE artifact, per D8: the owner-run command block + the item set + the closing
gate, so a lane-count change lands in both. The owner runs the block ONCE at
the scale act (post-C02 merge, the pods back up); C04 runs gate() against the
logs the block wrote and closes PROVISIONAL **only if every item is present on
every lane** — parent-D49: a gate which can pass on absence is not a gate.
Absence is never a pass: a missing log file, a missing item line, and a
block-detected FAIL/MISMATCH marker are all named in the diagnostic.

Shape law (plan OQ 1-5, PRINT-PENDING): the block's greps are best-effort
against the DOCUMENTED print shapes (the cf-143 boot print's "kv: the pool
backs N% of the worst case … M full-length sessions" line, the /diagnostics
echo); the MARKER lines it emits are the deterministic carriers and the embedded
raw lines are the quoted receipts. The gate is shape-independent: it passes on
an OK marker with embedded evidence, and nothing else — the first owner run
calibrates the greps, the anti-drift property does not depend on them.

Logs live in tests/radiance-receipt/ — deliberately NOT under
charts/radiance/tests/evidence/ (the C03 pin covers evidence/; a receipt log
there would break it).

Fit adjudication (the 2026-11-23 gate-fix round — the pre-fix gate certified
item 3 by the PRESENCE of the pool-backs line and parsed the M figure for
fn only, which let a non-fn lane's 4-session pool at 75% of the worst case
pass: an unguarded completeness gate on an unobserved value is the D49
class, in the artifact whose job is to catch it):
  MACHINE-DECIDED (a refusal keeps PROVISIONAL open):
  - every item present on every lane (absence is never a pass, D49);
  - a block-detected FAIL/MISMATCH marker;
  - EVERY lane: the pool-backs line's M figure parses and M >= that lane's
    configured --max-num-seqs. The bar is resolved PER LANE (2026-11-feat-
    radiance-fp8v4-lane D-16/owner R2 made --max-num-seqs per-lane data; the
    cf-161 seqs re-anchor puts EVERY lane back on the shipped fallback 8 — the
    authored-5 split never landed on this branch. [2026-12-02: superseded for
    radiance-i4r alone by the admission ruling — D24 — its authored
    RADIANCE_MAX_NUM_SEQS is exactly the lane-env override this law reads,
    12 at that ruling and 20 since [2026-12-03, D26: the session-cap ruling
    raised the lane's env 12 -> 20; wording re-pin only, this bar law reads
    the env and never the digit], 8 again with the [2026-12-05 D34] env
    retirement — era list complete]); the five no-env lanes compose the fallback
    8 now; [2026-12-05 D35, dated: two capped lanes author 4, the six-lane count
    above is era] [2026-12-06 cf-161 D37, dated: the two capped lanes author 3
    now — the cap step moved both envs 4 -> 3 and both bars follow to 3; the
    five no-env lanes and the fallback 8 above stand],
    reading the chart's
    FORM fallback overridden by that lane's RADIANCE_MAX_NUM_SEQS env from the
    service values — so a FORM ruling moves the fallback and a lane env moves
    that one lane's bar; an unreadable fallback, a missing flag, or a
    non-integer lane env is a REFUSAL for that lane, never a fallback to a
    hardcoded 8 (an unverified bar is the pass-on-absence class, D49). Two
    lanes carrying different bars is the DESIGNED state, not an ambiguity;
  - fn ONLY (D9(b)'s eight-admitted count, restored by the cf-161 re-anchor
    after D-16's five, which tracked U-6's per-lane 5): the eight-admitted-
    sessions smoke, all 2xx — Radiance warns rather than refuses on an under-
    funded pool, so "serves fewer than the configured seqs" is a SILENT failure
    mode and the smoke is its loud check.
  OWNER-READ (a warning — surfaced and attributable, never a refusal):
  - EVERY lane: N% < 100 (or the N% figure absent). The funding margin is
    the owner's judgment; the gate records and surfaces it, it does not
    price it. A PASS certifies the machine bar and the presence — it is
    NOT a fit certification.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

import yaml

# The five ruled lanes, in ladder order — the block and the gate share this
# tuple (D8: a lane-count change lands in both). The fifth joins as
# radiance-q27-i4r (cf-161 C03 re-freeze of U-6's fp8v4 slot, dated: rebased
# onto the gpu home, the smaller-KV input authored as lane data — the gate
# does not read the kv channel, its machine bar is the seqs law alone).
LANES = (
    "radiance",            # fn-TP2 — seqs rides the shipped fallback (bar per lane); smoke at the fallback
    "radiance-q27",        # 27b-TP1 — seqs fallback
    "radiance-flash-tp1",  # flash-TP1 — seqs fallback. [2026-12-13 owner ruling D-P41, dated: serves 524288
    #                        via an authored RADIANCE_ROPE_SCALING yarn:2 — the fleet's SECOND rope byte, same
    #                        extension the long-context lane ships; boot-print-adjudicated, PARKED, boot owner leg.]
#                        [2026-12-13 cf-205 D-P44 owner ruling, dated: boots BY RULE at replicas 1 — the
#                        boot-state switch's 110+-class boot. "PARKED, boot owner leg" above is the D-P41
#                        landing record; the receipt is owed at the sync that lands the switch (the D46
#                        q435 precedent). Held set and bar unchanged — membership is boot-independent.]
    "radiance-q27-tp2",    # 27b-TP2 — seqs fallback
    "radiance-q27-i4r",    # 27b-TP2 + authored i4r KV — seqs fallback (the D-20 seqs story re-anchored: see below)
    "radiance-i4r",        # flash TP2 + authored i4r KV (cf-161 rework C03) — authored seqs 20 (owner 2026-12-02 admission ruling 12, raised to 20 by the 2026-12-03 D26 session-cap ruling). [2026-12-05 D34, dated: the capacity ruling back to 8 RETIRED that env line — fallback-equal authors nothing (the ENV_DEFAULTED/D-20 law) — the 12/20 wordings above were the lane's only env-authoring window at that point. [2026-12-05 D35, dated: the capacity cap RE-AUTHORED this lane's env at 4 — below the fallback, so the ENV_DEFAULTED law requires the line again; the bar resolves to 4 THROUGH that env while the five no-env lanes ride the fallback 8. The read-don't-write law (D-16) is untouched — author a lane env and its bar follows, never the reverse. [2026-12-06 cf-161 D37, dated: the cap steps 4 -> 3 — env and bar both move to 3 by the same law; the era chain above is unchanged.]]]
    "radiance-long-context",  # flash TP2 depth lane: i4r KV + 524288 via yarn:2 (cf-161 C04). [2026-12-05 D35, dated: authors RADIANCE_MAX_NUM_SEQS "4" (capacity cap — first authored seqs line, bar resolves to 4 through it) and carries the default-boot replicas (the D29 boot-lane identity moved here)] [2026-12-05 D36, dated: authors RADIANCE_NGRAM_PLACEMENT ram — the default boot IS the fleet's first ram boot — and rides the 120Gi pair (owner CHOICE D36-A)] [2026-12-06 cf-161 D37, dated: the seqs digit above is "3" since the cap step — bar 3 through the same env; the accepted-M-shortfall floor follows the cap to 3 (DECISIONS D37 addendum), floor-4 being the bar-8 era record] [2026-12-06 owner ruling D38, dated: authors RADIANCE_PREFIX_CACHE_MIB "30720" — the park-tier raise, this lane the fleet's only off-family tier (fn, radiance-i4r and the q27 trio keep 16384 by ruling; flash-tp1 authors no tier byte). No bar, band or gate ROW resolves from it: ITEM6 reads the lane's boot log, never a tier digit.] [2026-12-13 cf-205 D-P44 owner ruling, dated: EVICTED to replicas 0 by the boot-state switch — R9700 pair exclusivity funds radiance-swift-tp2's boot, so the D35 default-boot recitation above is the era record. The lane's bar, band and gate ROW are untouched; ITEM6 reads its log whenever the owner next boots it.]
    "radiance-q435",  # [2026-12-08 cf-161 D40 — the EIGHTH release: Qwen4-35B-A3B TP1 on the single-card W7900 pool, iq4r-v4 pack, native 1048576 ctx (no rope), i8 KV, disk ngram (the 19.07 GiB PLE table streams through a bounded row cache — no host-RSS term), park tier 16384, TTL 0, spec depth 0 (drafting off — [2026-12-08 cf-161 D42] moved this byte 2 -> 3 for the DFlash2 power-of-two block law and [2026-12-08 cf-161 D45] moved it 3 -> 0 on the stock-2.7.0 receipt: the one band left refusing is the drafter's own attn_paged (h128 gqa8 window 2048 i8) and libr3d@2.7.0 registers no (h128,gqa8,i8) row at any q_len, so 0 is the only depth whose drafter is never declared — RESEARCH ROUND 12), and hc_write_read off ([2026-12-08 cf-161 D46] authored RADIANCE_HC_WRITE_READ "0" — the fleet's only engine process env: no --hc-* flag exists, so the FORM composes no leaf for it and the bar list never sees it as a config value; it runs the fused hyper-connection pair unfused because libr3d registers that op under its e4m3 geometry only and the mapped tier cannot widen the bf16 hc_norm gain — RESEARCH ROUND 13). seqs UNAUTHORED — the owner's 8 IS the shipped fallback (ENV_DEFAULTED/D-20: a fallback-equal byte authors nothing), so its M bar resolves to the fallback 8 through the FORM like the other no-env lanes. The receipt gate's held band is the LIMIT face 40Gi (requests 24Gi is the reservation; item 4 prices the ceiling — the D39-B held-band law). It joined the held set as a live lane under the D40 boot-now ruling; [2026-12-08 cf-161 D42] parked it at replicas 0 on the boot refusal, and it STAYS held — the gate's job is the log absence either way, and a parked lane has never booted, so its receipt is still owed.] [2026-12-08 cf-161 D46 owner ruling, dated: the lane is booted BY RULE again at replicas 1, so its receipt is owed at the sync that lands this wave rather than at an owner scale act — the load line, the kv tiers and the ready line are the receipts U-61 names.] [2026-12-09 cf-161 D52 owner ruling, dated: the trunk KV class is now i4r (the engine's rotated 4-bit cache — libr3d rows at r3d_rows.cpp:2481/:2529/:2783, boot-safe on gfx1100; the drafter band keeps int8 under a rotated trunk by engine law) — the i8 KV in the D40 recitation above is the landing-era byte. The page cost halves (40.31 -> 20.31 KiB/token), so the boot's kv-tiers line is expected near DOUBLE the i8 boot's 1.57M cached-token print; print adjudicates. The receipt this lane owes now names that shift.] [2026-12-09 cf-161 D54 owner ruling, dated: the lane AUTHORS RADIANCE_MAX_NUM_SEQS "12" ("on the 435 w7900 do 12 lanes" — lanes = CONCURRENT SESSIONS, the max-num-seqs channel) — the 15th env entry, ABOVE the fallback, so the ENV_DEFAULTED/D-20 law requires the byte and the M bar now resolves to 12 THROUGH that env (the D-16 per-lane law; the boot print adjudicates pool-backs M >= 12 against the doubled i4r cache). The "seqs UNAUTHORED ... fallback 8" sentence above is the D40-era record; the lane has left the no-env class the five remaining no-env lanes ride.] [2026-12-13 cf-205 D-P44 owner ruling, dated: EVICTED to replicas 0 by the boot-state switch — the W7900 single card goes to radiance-flash-tp1, so the D46 "booted BY RULE again at replicas 1" above is the era record. Held band, bar and gate ROW unchanged; the lane's receipt stays owed, and while it rests its hop is endpointless (the loud 502).]
    "radiance-q435-tp2",  # [2026-12-10 cf-161 D55 owner rulings 2026-12-09/10 — the NINTH release: the q435 model's TP2 sibling, Qwen4-35B-A3B at world 2 on the two-card amd.com/gpu-r9700 pool (claim 2 of 2: the strictest cell in the roster, one 2/2 lane UP at a time), the iq5r-df2 pack (63.31 GiB — the bf16-PLE rung the 16-bit n-gram ruling is pack-domain for; first boot really fetches, marker-skip after) [2026-12-10 cf-161 D55a owner ruling, dated — that pack clause is the D55-day record: "Ok, I don't want ANY i5 or i6 or 8", scoped "Sorry, just meant for 435, leave i8 in q27 and fn", reverted the quad to the q435 lane's OWN iq4r-v4-df2 file (40.52 GiB, lfs 22a77600…2c43): shared marker, this lane's first boot fetches NOTHING, the face stays 227.60/300 GiB, and the 16-bit ask is VOID for i4 rungs (pack-domain, ROUND 19 [S167]; the runtime is unmoved — the host gather emits bf16 rows either way)], KV i4r at the FAMILY ctx figure 262144 (UNDER the model's trained 1M — the pair geometry prices the window, no rope byte) [2026-12-13 owner ruling D-P39, dated — SUPERSEDED at the SERVE face: this lane now authors RADIANCE_MAX_MODEL_LEN 1048576, the model's NATIVE window — still NO rope byte (native needs no extension); declare-solvable but tight against the buffers, the cf-255 swift-tp2 precedent class at the same geometry; the raw catalog trio keeps the family figure (D-P43); PARKED, boot owner leg. The 262144 pricing above is the D55-era record.], disk ngram (the e4m3 ~19.07 GiB table, q435's file since D55a, streams through the bounded row cache), park tier 16384, TTL 0, spec depth 3 (drafting ON — libr4d registers the drafter's windowed rows the W7900 sibling's libr3d lacks; the DFlash2 block law prices the digit, D42/U-46; the D55 one-edit route to 2 was an iq5r file and is barred too — the choice is 3/7/0), the TP2 wire wht6 (sibling grammar), and NO hc process env (the fused hyper-connection pair is native on RDNA4 — the fleet's hc byte stays radiance-q435's alone). seqs AUTHORED 16 — "on the R9700 tp 2 do 16 lanes" (D54's concurrent-sessions ruling), ABOVE the fallback so the ENV_DEFAULTED/D-20 law commands the byte, and its M bar resolves to 16 THROUGH that env (the D-16 per-lane law; 16 x 262144 ~ 4.2M tokens worst case, the boot print adjudicates) [2026-12-13 D-P39, dated: with the window at native the worst-case arithmetic re-prices to 16 x 1048576 ~ 16.8M tokens — the boot print adjudicates.], the held band is the LIMIT face 40Gi (requests 20Gi — the q27 TP2 class band, the 16 GiB parking tier inside the cgroup; item 4 prices the ceiling) [2026-12-10 cf-161 D57 owner ruling, dated — the band MOVED with the boot: "The TP2 lane actually took a little more ram than it was limited to, so you'll need to increase that." The pod exceeded the 40Gi limit, so the pair is now requests 40Gi / limits 60Gi — the held face this gate reads is 60Gi, the class-band sentence above is the D55-day record; the q27 TRIO keeps its true 20/40; the boot print adjudicates]. PARKED AT LANDING at replicas 0 by the ruling ("that scale=0") — the resting-lane law with NO boot-now exception this time; the gate's job is the log absence either way, and a parked lane has never booted, so its receipt is still owed.]
    "radiance-swift",  # [2026-12-12 cf-255 owner batched-round answers, dated — the TENTH release: the STOCK Swift Qwen4-35B-A3B (ukisai finetune) IQ4R PAIR's TP1 leg, on the single-card amd.com/gpu-w7900 pool (claim 1 of 1, the q435 alternation now FOUR claimants), the djeddyau swift-qwen4-iq4r-v4-bf16ple.rad pack (62,602,891,264 B = 58.30 GiB, lfs f72cfdae…2100 — the repo's own SHA256SUMS confirm it; native MTP block-40 drafter, BF16 PLE table, built on radiance 2.9.0 = the fleet pin), the owner's 1M window on BOTH pair members (no rope — the model is trained that long), KV i4r, disk ngram (the BF16 PLE table streams through the bounded O_DIRECT row cache — no host-RSS term), park tier 16384, TTL 0, spec depth 0 (mirror q435 TP1 — drafting OFF; the native-MTP drafter's depth is boot-print-adjudicated, depth 0 always safe). seqs AUTHORED 12 (mirror q435 D54 — above the fallback, ENV_DEFAULTED/D-20 commands the byte, the D-16 bar resolves to 12 THROUGH that env). The held band is the LIMIT face 40Gi (requests 24Gi — mirror q435 D40-A; item 4 prices the ceiling). PARKED at replicas 0 (disk deferred — boot + PVC expansion are post-review owner legs, DECISIONS cf-255 "disk"); the gate's job is the log absence either way, and a parked lane has never booted, so its receipt is still owed. 58.30 GiB > the 48 GB W7900 VRAM — radiance streams the PLE table; TP1 feasibility is boot-print-adjudicated (a deferred leg, dated risk rider, NOT an AC).]
    "radiance-swift-tp2",  # [2026-12-12 cf-255 owner batched-round answers, dated — the ELEVENTH release: the Swift PAIR's TP2 leg (owner: "2 instances of the deployment tp2 for the R9700s"), the SAME stock Swift model at world 2 on the two-card amd.com/gpu-r9700 pool (claim 2 of 2 — claim-exclusive of every other 2/2 claimant, the pair-exclusivity law), the SAME djeddyau pack byte-for-byte (shared marker — this lane's first boot fetches NOTHING, the q435 pair precedent), KV i4r at the owner's 1M window (the TP2 DIVERGES from the q435-tp2's 262144 family figure and at 1M it is TERMINAL — no context_window_fallbacks hop), disk ngram, park tier 16384, TTL 0, spec depth 3 (mirror q435-tp2 — drafting ON; the native-MTP depth is boot-print-adjudicated), the TP2 wire wht6 (sibling grammar). seqs AUTHORED 16 (mirror q435-tp2 D55 — above the fallback, the D-16 bar resolves to 16 THROUGH that env). The held band is the LIMIT face 60Gi (requests 40Gi — mirror q435-tp2 D57; item 4 prices the ceiling). PARKED at replicas 0 (disk deferred — the resting-lane law with no boot-now exception); its receipt is still owed.] [2026-12-13 cf-205 D-P44 owner ruling, dated: boots BY RULE at replicas 1 — "Swift TP2 (feeds the 30 agents)", ruled over the stock q435-tp2 lane; the parked wording above is the cf-255 landing record. The receipt is owed at the sync that lands the switch, and the cf-255 disk/PVC owner legs ride that boot. Held band 60Gi and the seqs-16 bar are unchanged.] [2026-12-14 cf-269 AD-269, dated: the lane's RADIANCE_PREFIX_CACHE_MIB moved 16384 -> 32768 — the park-tier raise for the W-tier working set (the 16 GiB tier evicted 723 entries / 2892 tokens without a host copy and re-prefilled). swift-tp2 ALONE moved; every sibling keeps its figure (do-not-harmonize, the D38 precedent). The "park tier 16384" sentence above is the pre-raise-era record. No bar, band or gate ROW resolves from it: ITEM6 reads the lane's boot log, never a tier digit. The +16 GiB against the 60Gi ceiling is boot-print-adjudicated (the plan's Q1 rider).]
)

FN_LANE = "radiance"
# The PER-LANE served-context authority (cf-161 C01 AC6, Spec B): the figure
# each lane's item 1 must show and each near-full ask derives from — a
# per-lane table, never a fleet constant. The retired single-figure shape
# (EXPECTED_SERVED) was read by nothing while the block hard-wired the digit;
# C01 makes the table the law: the block's fourth spec field is checked
# against it at import, and the item-9 tooth resolves through lane_ctx(). A
# different-context lane joins with its OWN row in its own wave, co-moving
# with its LANES entry.
LANE_CONTEXT = {
    "radiance": 262144,
    "radiance-q27": 262144,
    # [2026-12-13 owner ruling D-P41, dated: 262144 -> 524288 — the lane authors
    # RADIANCE_ROPE_SCALING yarn:2 beside the moved LEN (the fleet's SECOND rope
    # byte, same extension the long-context lane ships). PARKED, boot owner leg;
    # testlib's LANE_CONTEXT row and the spec co-move.]
    "radiance-flash-tp1": 524288,
    "radiance-q27-tp2": 262144,
    "radiance-q27-i4r": 262144,
    "radiance-i4r": 262144,
    # The first non-uniform figure (D18): the depth lane's doubled window. The
    # import-time anti-drift asserts bind this row to testlib's LANE_CONTEXT.
    "radiance-long-context": 524288,
    # [2026-12-08 cf-161 D40, dated: the eighth lane's native 1M window — the
    # family's SECOND ctx divergence, the eighth LANE_CONTEXT row.]
    "radiance-q435": 1048576,
    # [2026-12-10 cf-161 D55, dated: the ninth lane takes the FAMILY figure (the
    # TP2 pair geometry prices the window at 262144, under the model's trained
    # 1M; the same model at two ranks is the row-pair the ctx law survives).]
    # [2026-12-13 owner ruling D-P39, dated — BOTH FACES: the serve face moves to
    # the native 1048576 (no rope — native; the D55 family pricing above is era
    # record; the raw catalog trio keeps the family figure per D-P43). The boot's
    # near-full ask resolves 1048575 against this row; lane stays PARKED.]
    "radiance-q435-tp2": 1048576,
    # [2026-12-12 cf-255 owner batched-round answers, dated: the TENTH + ELEVENTH
    # rows — the Swift PAIR both serve the owner's 1M window (1048576 on BOTH; the
    # TP2 DIVERGES from the q435-tp2's 262144 family figure and at 1M it is
    # TERMINAL, no context_window_fallbacks hop).]
    "radiance-swift": 1048576,
    "radiance-swift-tp2": 1048576,
}


def lane_ctx(lane: str) -> int:
    """Per-lane served context. The KeyError NAMES the table on purpose — a
    lane missing here is a co-move miss in that lane's wave; a fleet fallback
    would re-create the uniformity C01 AC6 removes."""
    if lane not in LANE_CONTEXT:
        raise KeyError(
            f"lane_ctx: {lane!r} is not in receipt_gate.LANE_CONTEXT — every lane joins "
            "this table in the same change as its LANES entry (no fleet fallback figure)"
        )
    return LANE_CONTEXT[lane]
# The M bar is NOT a constant and NOT a single whole-chart value: the bar is
# resolved per lane = the chart's FORM fallback overridden by that lane's
# RADIANCE_MAX_NUM_SEQS env. [cf-161 re-anchor, dated]: the D-16 authored-5
# split rode the unmerged U-6 branch and never landed here (git log -S over
# services/ is empty for that env) — with every lane riding the shipped
# fallback 8 and NO lane env authored anywhere, all five bars currently read
# 8 by the same two-part law. [2026-12-02 owner ruling, dated: the future that
# law was built for has arrived for one lane — radiance-i4r authors
# RADIANCE_MAX_NUM_SEQS (the admission raise on the owner's live
# short-prompt observation) and ONLY its bar moves; the six lanes that author
# nothing still read the fallback 8.] [2026-12-03, D26: that env now reads 20 —
# the session-cap ruling; the law above is exactly what moved it, no code
# change, no digit in this file.] [2026-12-05 D35, dated: TWO lanes author 4
# now — i4r re-authored, long-context first-authored — the six-no-env count
# above is era; FIVE lanes ride the fallback.] The MECHANISM stays exactly as D-16 built it: a
# future seqs ruling adds one lane env line and moves just that lane's bar;
# an unreadable fallback or a non-integer lane env stays a per-lane REFUSAL,
# never a fallback to a hardcoded digit (D49: an unverified bar is not a bar).
# [2026-12-06 cf-161 D37, dated: the cap step moved those two authored envs
# 4 -> 3 and their bars follow to 3 — the MECHANISM above is exactly what
# moved them, twice; the FIVE-lane fallback census above is unchanged.]
# The fn-only smoke count: D9(b)'s eight-admitted-sessions ruling is RESTORED
# by the cf-161 seqs re-anchor (dated supersedes D-16's five, which tracked the
# per-lane 5 that never landed on this branch) — fn configs the fallback 8, so
# the loud check is eight admitted, recorded not silent.
SMOKE_SESSIONS = 8  # cf-161 re-anchor — fn only, at the fallback 8 (D9(b) shape; D-16's 5 was U-6-only)

# The eleven-item receipt set (RESEARCH implication (e), the C05 witnesses) +
# the fn smoke. Marker families: OK (pass), FAIL/MISMATCH (block-detected
# refusal), MISSING (block ran, the item did not surface). The gate refuses
# on the latter two and on a bare absence of the line alike — the three
# states are the anti-drift law. The C05 witness items are the two ruled
# exceptions to the MARKER families only: their direction is per-lane and
# adjudicated by dedicated code, never by the generic loop — line absence
# still refuses there too.
# The owner-gate ruling (cf-161 C05, G2, 2026-11-30): ONE lane may print
# below the machine bar and still close, as an attributable NAMED warning —
# <lane>: (floor, ruling). The key set is EXACTLY {radiance-long-context};
# a key may join only with a dated owner ruling plus a STATED BASIS — a
# measured boot print or a cited prediction (G2's own entry rides D13's
# "DERIVED, not measured" arithmetic while the lane's boot print is pending).
# The band floor is 4 (the G2 ruling; RESEARCH §4.3's PREDICTED ~4.2 print is
# DECISIONS prose and never a gate figure — AC6); the bar stays whatever the
# lane configures (8 today). [2026-12-06 cf-161 D37, dated: the floor follows
# the cap — 3 now (DECISIONS D37 addendum); the floor-4 band above is the
# bar-8 shortfall-acceptance era record (2026-11-30..2026-12-05), and the
# band lane's bar is its own authored 3 since the cap laws — "(8 today)" is
# the pre-D24-era print.] The band NEVER touches the other six lanes: their
# prints below the bar keep refusing exactly as before. Absent map (or an
# empty one) the gate is the pre-C05 machine, byte for byte.
ACCEPTED_SHORTFALL: dict[str, tuple[int, str]] = {
    "radiance-long-context": (
        3,
        "G2 owner ruling 2026-11-30: the 524288 depth lane ships PROVISIONAL "
        "below the bar inside the floor-4 band; meeting the bar stays the "
        "close condition [2026-12-06 cf-161 D37, dated: the floor follows the "
        "cap — 3 now; the floor-4 band above is the bar-8 era record "
        "(2026-11-30..2026-12-05)]",
    ),
}

ITEMS = (
    (1, "DIAG_OK", "DIAG_MISMATCH", "the /diagnostics config echo shows the served --max-model-len"),
    (2, "VRAM_OK", "VRAM_MISSING", "the VRAM-split lines (weights vs KV pool per card)"),
    (3, "POOL_OK", "POOL_MISSING", "the 'kv: the pool backs N% ... M full-length sessions' line — parsed per lane: M >= that lane's configured --max-num-seqs (the FORM fallback, the lane's RADIANCE_MAX_NUM_SEQS env override) is the machine bar — all five lanes; N% is the owner's read (a warning when < 100, never a bar)"),
    (4, "PIN_OK", "PIN_FAIL PIN_MISSING", "the pinned line vs the held band — 110Gi-class + q27 trio 40Gi + radiance-i4r 120Gi + radiance-long-context 120Gi ([2026-12-03 D27: trio moved 24Gi -> 40Gi by owner ruling; [2026-12-05 D33]: i4r moved 110Gi -> 120Gi with the RAM-ngram PIN law; [2026-12-05 D36]: long-context moved 110Gi -> 120Gi with its own RAM-ngram ruling, owner CHOICE D36-A; the old wordings are era]) + the q435 pair 40Gi and the tp2 lane's raised 60Gi ceiling ([2026-12-10 cf-161 D57], per-lane bands ride Q9_PAIR_TABLE) (the limit - printed-pinned >= 4 law)"),
    (5, "SLOTS_OK", "SLOTS_MISSING", "the checkpoint-slot count (log-scaled)"),
    (6, "WARN_OK", "WARN_MISSING", "the prefix-cache tier warning (the TP2 either/or)"),
    (7, "MEM_OK", "MEM_FAIL MEM_MISSING", "memory.peak + oom_kill=0"),
    (8, "PEER_HOP_OK", "PEER_HOP_FAIL", "the peer-hop smoke (a real request through the hop, the served id back)"),
    (9, "NEAR_FULL_OK", "NEAR_FULL_FAIL", "ONE near-262144 session accepted (a real request at ~262144 context, no refusal/400)"),
    # cf-161 C05 (AC4/AC5): the witness items deliberately carry NO fail
    # markers — the generic loop must not decide them. The rope direction is
    # per-lane (NO_ROPE is CORRECT on six lanes, wrong on one), and the pin
    # witness is owner-read and refuses NOTHING (the D6/D18 owner node-leg
    # decides that one). Dedicated adjudication below; absence still refuses
    # through the generic loop.
    (10, "ROPE_OK", "", "the rope witness (the depth lane's rotary-override line; the explicit NO_ROPE marker on the native-window lanes — absence is never a pass, D49)"),
    (11, "PINRLIMIT_OK", "", "the pin/RLIMIT_MEMLOCK witness (owner-read: a WARN line is a report, never a refusal)"),
)

# The pre-authored command block (D8). The owner runs it ONCE at the scale
# act; it enumerates ALL NINE lanes (the D55 ninth joins the enumeration with
# the gate's LANES entry and the LANE_CONTEXT row, one change), captures the
# eleven-item set per lane
# (items 1-9 plus the C05 rope and pin/RLIMIT witnesses, items 10-11) plus
# the eight-admitted-sessions smoke for fn (cf-161 re-anchor,
# restoring D9(b) after D-16), and writes tests/radiance-receipt/<lane>.log.
# The marker lines are the gate's deterministic carriers; the embedded raw
# lines are the quoted receipts (C04 records each item quoted from the print,
# per lane).
RECEIPT_COMMAND_BLOCK = r"""# Pre-authored receipt command block — bug-radiance-27b-context-window D8
# (2026-11-23; authored in the C01 test wave, ONE artifact with the gate).
# The owner runs this ONCE at the scale act (post-C02 merge, pods back up).
# Requires: kubectl (context = the gpu cluster since cf-160 C02; gpu-ai pre-move), curl, awk, git.
#
# It writes tests/radiance-receipt/<lane>.log — deliberately NOT under
# charts/radiance/tests/evidence/ (the C03 pin covers evidence/; a log there
# would break it). The marker lines (ITEM<n>: MARKER ...) are the gate's
# deterministic carriers; the raw lines embedded in them are the quoted
# receipts. A MISSING marker is a REFUSAL at the gate, not a pass — parent-D49.
set -eu
cd "$(git rev-parse --show-toplevel)"
mkdir -p tests/radiance-receipt
# cf-160 C02 (2026-11-28): the relocated lanes' Services/Deployments are named
# gpu-<key> on the gpu cluster; override RAD_GATE_PREFIX=gpu-ai to run the
# gate against the pre-move fleet. All NINE lanes (both cf-161 rework lanes,
# the D40 eighth and the D55 ninth included) are gpu-homed — no leg of this
# block targets another cluster.
# The per-lane ctx authority carries NINE entries and does NOT collapse back
# to uniform: 262144 on seven lanes (the D55 TP2 sibling takes the family
# figure), the depth lane's ruled 524288, the eighth
# lane's native 1048576, and the fn smoke's near-full 262143 make four distinct
# figures in the block.
RELEASE_PREFIX="${RAD_GATE_PREFIX:-gpu}"

# Per-lane spec: <name>|<held GiB>|<served id>|<served ctx> (the fourth field
# is cf-161 C01 AC6: item 1's expected figure, the item-6 parenthetical and
# the item-9 near-full ask all derive from it — a context-diverse fleet makes
# the old uniform-digit assumption wrong by construction). The literals below
# are checked against the LANE_CONTEXT table at import, so field and table
# cannot drift. The seqs is NOT assumed uniform either — the gate reads each
# lane's own configured --max-num-seqs (D-16 mechanism; cf-161 re-anchor:
# every lane rode the shipped fallback 8, no lane env authored — superseded
# for radiance-i4r alone by the 2026-12-02 admission ruling, env 12 then,
# 20 since the 2026-12-03 D26 session-cap ruling). The SECOND field is the
# lane's RULED held band in GiB ([2026-12-03 D27, dated: the q27 trio rows
# move 24 -> 40 with the owner band ruling, DECISIONS D27 — held=24 made the
# item-4 awk emit a deterministic FALSE PIN_FAIL across the funded 28-32 GiB
# print band; the field is import-pinned against the pair table below, so the
# next band move reddens THIS block, never dated prose)]. [2026-12-05 D33,
# dated: that next band move LANDED — radiance-i4r's row 110 -> 120 with the
# RAM-ngram PIN law (DECISIONS D32/D33); the import cross-check proves the
# literal and I4R_MEMORY moved TOGETHER, a one-sided edit dies at import.]
# [2026-12-05 D36, dated: the SECOND such move LANDS — radiance-long-context's
# row 110 -> 120 with this lane's own RAM-ngram ruling (DECISIONS D36, owner
# CHOICE D36-A: 110 funds the ~93.8 GiB printed pin with 16.2 GiB of slack;
# 120 buys symmetry with the resting i4r lane and seqs headroom — the CHOICE
# rides the owner bracket in services values, the boot print adjudicates); the
# import cross-check below proves the literal and LONGCTX_MEMORY move
# TOGETHER, a one-sided edit dies at import.]
for spec in \
  "radiance|110|qwen3.8-flash-next-radiance|262144" \
  "radiance-q27|40|qwen3.8-27b-radiance|262144" \
  "radiance-flash-tp1|110|qwen3.8-flash-next-radiance-tp1|524288" \
  "radiance-q27-tp2|40|qwen3.8-27b-radiance-tp2|262144" \
  "radiance-q27-i4r|40|qwen3.8-27b-radiance-i4r|262144" \
  "radiance-i4r|120|qwen3.8-flash-next-radiance-i4r|262144" \
  "radiance-long-context|120|qwen3.8-flash-next-radiance-long-context|524288" \
  "radiance-q435|40|qwen4-35b-radiance|1048576" \
  "radiance-q435-tp2|60|qwen4-35b-radiance-tp2|1048576" \
  "radiance-swift|40|swift-qwen4-35b-radiance|1048576" \
  "radiance-swift-tp2|60|swift-qwen4-35b-radiance-tp2|1048576"
do
  name=${spec%%|*}; rest=${spec#*|}; held=${rest%%|*}; rest=${rest#*|}; id=${rest%%|*}; ctx=${rest#*|}
  log=tests/radiance-receipt/$name.log
  : > "$log"
  echo "=== lane $name (held $held GiB, served $id) @ $(date -u +%Y-%m-%dT%H:%M:%SZ) ===" >> "$log"

  tmp=$(mktemp -d)
  kubectl -n default port-forward "svc/$RELEASE_PREFIX-$name" 18080:8000 > "$tmp/pf.log" 2>&1 &
  pf=$!
  sleep 4

  # raw captures (best-effort greps — the print is PRINT-PENDING, plan OQ 1-5;
  # the marker is the carrier, the embedded raw line is the quoted receipt)
  curl -s http://127.0.0.1:18080/diagnostics > "$tmp/diag.txt" || echo "DIAG_FETCH_FAIL" > "$tmp/diag.txt"
  kubectl -n default logs "deploy/$RELEASE_PREFIX-$name" --tail=5000 > "$tmp/boot.log" 2>&1 || true

  # item 1: the /diagnostics config echo shows the served figure
  dline=$(grep -Ei 'max[._-]model[._-]len' "$tmp/diag.txt" 2>/dev/null | head -1 || true)
  dfig=$(printf '%s\n' "$dline" | grep -Eo '[0-9]+' | tail -1 || true)
  if [ -n "$dline" ] && [ "$dfig" = "$ctx" ]; then
    echo "ITEM1: DIAG_OK $dline" >> "$log"
  else
    echo "ITEM1: DIAG_MISMATCH observed=${dfig:-<none>} want=$ctx raw=${dline:-<no max-model-len line in the /diagnostics echo>}" >> "$log"
  fi

  # item 2: the VRAM-split lines (weights vs KV pool per card)
  vline=$(grep -i 'weights' "$tmp/boot.log" 2>/dev/null | grep -Ei 'kv|pool|drafter' | head -1 || true)
  if [ -n "$vline" ]; then
    echo "ITEM2: VRAM_OK $vline" >> "$log"
  else
    echo "ITEM2: VRAM_MISSING no weights/kv split line in the last 5000 boot lines (print shape pending — owner: append the line to this log, the gate re-reads)" >> "$log"
  fi

  # item 3: the pool-backs adjudicator line (documented shape: kv: the pool
  # backs N% of the worst case ... M full-length sessions)
  pline=$(grep -i 'pool backs' "$tmp/boot.log" 2>/dev/null | head -1 || true)
  if [ -n "$pline" ]; then
    echo "ITEM3: POOL_OK $pline" >> "$log"
  else
    echo "ITEM3: POOL_MISSING no 'pool backs' line in the boot log" >> "$log"
  fi

  # item 4: the pinned line vs the held (the limit - printed-pinned >= 4 law,
  # values.yaml :1388)
  kline=$(grep -i 'pinned' "$tmp/boot.log" 2>/dev/null | grep -E 'GiB' | head -1 || true)
  kfig=$(printf '%s\n' "$kline" | grep -Eo '[0-9]+(\.[0-9]+)?' | tail -1 || true)
  if [ -n "$kline" ] && [ -n "$kfig" ]; then
    ok=$(awk -v h="$held" -v p="$kfig" 'BEGIN { print (h - p >= 4) ? "y" : "n" }')
    if [ "$ok" = "y" ]; then
      echo "ITEM4: PIN_OK pinned=${kfig}GiB held=${held}GiB diff=$(awk -v h="$held" -v p="$kfig" 'BEGIN { print h - p }')" >> "$log"
    else
      echo "ITEM4: PIN_FAIL pinned=${kfig}GiB held=${held}GiB — the limit - printed-pinned >= 4 law is violated" >> "$log"
    fi
  else
    echo "ITEM4: PIN_MISSING no pinned line in the boot log" >> "$log"
  fi

  # item 5: the checkpoint-slot count (log-scaled)
  sline=$(grep -Ei 'checkpoint|slots' "$tmp/boot.log" 2>/dev/null | grep -E '[0-9]' | head -1 || true)
  if [ -n "$sline" ]; then
    echo "ITEM5: SLOTS_OK $sline" >> "$log"
  else
    echo "ITEM5: SLOTS_MISSING no checkpoint-slot line in the boot log" >> "$log"
  fi

  # item 6: the prefix-cache tier warning. [2026-12-03 D27, R2-MINOR-1 —
  # PRINT-PENDING, EXPLICIT FIRST-RUN CALIBRATION: the fleet tier is 16384
  # since D26/D27 (16 GiB >= the ~8 GiB one-262144-conversation cost), so NO
  # lane may be read as EXPECTING this warning any more — WARN_MISSING below
  # is a CALIBRATION OBSERVATION at the first owner run, not a lane defect,
  # until the print adjudicates per lane (long-context's 524288 window may
  # legitimately still print it; a WARN_OK at a 16384 lane is likewise
  # record-only until calibrated). Markers stay the carriers; nothing here
  # asserts a fleet-wide expectation the rulings contradicted.]
  # [2026-12-06 owner ruling D38, dated — census rider: the fleet is now TWO-
  # tier — five lanes (fn, radiance-i4r, q27, q27-tp2, q27-i4r) still author the
  # 16384 tier, radiance-long-context authors 30720 (the park-tier raise), and
  # radiance-flash-tp1 authors no tier byte at all. This gate reads band ROWS and
  # the per-lane boot log, never a fleet tier digit — the wording above is era
  # for the fleet census; the resolver and awk mechanics are UNTOUCHED. Park-capacity
  # law (U-42, owner ruling 2026-12-06, dated): a session parked past the tier's
  # ceiling comes back as ACCEPTED tail-recompute — the checkpoint store stays
  # engine-auto (the item-5 slot print, no authorable size: --checkpoint-slots has
  # no FORM arm, the D34 class) — so a WARN here reads as tier retirement
  # pressure, never as a knob this wave turns.]
  wline=$(grep -Ei 'prefix[ -]?cache' "$tmp/boot.log" 2>/dev/null | grep -Ei 'smaller|tier|warning|less' | head -1 || true)
  if [ -n "$wline" ]; then
    echo "ITEM6: WARN_OK $wline" >> "$log"
  else
    echo "ITEM6: WARN_MISSING no prefix-cache tier warning in the boot log (print-pending calibration, ctx $ctx)" >> "$log"
  fi

  # item 7: memory.peak + oom_kill=0
  peak=$(grep -Ei 'peak' "$tmp/boot.log" 2>/dev/null | grep -E '[0-9]+(\.[0-9]+)? ?(gib|g|mb|mi)\b' | head -1 || true)
  oom=$(grep -Eo 'oom_kill=[0-9]+' "$tmp/boot.log" 2>/dev/null | tail -1 || true)
  if [ -n "$peak" ] && [ "$oom" = "oom_kill=0" ]; then
    echo "ITEM7: MEM_OK peak=$peak oom_kill=0" >> "$log"
  elif [ -n "$peak" ] || [ -n "$oom" ]; then
    echo "ITEM7: MEM_FAIL peak=${peak:-<none>} oom=${oom:-<none>}" >> "$log"
  else
    echo "ITEM7: MEM_MISSING no memory.peak / oom_kill line in the boot log" >> "$log"
  fi

  # item 8: the peer-hop smoke (a real request through the hop, the served
  # id back)
  code=$(curl -s -o "$tmp/r8.json" -w '%{http_code}' -X POST http://127.0.0.1:18080/v1/chat/completions -H 'Content-Type: application/json' -d "{\"model\":\"$id\",\"messages\":[{\"role\":\"user\",\"content\":\"ping\"}],\"max_tokens\":1}" || echo FAIL)
  if [ "$code" = "200" ] && grep -qF "$id" "$tmp/r8.json" 2>/dev/null; then
    echo "ITEM8: PEER_HOP_OK $id" >> "$log"
  else
    echo "ITEM8: PEER_HOP_FAIL code=$code" >> "$log"
  fi

  # item 9: ONE near-full session accepted at THIS lane's window (ctx-1
  # tokens — the engine must fund it before it starts; cf-161 C01 AC6 derives
  # the ask from the spec line's ctx field, never a fleet digit)
  code=$(curl -s -o "$tmp/r9.json" -w '%{http_code}' -X POST http://127.0.0.1:18080/v1/chat/completions -H 'Content-Type: application/json' -d "{\"model\":\"$id\",\"messages\":[{\"role\":\"user\",\"content\":\"x\"}],\"max_tokens\":$((ctx - 1))}" || echo FAIL)
  if [ "$code" = "200" ]; then
    echo "ITEM9: NEAR_FULL_OK $((ctx - 1))" >> "$log"
  else
    echo "ITEM9: NEAR_FULL_FAIL code=$code" >> "$log"
  fi

  # item 10: the rope witness (cf-161 C05 AC4) — the depth lane's YaRN boot
  # line, the six native lanes' explicit NO_ROPE marker. The gate adjudicates
  # the direction per lane against the authored data; the block only ever
  # emits one of the two markers, never silence (D49).
  rline=$(grep -Ei 'rope' "$tmp/boot.log" 2>/dev/null | head -1 || true)
  if [ -n "$rline" ]; then
    echo "ITEM10: ROPE_OK $rline" >> "$log"
  else
    echo "ITEM10: NO_ROPE native window, no rotary override observed in the boot log" >> "$log"
  fi

  # item 11: the pin/RLIMIT witness (cf-161 C05 AC5) — owner-read, NEVER a
  # refusal. A WARN line is a report the gate must surface; the D6/D18 owner
  # node-leg (the locked-memory drop-in) decides it, not this gate.
  xline=$(kubectl -n default exec "deploy/$RELEASE_PREFIX-$name" -- sh -c 'ulimit -l' 2>/dev/null || echo UNREADABLE)
  if [ "$xline" = "unlimited" ]; then
    echo "ITEM11: PINRLIMIT_OK RLIMIT_MEMLOCK is unlimited (owner drop-in landed)" >> "$log"
  elif [ "$xline" = "UNREADABLE" ]; then
    echo "ITEM11: PINRLIMIT_WARN RLIMIT_MEMLOCK could not be read from the pod (the witness could not adjudicate — owner re-run)" >> "$log"
  else
    echo "ITEM11: PINRLIMIT_WARN RLIMIT_MEMLOCK is $xline KiB (locked buffers may not stay locked against swap)" >> "$log"
  fi

  # fn ONLY: the admitted-sessions smoke (SMOKE_SESSIONS near-FULL sessions at
  # once, each admitted or not, matching fn's configured seqs — the silent
  # failure mode's loud check; cf-161 re-anchor puts fn back at the fallback 8,
  # restoring D9(b)'s count). The near-full token here is LITERAL 262143 =
  # LANE_CONTEXT["radiance"] - 1 by ruling: this loop is fn's enumeration (fn's own window minus
  # one), not the per-lane channel — the suite pins it as the block's only
  # six-digit near-full literal.
  if [ "$name" = "radiance" ]; then
    pids=""
    i=1
    while [ "$i" -le 8 ]; do
      ( code=$(curl -s -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:18080/v1/chat/completions -H 'Content-Type: application/json' -d "{\"model\":\"$id\",\"messages\":[{\"role\":\"user\",\"content\":\"s$i\"}],\"max_tokens\":262143}" || echo FAIL); echo "SMOKE: ADMITTED $i $code" >> "$log" ) &
      pids="$pids $!"
      i=$((i + 1))
    done
    for p in $pids; do
      wait "$p" || true
    done
  fi

  kill "$pf" 2>/dev/null || true
  rm -rf "$tmp"
done

echo "receipt block done — logs in tests/radiance-receipt/"
echo "run the closing gate: python3 charts/radiance/tests/receipt_gate.py --gate"
"""

# C01 AC6 anti-drift law (Spec B): the block's fourth spec field and the
# LANE_CONTEXT table are one fact stated twice — they must agree at import,
# and every table lane must be enumerated. A lane joining one surface without
# the other dies here before any owner runs the block.
_specs = re.findall(r'"([a-z0-9-]+)\|([0-9]+)\|([^|"]+)\|([0-9]+)"', RECEIPT_COMMAND_BLOCK)
assert {s[0] for s in _specs} == set(LANE_CONTEXT), (
    f"C01 AC6: the block enumerates {sorted(s[0] for s in _specs)} but LANE_CONTEXT names "
    f"{sorted(LANE_CONTEXT)} — the two co-move with every lane"
)
for _name, _held, _id, _ctx in _specs:
    assert int(_ctx) == lane_ctx(_name), (
        f"C01 AC6: the block spells {_name} ctx {_ctx} but the LANE_CONTEXT table says "
        f"{lane_ctx(_name)} — fix the literal or the table, never both wrong"
    )

# [2026-12-03 D27, R2-MAJOR-1] — the held field, same anti-drift law: the spec
# row's held GiB and the ruled band (Q9_PAIR_TABLE + the three lane MEMORY
# constants that complete it, exactly the mapping test_d10 uses — one fact,
# cross-checked, never re-stated) are two spellings of one number; a drifted
# held dies HERE, before any owner runs the block (the item-4 awk turns a
# stale 24 into a deterministic FALSE PIN_FAIL across the funded band — the
# class this check exists to make loud). The testlib import is side-effect
# free (0.03 s at import; the awk itself stays byte-identical — only the DATA
# fields moved).
try:
    import radiance_testlib as _R
except ImportError as _e:  # absence is not a pass (D49): no import, no gate
    raise ImportError(
        "receipt_gate: radiance_testlib must import — the held-band cross-check "
        f"cannot verify the spec table without it ({_e})"
    ) from _e
# [2026-12-07 cf-161 D39-B, dated: HELD is the LIMIT face — item 4's law is
# `limit - printed-pinned >= 4`, so this cross-check reads the table's limits
# column. The D27-era requests-side derivation read the same number while
# every pair was uniform; ruling B's split (q27 20Gi/40Gi) exposed the
# latent misread — the block's held-40 literal IS the limit and stays.
# radiance-q27-i4r joined Q9_PAIR_TABLE at D39, so its MEMORY-constant
# completion folds into the table here (test_d10 mirrors — one mapping,
# cross-checked); only the two 120Gi lanes still complete from constants.]
_HELD_BAND = {lane: int(lim[:-2]) for lane, (_req, lim) in _R.Q9_PAIR_TABLE.items()}
_HELD_BAND[_R.I4R_APP_NAME] = int(_R.I4R_MEMORY[:-2])
_HELD_BAND[_R.LONGCTX_APP_NAME] = int(_R.LONGCTX_MEMORY[:-2])
for _name, _held, _id, _ctx in _specs:
    assert _name in _HELD_BAND, (
        f"D27: the block enumerates {_name!r} but no ruled held band names it — "
        "every lane joins the pair table (Q9_PAIR_TABLE + the lane MEMORY constants)"
    )
    assert int(_held) == _HELD_BAND[_name], (
        f"D27: the block spells {_name} held {_held} GiB but the ruled band says "
        f"{_HELD_BAND[_name]} — fix the literal or the table, never both wrong"
    )

# The raw pool-backs line's M figure — documented shape: "kv: the pool backs
# N% of the worst case ... M full-length sessions" (the cf-143 print's form;
# print-pending tolerance: hyphen/space variants, case-insensitive). cf-161
# C05 (2026-11-30): fractional — the reader's first LIVE fractional print was
# FN's (D5; the long-context lane has never booted — RESTING), and the
# cf-143-era integer group read "4.7 full-length sessions" as "7": the digit
# run ADJACENT to the words is what \d+ captures after the decimal point. The
# refusal then quoted a figure the log never carried (7, not 4.7) — a verdict
# reading, not just a parse, went wrong. This repair and the ACCEPTED_SHORTFALL
# band below are ONE atomic decision (the C03 deferral comment): a fractional
# read without the band, or the band without the read, is the half-state this
# pair forbids.
_M_RE = re.compile(r"(\d+(?:\.\d+)?)\s*full[- ]length\s+sessions", re.IGNORECASE)
_N_RE = re.compile(r"pool\s+backs\s+(\d+(?:\.\d+)?)\s*%", re.IGNORECASE)
_ADMITTED_RE = re.compile(r"^SMOKE: ADMITTED (\d+) (\S+)\s*$")

# The M bar's source of truth is TWO-part (2026-11-feat-radiance-fp8v4-lane
# D-16 / owner R2, mechanism carried through cf-161): the chart's FORM carries
# the FALLBACK, and each lane's RADIANCE_MAX_NUM_SEQS env in its service block
# OVERRIDES it. cf-161 R2 moves the SERVE TRANSPORT (argv -> rendered
# radiance.yaml), so the reader now accepts the WHOLE FORM family the chart may
# carry at any point of the migration: the argv-era literal (`--max-num-seqs
# N`), the argv-era expansion (`--max-num-seqs "${RADIANCE_MAX_NUM_SEQS:-N}"`),
# and the YAML-era pair (`max-num-seqs: N` / `max-num-seqs: "${...:-N}"`) —
# all four read the same way, so the gate is byte-era-agnostic and invents no
# bar. The YAML literal regex cannot match the expansion line (a `${` is not a
# digit), which keeps the flag-name-beside-a-digit refusal law intact: distinct
# digits across any two forms is the AMBIGUOUS refusal (D49), never a pick-one.
# An unreadable fallback or a non-integer lane env is a per-lane REFUSAL.
_SEQS_EXPANSION_RE = re.compile(r'--max-num-seqs\s+"?\$\{\s*RADIANCE_MAX_NUM_SEQS:-\s*(\d+)\s*\}"?')
_SEQS_LITERAL_RE = re.compile(r'--max-num-seqs\s+(\d+)')
_SEQS_YAML_EXPANSION_RE = re.compile(r'max-num-seqs:\s*"?\$\{\s*RADIANCE_MAX_NUM_SEQS:-\s*(\d+)\s*\}"?')
_SEQS_YAML_LITERAL_RE = re.compile(r'^\s*max-num-seqs:\s*"?(\d+)"?\s*$', re.MULTILINE)
_LANE_SEQS_ENV = "RADIANCE_MAX_NUM_SEQS"


def chart_values_path() -> Path:
    """The gate's own chart (charts/radiance/values.yaml) — the compose FORM
    the block's pods run is the same bytes this file reads."""
    return Path(__file__).resolve().parent.parent / "values.yaml"


def services_values_path() -> Path:
    """The service values (services/gpu since cf-160 C02) — where each lane authors its per-lane seqs
    env override. The gate reads it to resolve a lane's bar; a lane with no
    block yet (C03 has not landed it) simply keeps the chart fallback, so a
    missing block never invents or refuses a bar."""
    return Path(__file__).resolve().parents[3] / "services" / "gpu" / "prod" / "values.yaml"


def chart_seqs_fallback(chart_text: str) -> tuple[int | None, str | None]:
    """The whole-chart fallback digit: any FORM shape of the seqs spine (argv
    literal / argv expansion / YAML literal / YAML expansion — cf-161 R2 added
    the YAML pair). Exactly one distinct value across every shape present, or
    REFUSAL (D49) — never a fallback to a hardcoded 8. The expansion carries
    the value the env-less lanes compose, so this is the default bar every lane
    falls back to."""
    digits = (_SEQS_EXPANSION_RE.findall(chart_text) + _SEQS_LITERAL_RE.findall(chart_text)
              + _SEQS_YAML_EXPANSION_RE.findall(chart_text) + _SEQS_YAML_LITERAL_RE.findall(chart_text))
    if not digits:
        return None, ("no --max-num-seqs / max-num-seqs fallback in the compose FORM (neither the "
                      "${RADIANCE_MAX_NUM_SEQS:-N} expansion nor a literal, in the argv or the YAML "
                      "shape) — the M bar cannot be evaluated, so it cannot pass (absence is not a "
                      "pass, D49); this gate never falls back to a hardcoded 8")
    distinct = sorted(set(digits))
    if len(distinct) > 1:
        return None, (f"ambiguous --max-num-seqs fallback in the compose FORM: {distinct} — the "
                      f"baseline bar cannot be decided, so it cannot pass (an unverified bar is "
                      f"not a bar, D49)")
    return int(distinct[0]), None


def read_configured_max_num_seqs(values_path: Path) -> tuple[int | None, str | None]:
    """The chart-fallback half of the bar, from a chart path (the FORM the
    block's pods run). Kept as the chart-only read; the per-lane override is
    lane_max_num_seqs below. A missing file is a named read failure."""
    try:
        text = Path(values_path).read_text()
    except OSError as e:
        return None, (f"the configured --max-num-seqs cannot be read from {values_path} ({e.__class__.__name__}) — "
                      f"the M bar cannot be evaluated, so it cannot pass (absence is not a pass, D49)")
    return chart_seqs_fallback(text)


def _lane_env_entries(node):
    """Every {name, value} env entry anywhere under a parsed block. The lane's
    seqs env rides app-template.controllers.<c>.containers.<c>.env, but this
    walks generically so a container rename never silently drops the override."""
    if isinstance(node, dict):
        for key, val in node.items():
            if key == "env" and isinstance(val, list):
                for entry in val:
                    if isinstance(entry, dict):
                        yield entry
            else:
                yield from _lane_env_entries(val)
    elif isinstance(node, list):
        for item in node:
            yield from _lane_env_entries(item)


def lane_max_num_seqs(lane: str, chart_text: str, services_doc) -> tuple[int | None, str | None]:
    """The per-lane M bar: the chart fallback, overridden by that lane's
    RADIANCE_MAX_NUM_SEQS env when its service block authors one. Absent lane
    env (or no block at all) ⇒ the fallback governs — a bar that never depends
    on the block existing. A non-integer lane env is a named refusal."""
    fallback, err = chart_seqs_fallback(chart_text)
    if err is not None:
        return None, f"{lane}: {err}"
    block = services_doc.get(lane) if isinstance(services_doc, dict) else None
    raw = next((e.get("value") for e in _lane_env_entries(block)
                if e.get("name") == _LANE_SEQS_ENV), None) if isinstance(block, dict) else None
    if raw is None:
        return fallback, None
    text = str(raw).strip()
    if not re.fullmatch(r"\d+", text):
        return None, (f"{lane}: its RADIANCE_MAX_NUM_SEQS env value {raw!r} is not a non-negative "
                      f"integer — the lane's M bar cannot be evaluated, so it cannot pass "
                      f"(absence is not a pass, D49)")
    return int(text), None


def _item_line(text: str, num: int) -> str | None:
    for ln in text.splitlines():
        if ln.startswith(f"ITEM{num}: "):
            return ln
    return None


_ROPE_ENV = "RADIANCE_ROPE_SCALING"


def lane_authors_rope(lane: str, services_doc) -> bool:
    """The rope witness direction: True when this lane's service block authors
    a RADIANCE_ROPE_SCALING env. Read from the same parsed services doc the
    M bar uses — never a site list, never a constant."""
    block = services_doc.get(lane) if isinstance(services_doc, dict) else None
    return any(e.get("name") == _ROPE_ENV for e in _lane_env_entries(block))


def gate(logs_dir: Path, values_path: Path | None = None,
         services_path: Path | None = None) -> tuple[list[str], list[str]]:
    """The D8 closing gate: the refusals list is EMPTY (pass) only if every
    item is present on every lane, each lane's OWN M bar holds (the chart
    fallback overridden by that lane's RADIANCE_MAX_NUM_SEQS env — D-16), and
    the fn smoke is 8x2xx. Refuses — and NAMES the reason — on: a missing log
    file, a missing item line, a block-detected FAIL/MISMATCH marker, an
    M figure that is absent/unparseable or below that lane's configured
    --max-num-seqs on ANY lane (D49: absence is not a pass), an unreadable or
    ambiguous chart fallback, a non-integer lane env, and an fn smoke with
    fewer than SMOKE_SESSIONS (cf-161: 8, D9(b)'s count restored after D-16's
    five, which tracked U-6's per-lane 5) 2xx admissions. The
    warnings list is the owner's read: N% < 100 (or the N% figure absent) per
    lane — surfaced and attributable, never a refusal."""
    diags: list[str] = []
    warnings: list[str] = []
    chart_text, chart_read_err = _read_chart_text(values_path if values_path is not None else chart_values_path())
    services_doc = _read_services_doc(services_path if services_path is not None else services_values_path())
    for lane in LANES:
        path = Path(logs_dir) / f"{lane}.log"
        if not path.is_file():
            diags.append(f"{lane}: no log file at {path} — the receipt block did not run this lane (absence is not a pass, D49)")
            continue
        text = path.read_text()
        for num, ok_marker, fail_markers, desc in ITEMS:
            line = _item_line(text, num)
            if line is None:
                diags.append(f"{lane}: item {num} ({desc}) — no ITEM{num} line in the log (absence is not a pass, D49)")
                continue
            if line.split(" ", 1)[1].split(" ", 1)[0] == ok_marker:
                continue
            if not fail_markers:
                # A witness item declared NO fail markers: its direction is
                # per-lane and adjudicated by dedicated code below (the rope
                # witness decides, the pin witness only reports) — the
                # generic loop must not touch the marker. Line absence still
                # refused above (D49 untouched).
                continue
            fail_state = " ".join(m for m in line.split(" ", 1)[1].split()[:2])
            diags.append(f"{lane}: item {num} ({desc}) — {fail_state}: {line[len(f'ITEM{num}: '):]}")
        # The rope witness (C05 AC4): positive in BOTH directions — the
        # depth lane printing NO_ROPE refuses (the channel did not reach the
        # boot line) and a native-window lane printing a rope line refuses
        # (a rope byte leaking between flash siblings is exactly what only a
        # per-lane witness catches). The direction is read from the lane's
        # authored data, never a site list. [2026-12-13 owner ruling D-P41,
        # dated: the fleet now ships TWO rope authors — radiance-long-context
        # (D18 era) and radiance-flash-tp1 (yarn:2, 524288) — so "between flash
        # siblings" reads against the author set, not a single-lane list; the
        # witness direction follows the authored bytes, no data move here.]
        line10 = _item_line(text, 10)
        if line10 is not None:
            marker10 = line10.split(" ", 1)[1].split(" ", 1)[0]
            authors = lane_authors_rope(lane, services_doc)
            if marker10 == "ROPE_OK" and not authors:
                diags.append(f"{lane}: rope witness — a rope line was printed by a lane whose authored block carries no RADIANCE_ROPE_SCALING (byte-leak class): {line10[len('ITEM10: '):]}")
            elif marker10 == "NO_ROPE" and authors:
                diags.append(f"{lane}: rope witness — the authored block carries RADIANCE_ROPE_SCALING but the boot print reports NO_ROPE (the rope channel did not reach the boot line): {line10[len('ITEM10: '):]}")
            elif marker10 not in ("ROPE_OK", "NO_ROPE"):
                diags.append(f"{lane}: rope witness — ITEM10 carries neither ROPE_OK nor the explicit NO_ROPE marker (absence is never a silent pass, D49): {line10!r}")
        # The pin/RLIMIT witness (C05 AC5): reports, refuses NOTHING — the
        # D6/D18 owner node-leg decides it. Absence still refuses, through
        # the generic item loop above.
        line11 = _item_line(text, 11)
        if line11 is not None:
            marker11 = line11.split(" ", 1)[1].split(" ", 1)[0]
            if marker11 == "PINRLIMIT_WARN":
                warnings.append(f"{lane}: pin/RLIMIT witness: {line11[len('ITEM11: '):]} — owner-read, never a refusal (the D6/D18 owner node-leg decides whether locked buffers stay locked)")
            elif marker11 not in ("PINRLIMIT_OK", "PINRLIMIT_WARN"):
                diags.append(f"{lane}: pin/RLIMIT witness — ITEM11 carries neither PINRLIMIT_OK nor PINRLIMIT_WARN (the witness line exists but says nothing adjudicable, D49): {line11!r}")
        # C01 AC6 post-marker tooth: an OK marker alone is not a pass — the
        # near-full figure the block echoed must be THIS lane's ctx-1. A lane
        # whose window moved while its print kept the fleet figure is exactly
        # the drift the per-lane table exists to catch (absence-of-figure is
        # equally a refusal — the marker without its receipt proves nothing).
        line9 = _item_line(text, 9)
        if line9 is not None and line9.split(" ", 1)[1].split(" ", 1)[0] == "NEAR_FULL_OK":
            fig9 = re.search(r"NEAR_FULL_OK\s+(\d+)", line9)
            want9 = lane_ctx(lane) - 1
            if fig9 is None or int(fig9.group(1)) != want9:
                diags.append(
                    f"{lane}: item 9 carries NEAR_FULL_OK {fig9.group(1) if fig9 else '<no figure>'} "
                    f"but this lane's ctx-1 is {want9} — the near-full figure must be derived "
                    "from the lane's own context (a fleet figure on a moved lane is not "
                    "the session this gate funds)"
                )
        # The M bar resolves PER LANE now (D-16): a chart-level read failure
        # refuses every lane; otherwise the chart fallback with this lane's env
        # override. Two lanes with different bars is the designed state, never
        # an ambiguity — only an undecided FALLBACK (unreadable chart, absent
        # flag, two distinct fallbacks) or a malformed lane env refuses.
        if chart_read_err is not None:
            diags.append(f"{lane}: {chart_read_err}")
        else:
            bar, bar_err = lane_max_num_seqs(lane, chart_text, services_doc)
            if bar is None:
                diags.append(bar_err)
            else:
                d, w = _pool_diags(lane, text, bar)
                diags.extend(d)
                warnings.extend(w)
        if lane == FN_LANE:
            diags.extend(_fn_smoke_diags(text))
    return diags, warnings


def _read_chart_text(values_path: Path) -> tuple[str | None, str | None]:
    """(chart text, None) on success; (None, reason) when the compose FORM
    cannot be read — the absence-class refusal that applies to every lane."""
    try:
        return Path(values_path).read_text(), None
    except OSError as e:
        return None, (f"the configured --max-num-seqs cannot be read from {values_path} "
                      f"({e.__class__.__name__}) — the M bar cannot be evaluated, so it cannot "
                      f"pass (absence is not a pass, D49)")


def _read_services_doc(services_path: Path):
    """The parsed service values (gpu home since cf-160 C02), or None when absent/unreadable —
    None just means no lane authors an override, so every bar falls to the chart
    fallback (a missing block is not a refusal; the bar comes from the FORM)."""
    try:
        return yaml.safe_load(Path(services_path).read_text())
    except (OSError, yaml.YAMLError):
        return None


# Shipped-split sanity (import time, the shipped services file — not the
# per-run services_path a test may plant): the rope witness exists precisely
# because the fleet ships lanes on BOTH sides of the line. If a wave ever
# authors it everywhere or nowhere, the witness is vacuous — refuse to load.
_SHIPPED_SPLIT = {name: lane_authors_rope(name, _read_services_doc(services_values_path()))
                  for name in LANES}
assert _SHIPPED_SPLIT.get("radiance-long-context") and not _SHIPPED_SPLIT[FN_LANE], (
    "the rope witness lost its shipped split: the depth lane must author the rope channel "
    f"and fn must not — read {_SHIPPED_SPLIT}"
)

def _pool_diags(lane: str, text: str, bar: int) -> tuple[list[str], list[str]]:
    """The per-lane fit adjudication — all nine lanes, the set read from LANES
    (seven until the 2026-12-08 cf-161 D40 eighth, eight until the 2026-12-10
    cf-161 D55 ninth) (pre-fix the M check
    was fn-only, which let a non-fn lane's POOL_OK presence certify an
    under-funded pool). The machine decision: M parses and M >= the lane's OWN
    configured seqs (the bar argument). The owner's read: N% < 100 (or absent)
    — a warning, never a refusal."""
    diags: list[str] = []
    warnings: list[str] = []
    short, ruled = ACCEPTED_SHORTFALL.get(lane, (None, None))
    pool = _item_line(text, 3)
    if pool is not None and pool.split(" ", 1)[1].startswith("POOL_OK"):
        raw = pool[len("ITEM3: POOL_OK "):]
        m = _M_RE.search(raw)
        if m is None:
            if lane == FN_LANE:
                diags.append(f"{lane}: D9(a) — the pool-backs line carries no 'M full-length sessions' figure to parse: {raw!r} (the M >= {bar} bar cannot be evaluated, so it cannot pass)")
            else:
                diags.append(f"{lane}: item 3 — the POOL_OK line carries no 'M full-length sessions' figure to parse: {raw!r} — the M bar cannot be evaluated, so it cannot pass (absence is not a pass, D49)")
        elif float(m.group(1)) < bar:
            # Fractional from C05 (the _M_RE repair): the refusal quotes the
            # log's OWN figure — a verdict that renames 4.7 as 4 is the
            # truncation this pair of changes exists to kill.
            if short is not None and float(m.group(1)) < short:
                diags.append(f"{lane}: the pool backs M={m.group(1)} full-length sessions — below the accepted-shortfall FLOOR {short} (bar {bar}) ruled for this lane on {ruled} — the band does not stretch this far down; the lane is under-funded even at the ruled condition; Radiance SILENTLY serves fewer sessions (warns, does not refuse) — this is what the gate exists to catch")
            elif short is not None:
                warnings.append(f"{lane}: prints {m.group(1)} full-length sessions against bar {bar}: below the bar but inside the shortfall floor {short} accepted for this lane on {ruled} — NAMED, attributable, the lane stays PROVISIONAL until it meets the bar (G2, D49 keeps the machine verdict for every unruled lane). {raw}")
            elif lane == FN_LANE:
                diags.append(f"{lane}: D9(a) — the pool backs M={m.group(1)} full-length sessions, want M >= {bar} — a C03 trigger, not a close (D9(a))")
            else:
                diags.append(f"{lane}: the pool backs M={m.group(1)} full-length sessions, want M >= {bar} (this lane's configured --max-num-seqs: FORM fallback, lane env override) — the lane is under-funded at the ruled window; Radiance SILENTLY serves fewer sessions (warns, does not refuse) — this is what the gate exists to catch")
        n = _N_RE.search(raw)
        if n is None:
            warnings.append(f"{lane}: the pool-backs line carries no 'N%' figure — the owner's fit read is under-informed (the machine M bar is evaluated regardless)")
        elif float(n.group(1)) < 100:
            warnings.append(f"{lane}: the pool backs N={n.group(1)}% of the worst case — under 100%: surfaced for the owner's read, not a close bar (the machine bar is M >= {bar})")
    return diags, warnings


def _fn_smoke_diags(text: str) -> list[str]:
    diags: list[str] = []
    admitted = {}
    for ln in text.splitlines():
        am = _ADMITTED_RE.match(ln)
        if am:
            admitted[am.group(1)] = am.group(2)
    if len(admitted) != SMOKE_SESSIONS:
        got = sorted(admitted)
        want = [str(i) for i in range(1, SMOKE_SESSIONS + 1)]
        missing = [i for i in want if i not in admitted]
        diags.append(f"{FN_LANE}: D9(b)/cf-161 — the {SMOKE_SESSIONS}-admitted-sessions smoke has {len(admitted)}/{SMOKE_SESSIONS} entries (missing: {missing or 'none — the count itself is wrong'}) — the silent failure mode's loud check did not fire")
    else:
        not_ok = {i: c for i, c in admitted.items() if not c.startswith("2")}
        if not_ok:
            diags.append(f"{FN_LANE}: D9(b)/cf-161 — sessions not admitted (non-2xx): {not_ok} — the pool is under-funded and Radiance is SILENT (warns, does not refuse); this is the loud check the ruling attached")
    return diags


def _default_logs_dir() -> Path:
    return Path(__file__).resolve().parents[3] / "tests" / "radiance-receipt"


def main(argv: list[str]) -> int:
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        print("usage: receipt_gate.py --commands | --gate [--logs-dir DIR]")
        return 2
    if argv[0] == "--commands":
        print(RECEIPT_COMMAND_BLOCK)
        return 0
    if argv[0] == "--gate":
        logs_dir = _default_logs_dir()
        i = 1
        while i < len(argv):
            if argv[i] == "--logs-dir":
                logs_dir = Path(argv[i + 1])
                i += 2
            else:
                print(f"unknown argument: {argv[i]}", file=sys.stderr)
                return 2
        diags, warnings = gate(logs_dir)
        if diags:
            print(f"REFUSED — PROVISIONAL stays open ({len(diags)} refusal(s); a gate that can pass on absence is not a gate, D49):")
            for d in diags:
                print(f"  - {d}")
        if warnings:
            print(f"owner-read warnings ({len(warnings)}) — N% < 100 or the N% figure absent: surfaced and attributable, never a close bar (the machine bar is the per-lane M figure):")
            for w in warnings:
                print(f"  ! {w}")
        if diags:
            return 1
        print("PASS — the machine bar held on all five lanes (every item present, per-lane M >= that lane's configured --max-num-seqs [FORM fallback / lane env override], fn eight-session smoke all 2xx); any N% warning above is the owner's read, not a fit certification; PROVISIONAL may close by the C04 dated annotation")
        return 0
    print(f"unknown argument: {argv[0]}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
