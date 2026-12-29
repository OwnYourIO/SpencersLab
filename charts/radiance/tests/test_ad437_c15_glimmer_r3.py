# AD-437 ROUND 3 C15 contract — glimmer 1.5 deploy, fleet 2.12.0, pair ramp
# (agent-test, 2026-12-22).
#
# R2 is law for this chunk's values (RESEARCH.md "RESEARCH rework R2"): the
# RDNA3 wall closed via the manually-merged #1442/#1443 shipped in v2.12.0
# (2026-12-21T20:14Z, single-platform amd64 sha256:49291661…460e8,
# 517,790,285 B); the pack oids are triple-confirmed [R11][R12]; the deploy
# shape is Step 1/2 (real shas, the measured env set with the DFlash2 drafter
# at 15, q8-first on the PAIR-EXCLUSIVE r9700 pool). Owner answers: RQ5 space
# exists / full ramp no sync-hold (:54), RQ6 FLEET PIN BUMP 2.11.0→2.12.0 —
# owner-ordered, dated, outranks the never-hand-bump default (:55), RQ7 drafter
# 15 both lanes (:56).
#
# DESIGNED-RED until C15 dev lands: every arm below fails against today's
# shipped shape (pin 2.11.0, placeholder lfsShas, SPEC "0", replicas 0/0, no
# env adds). The deliberate-ABSENCE guard (R2 Step 1 "do not chart-widen") and
# the claim/window/served-id preservation arms are GREEN today and must stay
# green — a landing that widens the chart or moves the band reddens here.
#
# The cross-edit guard names C15 commits by their own subject tag and refuses
# charts/litellm/** + .opencode/** touches — C14 owns those files this round
# (DECISIONS fold: "no file overlap — verified"), and the branch carries both
# chunks' commits, so the check is per-commit attribution, not a branch diff.

from __future__ import annotations

import re
import subprocess

import radiance_testlib as R
import test_ad437_c08_fetch_quoting as c08  # same-directory: /tmp chart-copy render + sh -n/bash -n helpers

REPO_ROOT = R.REPO_ROOT
GPU_VALUES = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
FLEET_VALUES = REPO_ROOT / "charts" / "radiance" / "values.yaml"

# RESEARCH R2 [R11]/[R12] — re-grounded against the HF tree API this round,
# byte-identical to C06's comment-recorded oids; verbatim per the chunk.
OIDS = {
    "radiance-glimmer-q8-tp2": "1dcb04ba0680497be7d375e76ef7cd98fe1340496ced504318a0522866307c48",
    "radiance-glimmer-q4-tp2": "ab4b0d5df3a23d80851ef94325d73519c2d259b972a2940c7cf20bf5e6fb5a09",
}
ENV_ADDS = {
    "RADIANCE_MAX_NUM_BATCHED_TOKENS": "2048",
    "RADIANCE_PREFIX_CACHE_MIB": "4096",
    "RADIANCE_GPU_HEADROOM_MIB": "256",
}
KEEP = {  # R2 Step 4/5: required-five + identity bytes must not move
    "radiance-glimmer-q8-tp2": {"RADIANCE_MODEL_PATH": "/models/radiance/Muse-Glimmer-1.5-30B-IQ8R.rad",
                       "RADIANCE_KV_CACHE_DTYPE": "i8",
                       "RADIANCE_SERVED_ID": "muse-glimmer-30b-i8",
                       "RADIANCE_TP": "2", "RADIANCE_MAX_MODEL_LEN": "1048576"},
    "radiance-glimmer-q4-tp2": {"RADIANCE_MODEL_PATH": "/models/radiance/Muse-Glimmer-1.5-30B-IQ4R.rad",
                       "RADIANCE_KV_CACHE_DTYPE": "i8",
                       "RADIANCE_SERVED_ID": "muse-glimmer-30b-i4r",
                       "RADIANCE_TP": "2", "RADIANCE_MAX_MODEL_LEN": "1048576"},
}
# R2 Step 1 "deliberate absences" are graded in the authored-keys arm below
# (parsed authorship, never the subtree text — the comments DOCUMENT the holes).


def block(lane: str) -> dict:
    b = R.lane_block(lane)
    assert isinstance(b, dict), f"harness: no {lane}: block"
    return b


def env_of(lane: str) -> dict[str, str]:
    # [AD-437 C29, dated 2026-12-23: glimmer-q4-tp2 converted to the C27
    # `models:` list — the primary entry now carries the env bytes.
    # q8 stays single-entry and reads the container env list.]
    entries = ((block(lane).get("app-template") or {}).get("models"))
    if isinstance(entries, list) and entries:
        return {k: str(v) for k, v in entries[0].items() if str(k).startswith("RADIANCE_")}
    rad = ((block(lane).get("app-template") or {}).get("controllers") or {}).get("radiance") or {}
    ctr = (rad.get("containers") or {}).get("radiance") or {}
    return {e.get("name"): str(e.get("value")) for e in ctr.get("env") or [] if e.get("name")}


def fetch_of(lane: str) -> dict:
    entries = ((block(lane).get("app-template") or {}).get("models"))
    if isinstance(entries, list) and entries:
        return entries[0].get("fetch") or {}
    return ((block(lane).get("app-template") or {}).get("radianceFetch") or {})


def subtree_text(lane: str) -> str:
    return R.lane_block_text(lane)


# --- RQ6: the fleet pin, with its dated owner rider and the re-anchored ledger --

def test_c15_fleet_pin_is_2120_with_the_owner_rider():
    text = FLEET_VALUES.read_text()
    assert re.search(r'tag:\s*"2\.12\.0"', text), (
        "fleet pin is not 2.12.0 — the bump is an OWNER-ORDERED, dated exception to the never-hand-bump "
        "floor (DECISIONS :55); the renovate-lane expectation is superseded by that ruling")
    assert not re.search(r'tag:\s*"2\.11\.0"', text), "the superseded 2.11.0 pin survives beside 2.12.0"
    m = re.search(r"(?s).{600}tag:\s*\"2\.12\.0\".{2600}", text)
    window = m.group(0) if m else text
    assert re.search(r"2026-12-22", window) and re.search(r"[Oo]wner|DECISIONS", window), (
        "no dated owner-directive rider beside the pin (DECISIONS :55) — the exception must be legible "
        "at the byte, not only in the commit message")


def test_c15_digest_ledger_re_anchored_to_2120():
    # R2 [R10]/R17: the D2 ledger carried the stale 2.9.0 pair two bumps deep; the
    # landing re-anchors it to the 2.12.0 pair (manifest 49291661…460e8,
    # 517,790,285 B, single-platform amd64).
    text = FLEET_VALUES.read_text()
    assert re.search(r"49291661[0-9a-f]*460e8", text), "the 2.12.0 manifest digest is not in the ledger"
    assert re.search(r"517,?790,?285", text), "the 2.12.0 layer size is not in the ledger"
    assert re.search(r"2\.12\.0@sha256:49291661", text), "the ledger pair is not spelled per the tag@digest form"


# --- R2 Step 1/2: the subtree fields --------------------------------------------

def test_c15_glimmer_lfs_shas_are_the_card_oids():
    for lane, oid in OIDS.items():
        got = str(fetch_of(lane).get("lfsSha"))
        assert got == oid, (
            f"{lane}: lfsSha {got[:60]!r} — the grounding fill leg is RESEARCH R2 [R11]/[R12] "
            "(triple-confirmed); the marked hole retires with the space word (:54), and no other value "
            "is ever acceptable (never a guessed digest)")
        assert re.fullmatch(r"[0-9a-f]{64}", got), f"{lane}: not a 64-hex oid"


def test_c15_env_set_matches_the_measured_r2_recipe():
    for lane in OIDS:
        env = env_of(lane)
        assert env.get("RADIANCE_NUM_SPECULATIVE_TOKENS") == "15", (
            f"{lane}: SPEC {env.get('RADIANCE_NUM_SPECULATIVE_TOKENS')!r} — RQ7 (:56): the DFlash2 drafter "
            "runs at 15 on BOTH lanes (every published measurement used 15; C06's 0 switched it off)")
        for key, want in ENV_ADDS.items():
            assert env.get(key) == want, f"{lane}: {key} {env.get(key)!r}, want {want!r} (R2 Step 1)"


def test_c15_identity_bytes_unchanged():
    for lane, keep in KEEP.items():
        env = env_of(lane)
        for key, want in keep.items():
            assert env.get(key) == want, f"{lane}: {key} moved — C15 fills shas/env, it does not re-claim the lane"
        assert env.get("RADIANCE_ROPE_SCALING") is None, (
            f"{lane}: a rope byte appeared — 1048576 is the TRAINED window (FORM law, R2 §5)")


def test_c15_deliberate_absences_not_chart_widened():
    # R2 Step 1: measured defaults are ABSENT BYTES, not prose — the guard reads
    # the PARSED authorship (env names / fetch keys / block keys), never the
    # subtree text: both headers DOCUMENT these absences, and a text scan would
    # redden on the documentation itself (the cf-161 D40 authored-absence lesson).
    for lane in OIDS:
        authored = set(env_of(lane)) | set(fetch_of(lane)) | set(block(lane).get("app-template") or {})
        # [AD-437 C29, dated 2026-12-23: the fleet FORM makes glimmer-q4's
        # seqs explicit at the FORM default "8" — that one key is now
        # authored there by preservation, not chart-widening; q8 keeps
        # the R2 absence.]
        banned = ("RADIANCE_TP_WIRE", "RADIANCE_P2P", "tpWire", "p2p", "maxNumSeqs")
        if lane != "radiance-glimmer-q4-tp2":
            banned += ("RADIANCE_MAX_NUM_SEQS",)
        widened = sorted(k for k in authored
                         if k in banned or k.startswith("RADIANCE_SAMPLER"))
        assert not widened, f"{lane}: chart-widened keys {widened} — the measured shape runs on defaults (R2 Step 1)"
        if lane == "radiance-glimmer-q4-tp2":
            assert env_of(lane).get("RADIANCE_MAX_NUM_SEQS") == "8", (
                f"{lane}: seqs {env_of(lane).get('RADIANCE_MAX_NUM_SEQS')!r}, want the explicit "
                "FORM-default '8' the C29 conversion records")
            entries = (block(lane).get("app-template") or {}).get("models") or []
            assert entries and entries[0].get("pin") is True \
                and entries[0].get("priority") == 100, \
                f"{lane}: glimmer entry pin/priority drifted: {entries[:1]}"
        assert "RADIANCE_ROPE_SCALING" not in env_of(lane), \
            f"{lane}: a rope env appeared — the trained-window law lives in the env arm above"


def test_c15_no_per_lane_image_override():
    for lane in OIDS:
        rad = ((block(lane).get("app-template") or {}).get("controllers") or {}).get("radiance") or {}
        ctr = (rad.get("containers") or {}).get("radiance") or {}
        assert "image" not in ctr, (
            f"{lane}: a per-lane image override appeared — RQ6 ruled the FLEET pin (no E2 override; "
            "the swift-tp2 2.10.0 precedent is NOT to be copied here)")


# --- RQ5/ramp: pair-exclusive landing — AD-441 flip (q4 up, q8 down) ----------

def test_c15_ramp_pair_exclusive_in_tree():
    # [AD-441 C02, dated 2026-12-22: the owner hand-flipped live to verify
    # (q4 replicas 1, q8 replicas 0) and git catches up — q4 is the UP
    # lane (Medium order: 1), q8 rests at 0. The r9700 pool stays
    # pair-exclusive, so exactly one of the pair is at 1.]
    q8 = ((block("radiance-glimmer-q8-tp2").get("app-template") or {}).get("controllers") or {}).get("radiance") or {}
    q4 = ((block("radiance-glimmer-q4-tp2").get("app-template") or {}).get("controllers") or {}).get("radiance") or {}
    assert q4.get("replicas") == 1, (
        "q4 not at replicas 1 — the AD-441 flip (owner hand-flip verified live) "
        "catches git up to the UP lane")
    assert q8.get("replicas") == 0, (
        "q8 at replicas 1 in-tree — the r9700 pool is PAIR-EXCLUSIVE: both-at-1 = "
        "second pod Pending; q8 rests at 0 after the AD-441 flip (q8 support "
        "dropped from the Medium group)")
    t4 = subtree_text("radiance-glimmer-q4-tp2").lower()
    assert re.search(r"2026-12-22", t4) and re.search(r"ad-441|q4.*up|up lane", t4), (
        "the q4 subtree carries no dated AD-441 flip comment (q4 is the UP lane)")


def test_c15_staging_wording_transitioned_not_erased():
    for lane in OIDS:
        text = subtree_text(lane).lower()
        assert "staging" in text and "owner" in text, (
            f"{lane}: the staging tokens vanished — test_ad437_c06_glimmer.py's AC6 arm (wording class) "
            "must stay green on the TRANSITIONED comment, not on luck (chunk Comments task)")
        assert re.search(r"space word|space exists", text) and "2026-12-22" in text, (
            f"{lane}: no dated space-word transition in the comment (:54 — the gate wording retires to history, "
            "keeping the phrasing class)")


def test_c15_placeholder_census_and_neighbours():
    text = GPU_VALUES.read_text()
    # [AD-519, dated 2026-12-27: 6 -> 9 — the spellbreak lane's unbuilt-pack
    # holes (model path + fetch url + lfsSha) join the marked set; they fill
    # when the owner build leg grounds the pack, never by guess.]
    assert text.count("<PLACEHOLDER") == 9, (
        f"<PLACEHOLDER count {text.count('<PLACEHOLDER')}, want 9 — the glimmer lfsSha holes filled "
        "with C15 (12→10), the swift-flash pack-builder trio filled with C21b (10→6), the warpgate "
        "I-5/I-8 rows (6) and the AD-519 spellbreak unbuilt-pack trio (6→9)")
    for lane in OIDS:
        assert "<PLACEHOLDER" not in fetch_of(lane).get("lfsSha", ""), f"{lane} lfsSha still a marked hole"
    sf = str(fetch_of("radiance-swift-flash-tp2").get("lfsSha"))
    assert sf == "c02a01e98a6f1f498f0600f4a64e062f022d3a7555bff16be13ae55da00998f5", \
        "swift-flash's lfsSha is not the C21b grounded wimmmm sha"


# --- AC4: the rendered fetch.sh of both glimmer lanes carries the real shas ----

def test_c15_rendered_fetch_scripts_carry_real_shas_and_parse():
    for lane, oid in OIDS.items():
        script = c08._fetch_script(lane)
        assert f'LFS_SHA="{oid}"' in script, f"{lane}: rendered fetch.sh lacks the filled oid assignment"
        assert "<PLACEHOLDER" not in script, f"{lane}: rendered script still carries a marked hole"
        for shell in ("bash", "sh"):
            rc, err = c08._n(script, shell)
            assert rc == 0, f"{lane}: rendered fetch.sh fails {shell} -n after the fill: {err}"


# --- cross-edit guard: C15 commits stay out of C14's + opencode's files -------

def test_c15_commits_touch_no_litellm_or_opencode():
    # [Round-8, dated 2026-12-23: the `-n 40` window dropped the C15
    # commits once the branch caught up with main — the guard then
    # graded nothing and reddened on an unlanded premise. Search the
    # full ancestry for AD-437 C15 commits instead: the C15 word alone
    # also matches unrelated tickets' C15 chunks, so the AD-437 scope
    # is what keeps the graded set the round-3 one.]
    log = subprocess.run(["git", "log", "--format=%H %s", "HEAD"],
                         capture_output=True, text=True, check=True).stdout.splitlines()
    c15 = [ln.split()[0] for ln in log if re.search(r"AD-437.*\bC15\b", ln)]
    assert c15, (
        "designed-red naming C15: no commit on this branch carries the C15 id — the cross-edit guard "
        "cannot grade an unlanded chunk")
    forbidden = re.compile(r"^(charts/litellm/|\.opencode/)")
    allowed = re.compile(r"^charts/litellm/tests/")
    for sha in c15:
        files = subprocess.run(["git", "show", "--name-only", "--format=", sha],
                               capture_output=True, text=True, check=True).stdout.split()
        hits = sorted(f for f in files if forbidden.match(f) and not allowed.match(f))
        assert not hits, (
            f"{sha[:9]} (a C15 commit) touched C14/opencode files: {hits} — the round-3 fold verified "
            "NO file overlap (DECISIONS :86); the split must hold in the bytes. Test-session commits "
            "under charts/litellm/tests/ are exempt — the F5 sole-writer law, not a dev cross-edit.")
