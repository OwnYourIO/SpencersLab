# Shared helpers for the charts/litellm test suites (cf-179, agent-test
# session). Pattern home: charts/llama-swap/tests/llama_swap_testlib.py —
# extract-and-render over `helm template`, parsed-YAML comparisons, never
# bytes (Helm toYaml drops comments, so only the semantic tree is stable).
# AM-17 owner-review rename: the chart ai-router became litellm (the
# release identity is litellm, the seat renders the Service gpu-litellm; the
# PUBLIC ingress host ai-router.spencerslab.com and the ingress subdomain key
# ai-router stay — the suites' ai-router-* filenames stay too for the same
# reason: zero churn in the cited test inventory).
#
# The canonical render is the plan-Commands one, with the AM-22 post-DB+SSO
# legs (the ES reads all FOUR bitwardenIds keys post-D38/D39 — unset ones
# would render the chart placeholder sentinel, the placeholder-handling
# class; the DATABASE_URL/pg_password legs ride the database.enabled gate,
# default FALSE in the chart, so the canonical render stays gate-off):
#   helm template litellm charts/litellm \
#     --set domain=spencerslab.com --set clusterName=gpu \
#     --set bitwardenIds.litellm=test-uuid \
#     --set bitwardenIds.litellm_salt_key=test-uuid \
#     --set bitwardenIds.litellm_pg=test-uuid \
#     --set bitwardenIds.litellm_sso=test-uuid
# Falsifiers never touch disk: they deep-copy the PARSED config (or render an
# -f overlay derived from the chart's own values) and re-run the pure checker,
# mirroring charts/llama-swap/tests/test_peer_uniqueness.py.
#
# Live re-probes of the four EXPLORE `[live-unprobed]` facts, recorded here for
# the C02/C07 suites that lean on them (agent-test, 2026-12-09, read-only MCPs;
# every value is a point-in-time observation, re-probed at the C07 live leg —
# none of it is asserted by an offline test):
#   1. Prometheus baseline: `count({__name__=~"llama_swap.*"})` and
#      `count({__name__=~"litellm_.*"})` over datasource `prometheus` both
#      returned NO series on 2026-12-09 — the zero-llama_swap-series prior
#      read CONFIRMED, and the zero-litellm-series pre-sync baseline for C07
#      checklist item 1 is now offline-recorded too.
#   2. Live replicas (readonly-gpu-kubernetes, ns default, apps/v1):
#      gpu-radiance-long-context 1/1, gpu-radiance-q435 1/1, six other
#      gpu-radiance* lanes 0/0, gpu-llama-swap 1/1 — exactly the resting
#      shape the D15 chain hides (C07 item 2).
#   3. Loki selector `{app_kubernetes_io_name="llama-swap"}` (uid
#      P8E80F9AEF21F6940) returns lines; the pod name rides structured
#      METADATA (pod=...), not an index label — EXPLORE §5 shape CONFIRMED.
#   4. Live Grafana dashboard search for "radiance" returns uid `radiance` and
#      `radiance Copy` in folder Inference; NO `radiance-fleet` and no
#      litellm dashboard — the inline entries are git-only until owner leg 4.

from __future__ import annotations

import copy
import functools
import json
import re
import shutil
import subprocess
from pathlib import Path

import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
TESTS_DIR = CHART_DIR / "tests"
GOLDEN_DIR = TESTS_DIR / "golden"
CATALOG = REPO_ROOT / ".opencode" / "opencode.jsonc"

RELEASE = "litellm"
# The plan-Commands canonical --set trio (bitwardenIds.litellm gets a
# sentinel-shaped test value so the render carries no real UUID and no
# OVERRIDE_VIA_* string) plus the AM-19 salt leg and the AM-22 pg+sso legs:
# the ES renders the LITELLM_SALT_KEY/GENERIC_CLIENT_*/(gate-on) pg_password
# entries reading their bitwardenIds keys, so the test render sets ALL FOUR
# (unset ones would carry the chart placeholder sentinel into the manifest —
# AC2's law is a sentinel-free render). The DSN leg rides the root
# database.enabled gate (chart default FALSE, seat TRUE, D38): the canonical
# render is gate-off; gate-on truths are graded with an explicit overlay.
CANONICAL_SETS = [
    "--set", "domain=spencerslab.com",
    "--set", "clusterName=gpu",
    "--set", "bitwardenIds.litellm=test-uuid",
    "--set", "bitwardenIds.litellm_salt_key=test-uuid",
    "--set", "bitwardenIds.litellm_pg=test-uuid",
    "--set", "bitwardenIds.litellm_sso=test-uuid",
]

IMAGE = "ghcr.io/berriai/litellm:1.115.1"  # D9 pin — never latest/main; 1.115.1 re-pinned 2026-12-25 in the AD-503 test round against charts/litellm/values.yaml (the 1.115.0 pin was a pre-existing stale baseline red; the AD-503 Quick research pins LiteLLM v1.115.1)
# main sync (2026-12-13, dated re-pin per the AM-25 precedent: main's renovate d79d18a0f bumped
# the shipped tag to the bare form 1.113.4 and test_render AC4 grades the pin against the render;
# upstream release notes for 1.113.3/1.113.4 verified 2026-12-13 touch spend-ledger delivery,
# FIPS images, Bedrock web_search and MCP tools/list SPEED — zero change to the prometheus label
# tables, the Router.__init__ key validator, the health loop or the MCP name law this suite pins,
# so the D25_EMITTED/D36/D41 tables stay valid patch-series citations; a MINOR bump still forces
# re-derivation). Upstream publishes bare and v-prefixed tags alike, the pin mirrors the shipped
# string; the older digs are tagged at 1.113.0 and remain the live authority with the C07
# item-15 census.
PORT = 4000
# The cf-178 addressing law moved down a layer: every exposed name resolves.
# The bare `gpu-radiance` release (chart key `radiance`, no lane suffix) is
# matched too — the sim of 2026-12-09 caught the suffix-less host escaping a
# narrower regex.
LANE_HOST_RE = re.compile(r"^http://(gpu-radiance|gpu-radiance-[a-z0-9-]+)\.default\.svc\.cluster\.local:8000/v1$")
PASSTHROUGH_BASE = "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"

# AD-388 C04 (owner ruling 2026-12-19, DECISIONS.md, dated): the ONE
# sanctioned embedding row rides the gpu-llama-swap api_base — D42a's
# passthrough census and radiance-only census carve it out BY IDENTITY
# (openai/-prefixed model + this exact name + this exact api_base), never by
# class. Anything else on that api_base, or any other openai/ row, still
# reddens every D42a arm.
C04_EMBED_MODEL_NAME = "qwen3-embedding-0.6b"


def is_c04_embedding(entry: dict) -> bool:
    return (str(entry.get("model_name")) == C04_EMBED_MODEL_NAME
            and str((entry.get("litellm_params") or {}).get("model", "")).startswith("openai/")
            and (entry.get("litellm_params") or {}).get("api_base") == PASSTHROUGH_BASE)


# AD-403 C02 (owner ruling Q5, 2026-12-20, DECISIONS.md, dated): the ONE
# sanctioned whisper row rides the same gpu-llama-swap api_base — the D42a
# family's censuses carve it out BY IDENTITY (this exact name + this exact
# wire id + this exact api_base), never by class. The identity keys on the
# FULL wire id, so the D42a teeth — a re-planted `custom_openai/whisper-large-v3`
# under the same name — still redden every arm that plants them.
AD403_WHISPER_MODEL_NAME = "whisper-large-v3"
AD403_WHISPER_MODEL = "openai/whisper-large-v3"


def is_ad403_whisper(entry: dict) -> bool:
    return (str(entry.get("model_name")) == AD403_WHISPER_MODEL_NAME
            and str((entry.get("litellm_params") or {}).get("model", "")) == AD403_WHISPER_MODEL
            and (entry.get("litellm_params") or {}).get("api_base") == PASSTHROUGH_BASE)

# AD-401 (2026-12-21): the C03 swift-spellbreaker row joins the D42a census BY
# IDENTITY — a bare served-id row (the Q5 ruling keeps the id stable so the
# consumer contract is a one-line change at artifact time), never a class
# loosening: same carve shape as the AD-388 C04 embedding row above.
AD401_BARE_MODEL_NAME = "swift-spellbreaker-q6k"
AD401_BARE_WIRE = f"hosted_vllm/{AD401_BARE_MODEL_NAME}"
# The two breakout lanes' engines: outside the catalog trio table by design
# (AD-401 registers no provider rows), so every snapshot/rung gate that reads
# the trio table names these explicitly instead of widening a class.
AD401_LANE_ENGINES = frozenset({"nemochonk-nano-radiance-tp2", "swift-flash-tp2"})


def is_ad401_bare_row(entry: dict) -> bool:
    return (str(entry.get("model_name")) == AD401_BARE_MODEL_NAME
            and str((entry.get("litellm_params") or {}).get("model", "")) == AD401_BARE_WIRE)


# [AD-437 C05, dated: the two new non-lane rows join the D42a census by IDENTITY
# (the chunk's row ids — vision rides the Fast backend, the Experiment row the
# glimmer leg), the same carve-out pattern as the embedding/whisper rows; never
# a class loosening.]
# [AD-441 C01, dated 2026-12-22: the tier surface renames Fast/Smart to
# Small/Medium and adds Large/Experiment (DECISIONS D15/D22/D23); the bare
# muse-glimmer-30b-i8 row becomes the order: 1 member of the Experiment
# group, so the Experiment identity keys on the group name now.]
TIER_MODEL_NAMES = ("Small", "Medium", "Large", "Experiment")

# [AD-437 C26, dated 2026-12-23: the fleet bare rows join the
# openai/-prefixed surface by IDENTITY (name + wire id + the fleet host),
# the same carve-out pattern as the embedding/whisper rows. Bare rows:
# endpoint-driven dispatch, no model_info, no mode. [AD-437 C29/C30,
# dated 2026-12-23: ming repointed to glimmer-q4-tp2 (C29) and breeze
# joined on swift-tp1 (C30) — four bare rows now.]
C26_FLEET_BARE_ROWS = {
    "qwen3-asr-1.7b": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
    "ming3-tts-0.5b": "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1",
    "qwen3-embedding-4b": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
    "breeze-tts-2": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
}


def is_c26_fleet_bare_row(entry: dict) -> bool:
    host = C26_FLEET_BARE_ROWS.get(str(entry.get("model_name")))
    return (host is not None
            and str((entry.get("litellm_params") or {}).get("model", "")) == f"openai/{entry.get('model_name')}"
            and (entry.get("litellm_params") or {}).get("api_base") == host
            and (entry.get("litellm_params") or {}).get("api_key") == "none"
            and "model_info" not in entry)


# [feat-voice-pipecat-ha C01, dated 2026-12-23: the group names and
# model_info.ids were renamed Voice->Listen and Speech->Speak (Q1: BOTH);
# the members, hosts and orders below are the pre-rename shape, unchanged.]
# [AD-437 C31, dated 2026-12-23: the Listen/Speak/Embedding tier groups
# beside the bare rows — openai/ prefix, order inside litellm_params,
# model_info carrying ONLY a distinct id. Keyed by (model_name,
# model_info.id) -> (model, api_base, order); the exact param/info
# sets are the shape, so a mode/timeout/window byte on any member
# breaks the identity instead of being absorbed.]
# [feat-voice-pipecat-ha C10, dated 2026-12-27: the dev trace proved
# LiteLLM v1.115.1 reads config model_info.mode into group info, so
# the Listen row alone carries mode: audio_transcription beside its
# id; Speak/Embedding stay id-only (no TTS/audio_speech literal
# exists). Every other info byte still breaks the identity.]
C31_TIER_GROUPS = {
    ("Listen", "listen-qwen3-asr-1.7b"): (
        "openai/qwen3-asr-1.7b",
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", 1),
    ("Speak", "speak-ming3-tts-0.5b"): (
        "openai/ming3-tts-0.5b",
        "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1", 1),
    ("Speak", "speak-breeze-tts-2"): (
        "openai/breeze-tts-2",
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", 2),
    ("Embedding", "embedding-qwen3-embedding-4b"): (
        "openai/qwen3-embedding-4b",
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", 1),
}


def is_c31_tier_group_row(entry: dict) -> bool:
    info = entry.get("model_info") or {}
    want = C31_TIER_GROUPS.get((str(entry.get("model_name")), info.get("id")))
    if want is None:
        return False
    # C10 exception: the proxy reads config model_info.mode, so
    # Listen alone carries it; a mode on any other member (or a
    # wrong Listen mode) breaks the identity.
    if str(entry.get("model_name")) == "Listen":
        if set(info) != {"id", "mode"} or info.get("mode") != "audio_transcription":
            return False
    elif set(info) != {"id"}:
        return False
    model, api_base, order = want
    params = entry.get("litellm_params") or {}
    return (set(params) == {"model", "api_base", "api_key", "order"}
            and params.get("model") == model
            and params.get("api_base") == api_base
            and params.get("api_key") == "none"
            and params.get("order") == order
            and set(entry) == {"model_name", "litellm_params", "model_info"})

C05_VISION_MODEL_NAME = "vision"
C05_EXPERIMENT_MODEL_NAME = "Experiment"


def is_c05_vision_row(entry: dict) -> bool:
    return str(entry.get("model_name")) == C05_VISION_MODEL_NAME


def is_c05_experiment_row(entry: dict) -> bool:
    return str(entry.get("model_name")) == C05_EXPERIMENT_MODEL_NAME

# --- cf-205: the lane rename SNAPSHOT (owner rulings D-P34/D-P35; cf-255; D-P38..D-P41) --
# FOUR ERAS live in this table's shape and the checker must read all of them:
#   pre-C08  — the nine `lane-*` dash deployments (banned ever after by LANE_NAME_HISTORY);
#   C08/D-P35 — the nine pipe values (`lane:<name>`, the Q1 word `lane:1m` settled);
#   cf-255    — the Swift PAIR joined the render directly as `lane-swift`/
#              `lane-swift-tp2` (dash style, names IN their own era);
#   C13/D-P38 — owner law `lane:<model>[-i4r]-<tp>-<window>`: the pipe was a MISREAD
#              (model|tp|ctx vocabulary, not literals), every name carries
#              model+tp+window and `-i4r` only breaks a KV-class collision. The KEYS
#              below are the C12-close spellings (nine pipes + the two cf-255 dashes),
#              the VALUES are the three-slot finals every lane/chain/alias arm grades
#              the render against. The PIPE BOOT PROBE the C08 header said LOUD stays
#              MOOTED BY SUPERSESSION (D-P38): these names carry only the colon form
#              the booted router already serves (route:* precedent).
# Every hop sibling SURVIVES (zero backends retired), so each row's engine wire id and
# api_base host ride every re-snap byte-unchanged — that pairing is what the alias/chain
# arms grade against this table, and why a name is always asked BY ENGINE. The
# model_group_alias KEYS (the raw served ids) are byte-unchanged: clients keep
# addressing them. The chain's hop/terminal literals are DERIVED from this table, never
# recalled (the C07-era derivation law).
LANE_RENAME: dict[str, tuple[str, str, str]] = {
    # [AD-437 C07 convergence, dated 2026-12-21 (coord ruling): the SNAPSHOT is
    # reshaped to the SHIPPED 7-lane reality — own-era keys (the AD-401/C05
    # arrival pattern: a key is never stale on arrival), engine + host columns
    # read from the shipped render. The thirteen C12-era keys move to the
    # HISTORY tuple as literals (the ban list keeps every spelling); the engine
    # column now equals the catalog's 4 surviving trios | NO_CATALOG_TRIO_ENGINES.]
    "lane:flash-tp1-524k":       ("lane:flash-tp1-524k",       "qwen3.8-flash-next-tp1", "gpu-radiance-flash-tp1"),
    "lane:flash-tp2-524k":       ("lane:flash-tp2-524k",       "qwen3.8-flash-next-tp2", "gpu-radiance-flash-tp2"),
    "lane:swift-tp1-1m":         ("lane:swift-tp1-1m",         "swift-qwen4-35b-tp1",    "gpu-radiance-swift-tp1"),
    "lane:swift-tp2-1m":         ("lane:swift-tp2-1m",         "swift-qwen4-35b-tp2",    "gpu-radiance-swift-tp2"),
    "lane:swift-flash-tp2-524k": ("lane:swift-flash-tp2-524k", "swift-flash-tp2",        "gpu-radiance-swift-flash-tp2"),
    "lane:glimmer-q4-tp2-1m":    ("lane:glimmer-q4-tp2-1m",    "muse-glimmer-30b-i4r",            "gpu-radiance-glimmer-q4-tp2"),
    "lane:glimmer-q8-tp2-1m":    ("lane:glimmer-q8-tp2-1m",    "muse-glimmer-30b-i8",             "gpu-radiance-glimmer-q8-tp2"),
    # [AD-519, dated 2026-12-27: the parked spellbreak lane joins the shipped
    # reality — unbuilt pack (PLACEHOLDER fetch identity in the gpu subtree),
    # served id the repo-local best guess (coord ruling 5).]
    "lane:glimmer-spellbreak-tp2-1m": ("lane:glimmer-spellbreak-tp2-1m", "muse-glimmer-30b-spellbreak", "gpu-radiance-glimmer-spellbreak-tp2"),
    # [AD-537, dated 2026-12-30: the runtime-adapter child lane — the engine
    # addresses the loaded Spellbreak PEFT child as <base>:<adapter> on the
    # SAME swift-tp2 host (RESEARCH A3; the C02 lora: arm). Colon wire id has
    # no in-repo precedent; the router pass-through probe is the owed cluster
    # leg and the lane rides parked until it lands.]
    "lane:swift-spellbreak-tp2-1m": ("lane:swift-spellbreak-tp2-1m", "swift-qwen4-35b-tp2:spellbreak", "gpu-radiance-swift-tp2"),
}
LANE_NAMES = {old: new for old, (new, _engine, _host) in LANE_RENAME.items()}
# [AD-437 C07: the shipped lane engines that carry NO catalog trio row by
# design — the AD-401 breakout (nemochonk dropped at C05; swift-flash survives)
# plus the two C06 glimmer packs. The c08 engine-column check reads
# trio_ids | this set.]
NO_CATALOG_TRIO_ENGINES = frozenset(
    {"swift-flash-tp2", "muse-glimmer-30b-i4r", "muse-glimmer-30b-i8",
     # AD-519: the spellbreak pack has no catalog trio row (unbuilt, parked).
     "muse-glimmer-30b-spellbreak",
     # AD-537: the runtime-adapter child id is an engine child-card, never a
     # catalog row (D-P2 keeps it off the gpu-ai map; colon catalog keys
     # unexercised).
     "swift-qwen4-35b-tp2:spellbreak"})
# Every RETIRED spelling the lane surface has ever carried, oldest era first. The
# rename and chain arms ban all of them, so a half-swept row or a stale-era chain
# target reddens two eras after its own rename instead of quietly surviving the
# next re-snap. [AD-437 C07: the ban list holds RETIRED spellings ONLY — the
# reshape's keys ARE the current names, so *LANE_RENAME is deliberately gone;
# the retired C12-era keys ride here as literals.]
LANE_NAME_HISTORY: tuple[str, ...] = (
    "lane-flash-next", "lane-flash-next-tp1", "lane-flash-next-i4r",
    "lane-q27", "lane-q27-tp2", "lane-q27-i4r",
    "lane-long-context", "lane-q435", "lane-q435-tp2",
    "lane:flash", "lane:flash|tp1", "lane:flash|i4r",
    "lane:27b", "lane:27b|tp2", "lane:27b|i4r",
    "lane:524k", "lane:1m", "lane:tp2-262k",
    "lane-swift", "lane-swift-tp2",
    "lane:nemo-tp2-524k",
)
# The engine column is the era-invariant handle: a lane's wire id never moves across a
# rename, its name always does, so every arm that needs a lane NAME asks by ENGINE.
LANE_BY_ENGINE = {engine: new for (new, engine, _host) in LANE_RENAME.values()}


def lane_name(engine: str) -> str:
    """The SNAPSHOT's current name for a lane engine wire id (KeyError on an engine no
    lane row carries — the C12 derivation law, homed here so no arm spells a literal)."""
    return LANE_BY_ENGINE[engine]

# --- cf-205 C13: the route rows' BACKEND legs (owner rulings D-P40 + D-P42) -------------
# The 70 grammar rows ride exactly two BACKENDS after this wave: the 30 q435-family rows
# move to the Swift TP2 leg (D-P40) and the 40 long-context-family rows to the flash TP1
# 524k leg (D-P42). Each leg carries the PACK whose effort vocabulary and priority ladder
# its rows' bytes were authored against — D-P42 words the carry ("the flash vocabulary
# carries — same pack family") and D-P40 leaves every effort/stamp byte untouched — plus
# the RUNG, which is the family's own (524288 / 1048576): no rung moves, so neither the
# catalog limits nor the chain membership move with the retargets (D-P43).
# A PACK key is one of the two lanes RESEARCH R1 §1 probed (`long-context`, `q435`), not
# a claim that the leg below is that lane: the two lanes the retargets leave behind keep
# their lane rows and their chain roles with zero route consumers (D-P42: "per owner
# ruling, NOT omission").
ROUTE_LEGS_CF205_C13: dict[str, tuple[str, str, str, int]] = {
    # leg -> (pack, engine wire id, api_base host, rung)
    # [AD-437 C05, dated: the Fast/Smart tiers retargeted onto the swift legs.
    # The leg KEYS are era labels — the C13 pack carriers — and stay; the
    # BACKENDS beneath them moved (read from the shipped render). Fast leg
    # (long-context pack, the 41 top-rung rows) now rides the swift-tp1 backend
    # at the 1048576 rung; Smart leg (q435 pack, the 36 rows) rides the
    # swift-flash-tp2 backend at 524288. The pack each leg carries is unchanged
    # (the retarget moves backends, not row-to-pack grammar), so route_lane_v3,
    # PACK_OF_LEG and the matrices keep their bytes.]
    # [AD-437 ROUND-3 C16 re-pin, dated 2026-12-22 (DECISIONS :53, RQ3): the
    # Smart leg's BACKEND retargeted again — off the parked swift-flash lane
    # onto the LIVE lane:flash-tp2-524k (engine qwen3.8-flash-next-radiance-tp2
    # @ gpu-radiance-flash-tp2, the lane's own served window 524288 — the rung
    # column stays the backend lane's SERVE face; the grammar rows themselves
    # render 1048576 per C09, and the owner-ordered rung/backend seam is stated
    # in the chart's values comment). Fast leg unchanged.]
    "flash-tp1": ("long-context", "swift-qwen4-35b-tp1",
                  "gpu-radiance-swift-tp1", 1048576),
    "glimmer-q4": ("q435", "muse-glimmer-30b-i4r",
                  "gpu-radiance-glimmer-q4-tp2", 1048576),
}
LEG_BY_HOST = {host: leg for leg, (_pack, _engine, host, _rung) in ROUTE_LEGS_CF205_C13.items()}
LEG_BY_PACK = {pack: leg for leg, (pack, _engine, _host, _rung) in ROUTE_LEGS_CF205_C13.items()}


def leg_parts(leg: str) -> tuple[str, str, str, int]:
    """(pack, engine wire id, api_base host, rung) of a route backend leg."""
    return ROUTE_LEGS_CF205_C13[leg]


def route_leg_of_host(host) -> str | None:
    """The route leg an api_base host belongs to, or None (a lane the grammar rows do
    not ride — including the two legs D-P40/D-P42 vacated)."""
    return LEG_BY_HOST.get(str(host or ""))

# Lane group-name grammar, era-tolerant: every `lane-*`/`lane:*` spelling matches, so a
# census classifier holds green across a rename window while the exact bytes stay the
# LANE_RENAME SNAPSHOT's job. The pipe inside the class is a literal.
LANE_NAME_RE = re.compile(r"^lane[:-][a-z0-9][a-z0-9|-]*$")


def is_lane_name(name) -> bool:
    return LANE_NAME_RE.match(str(name)) is not None

# C02 alias contract — suffixes, not full literals: the colon spelling is
# probe-gated (OQ-8) and the hyphen fallback must not need test edits, so the
# separator is always DERIVED from the rendered config (route_sep), never
# hardcoded by a test.
#
# cf-205 C09 (owner rulings D-P34/D-P35, 2026-12-13): the authorized route
# surface is EXACTLY the 70-row grammar — 10 bases × 7 keys (base + six
# variants), derived from the two tuples below so the census
# (want_routes = len(ROUTE_SUFFIXES)) and every matrix arm follow the plan of
# record and no count is recalled. [cf-259 C03, dated 2026-12-14: the era is
# now 77 rows — 11 bases × 7 keys (Q12/D18 appends `review-chunk`); the
# derivation below is unchanged and the census still recalls nothing.]
#
# HISTORY (v1/v2 groups, retired to this comment per chunks/C09.md Tests; the
# waves C02/C03/C07 authored them by the same derive-don't-recall law):
# ROUTE_SUFFIXES was ROUTE_SUFFIXES_PRE_CF205 (planning, research, explore,
# code, runner, flash-local, urgent, low, large-context, dense-local) + 18
# role×difficulty rows (C02) + 8 standalone tier rows (C03) + 24 role×tier
# rows (C07) = 60. D-P34 folds research/explore/code in as grammar bases,
# keeps the 41 surviving v1/v2 rows byte-identical, and moves the 16 rows
# named in ROUTE_RETIRED_CF205_V3 out. The grouping stays data (not prose) in
# ROUTE_ADDED_CF205_V3 / ROUTE_RETIRED_CF205_V3 because the C09 ledger arm
# DERIVES the 44/16/26 split from them — the wave-window reds keep reading as
# plan order, never as alias drift.
ROUTE_ROLES_CF205_V3 = ("coord", "explore", "research", "plan", "test", "code",
                        "dev", "review-full", "deploy", "debug",
                        # [AD-296 C01, dated 2026-12-17: `review` -> `review-full`
                        # IN PLACE — the owner's role order keeps its bytes and the
                        # rename is not a growth; the seven old keys ride
                        # ROUTE_RETIRED_AD296_V3, the seven new ones
                        # ROUTE_ADDED_AD296_V3.]
                        # cf-259 Q12/D18 (2026-12-14): the 11th base APPENDS —
                        # the doctrine table and the catalog pick block both land
                        # it after `debug`, and route_lane_v3's longest-base match
                        # keeps `review-chunk` off the `review` family's leg.
                        "review-chunk")
ROUTE_VARIANTS_CF205_V3 = ("", "-low", "-high", "-urgent", "-interactive", "-hard", "-easy")
ROUTE_SUFFIXES_CF205_V3 = tuple(
    f"{role}{variant}"
    for role in ROUTE_ROLES_CF205_V3
    for variant in ROUTE_VARIANTS_CF205_V3
)
ROUTE_SUFFIXES = ROUTE_SUFFIXES_CF205_V3

# chunks/C09.md "Retire (16 rows)": keys that leave model_list AND the
# context_window_fallbacks map with C09. Legacy seven — planning (superseded
# by route:plan), flash-local, dense-local, runner, urgent, low, and
# large-context LAST (the OLD D15 target; C08 re-pointed the chain to
# lane:524k/lane:1m, so retiring the row breaks no chain — the chain arms
# grade that zero-reference fact). Standalone tiers eight: D-P34 removes
# standalone urgency addressing — tiers ride the composed role rows from here
# on. Plus the C07 leftover coord-normal: no -normal variant exists (the base
# IS Normal).
ROUTE_RETIRED_CF205_V3 = (
    "planning", "flash-local", "dense-local", "runner", "urgent", "low", "large-context",
    "interactive", "high", "normal",
    "interactive-q435", "urgent-q435", "high-q435", "normal-q435", "low-q435",
    "coord-normal",
)

# chunks/C09.md "Add (26 rows)": coord-high (the C07 minus-row law is dead —
# the uniform grammar gives every role all four tier rows) + the six variants
# each for explore/research/code (their base rows already exist, folded in) +
# all seven keys for plan (route:plan is a NEW key copying the route:planning
# bytes). KEPT = len(ROUTE_SUFFIXES) - len(ROUTE_ADDED_CF205_V3) == 44.
# [cf-259 C03, dated 2026-12-14: with ROUTE_ADDED_CF259_V3's seven keys the
# era arithmetic is KEPT = 77 − 26 − 7 == 44 — the same 44 kept rows, one
# more dated added ledger between the derivation and the total.]
ROUTE_ADDED_CF205_V3 = (
    "coord-high",
    *(f"{role}{variant}" for role in ("explore", "research", "code")
      for variant in ROUTE_VARIANTS_CF205_V3 if variant),
    *(f"plan{variant}" for variant in ROUTE_VARIANTS_CF205_V3),
)

# cf-259 C03 (owner ruling Q12 / DECISIONS D18, 2026-12-14): the 11th base
# `review-chunk` joins the grammar as its OWN dated wave — a separate ledger
# tuple, because ROUTE_ADDED_CF205_V3/ROUTE_RETIRED_CF205_V3 are dated history
# and are never edited. KEPT = len(ROUTE_SUFFIXES) - 26 - 7.
ROUTE_ADDED_CF259_V3 = tuple(
    f"review-chunk{variant}" for variant in ROUTE_VARIANTS_CF205_V3
)

# AD-296 C01 (owner ruling Q11, dated 2026-12-17): the `review` base is RENAMED
# to `review-full` — the seven old keys retire into their own dated ledger and
# the seven new keys join as their own dated added ledger, exactly the cf-259
# C03 pattern (the CF205 ledgers above are dated history and stay byte-frozen).
# A rename, not a growth: 11 bases and 77 rows before and after.
ROUTE_RETIRED_AD296_V3 = (
    "review", "review-low", "review-high", "review-urgent",
    "review-interactive", "review-hard", "review-easy",
)
ROUTE_ADDED_AD296_V3 = tuple(
    f"review-full{variant}" for variant in ROUTE_VARIANTS_CF205_V3
)

# The grammar's lane law (D-P35, Q2 settled: the new roles mirror the landed
# six-role pattern): a base and its tier variants ride the role's base family;
# -easy switches to the q435 family, -hard to the long-context family. The values
# are PACK families (the R1 §1 keys the effort and ladder tables are keyed by);
# route_lane_v3 answers the C13 backend LEG each family currently rides, so a
# backend re-pin (a D-P40 or D-P42 shape) moves ROUTE_LEGS_CF205_C13 alone. The
# chain census and the SNAPSHOT tables both derive from this law, so the expected
# 524288-rung source count is arithmetic, never a recalled number.
ROLE_BASE_LANE_CF205_V3 = {
    "coord": "q435", "explore": "long-context", "research": "long-context",
    "plan": "long-context", "test": "q435", "code": "long-context",
    "dev": "long-context",
    # AD-296 C01 (2026-12-17): the base rides the same long-context family it
    # always did — the rename moves the NAME, not the backend.
    "review-full": "long-context", "deploy": "q435",
    "debug": "q435",
    # cf-259 Q12/D18: the card's "review-easy model" steer is a BACKEND steer —
    # the base and its tier cells ride the q435 (Swift-TP2) family, -hard keeps
    # the uniform lane law's long-context hop (route_lane_v3's variant rules).
    "review-chunk": "q435",
}


def route_lane_v3(suffix: str) -> str:
    """The backend LEG (ROUTE_LEGS_CF205_C13) a V3 grammar suffix renders on.

    Role resolution matches the LONGEST base: `review-full` and `review-chunk`
    share no prefix, but the longest-match law is what keeps a future shared
    prefix (or the pre-AD-296 `review`/`review-chunk` pair) from sending every
    longer cell to the shorter family's leg — silently, with -easy on the
    wrong backend (cf-259 C03)."""
    role = max((r for r in ROLE_BASE_LANE_CF205_V3 if suffix.startswith(r)),
               key=len, default=None)
    assert role is not None, f"suffix {suffix!r} names no grammar role"
    variant = suffix[len(role):]
    if variant == "-easy":
        return "flash-tp1"
    if variant == "-hard":
        return "glimmer-q4"
    return LEG_BY_PACK[ROLE_BASE_LANE_CF205_V3[role]]

def difficulty_pack(suffix: str) -> str:
    """The effort-vocabulary / priority-ladder PACK a grammar suffix grades on.

    The AD-437 global easy/hard flip (hard -> Smart, easy -> Fast) moved the
    BACKENDS while effort words and priority stamps stayed with the difficulty
    word: -easy always grades on the q435 vocabulary and ladder, -hard on the
    long-context ones, a base/tier row on its role's base family. Backend leg
    (route_lane_v3) and difficulty pack therefore no longer coincide, and
    every vocab/ladder reader keys on this, never on the host."""
    role = max((r for r in ROLE_BASE_LANE_CF205_V3 if suffix.startswith(r)), key=len, default=None)
    assert role is not None, f"suffix {suffix!r} names no grammar role"
    variant = suffix[len(role):]
    if variant == "-easy":
        return "q435"
    if variant == "-hard":
        return "long-context"
    return ROLE_BASE_LANE_CF205_V3[role]

# --- cf-205 C01: per-lane reasoning-effort vocabularies (RESEARCH R1 §1) -------
# The words are the radiance template's own accepted set (vendor card + the
# v2.9.0 boot-probe comment, doubly sourced); the vocabularies are DISJOINT, so
# no single word is legal on both live lanes. The C07-12 `/server_info` boot
# receipt is an OWNER probe still owed (D-P19) — which is why only these two
# lanes are graded at all: every other lane's set is unprobed and a guess there
# would red a row that the engine actually accepts. `off` is engine-side
# thinking-off handling (`none`/`minimal`/`off` all read the same), the word a
# client variant carries for "no thinking", never an alias default.
# [cf-205 C13, dated 2026-12-13 (D-P40/D-P42): the KEYS of the two tables below are PACK
# FAMILIES, named for the lane RESEARCH R1 §1 probed them on. A route row's vocabulary
# follows its pack, not the host it happens to ride, and the C13 retargets move backends
# only — so each leg of ROUTE_LEGS_CF205_C13 maps to its pack here, derived rather than
# spelled twice. The two lanes the retargets vacate keep their own entries: their lane
# rows still serve, and an effort byte placed there by a future era grades the same way.]
RADIANCE_LANE_BY_HOST = {
    "gpu-radiance-long-context": "long-context",
    "gpu-radiance-q435": "q435",
    **{host: pack for (pack, _engine, host, _rung) in ROUTE_LEGS_CF205_C13.values()},
}
EFFORT_VOCABULARY = {
    "long-context": ("low", "medium", "xhigh"),
    "q435": ("low", "high", "xhigh"),
}
# What the lane answers when the client sends nothing (R1 §1) — the reason the
# matrix's "default" cells OMIT the key instead of spelling it (D-P11).
EFFORT_LANE_DEFAULT = {"long-context": "xhigh", "q435": "high"}
EFFORT_OFF_WORD = "off"
# C02 passthrough rows named in the chunk itself (everything else in the
# passthrough group is derived from the catalog — vision `:caption`/`:tags`
# rows are read, never recalled).
PASSTHROUGH_NAMED = (
    "whisper-large-v3",
    "qwen3.8-flash-next-strata-q4",
    "qwen3.8-27b-q4", "qwen3.8-27b-q6", "qwen3.8-27b-q8", "qwen3.8-27b-q8-1m",
    "qwen3.6-35b-a3b-q8",
)
# whisper is audio_transcription, not a chat deployment (RESEARCH Q7/S52) —
# excluded from the 7200 chat-timeout arm only.
NON_CHAT_NAMES = {"whisper-large-v3"}


# ---------------------------------------------------------------------------
# Environment gating — skip ONLY on a missing environment (helm binary); a
# missing chart is implementation-missing and must FAIL LOUD naming C01
# (AGENTS.md: helm off PATH silently mass-skips — the suites guard the PATH
# recipe instead of trusting it).
# ---------------------------------------------------------------------------


def helm_available() -> tuple[bool, str]:
    if shutil.which("helm") is None:
        return False, "helm binary not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    return True, ""


def chart_landed() -> bool:
    return (CHART_DIR / "Chart.yaml").is_file()


def require_chart(chunk: str) -> None:
    assert chart_landed(), (
        f"charts/litellm/Chart.yaml is absent — the {chunk} implementation has not landed yet "
        "(designed-red: agent-test authored these contracts before dev; run the chunk first)"
    )


def deps_ready() -> tuple[bool, str]:
    if not list(CHART_DIR.glob("charts/app-template-*.tgz")):
        return False, "app-template dependency missing (run: helm dependency update charts/litellm)"
    return True, ""


# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------


def _render_raw(extra_sets: tuple[str, ...] = (), release: str = RELEASE,
                overlay: dict | None = None, overlay_json: str = "") -> str:
    """One helm render. `overlay` is an extra -f values file (planted
    falsifiers); `overlay_json` carries extra trailing argv (JSON list) for
    callers that need raw --set passthrough."""
    import tempfile

    cmd = ["helm", "template", release, str(CHART_DIR), *CANONICAL_SETS]
    cmd += [s for pair in zip(["--set"] * len(extra_sets), extra_sets) for s in pair]
    with tempfile.TemporaryDirectory(prefix="airouter-test-") as tmp:
        if overlay is not None:
            ov = Path(tmp) / "overlay.yaml"
            ov.write_text(yaml.safe_dump(overlay))
            cmd += ["-f", str(ov)]
        if overlay_json:
            cmd += json.loads(overlay_json)
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        if out.returncode != 0:
            raise AssertionError(f"helm template failed (rc={out.returncode}):\n{out.stderr[-3000:]}")
        return out.stdout


@functools.lru_cache(maxsize=None)
def _render_cached(extra_sets: tuple[str, ...], release: str, overlay_json: str) -> tuple:
    raw = _render_raw(extra_sets=extra_sets, release=release, overlay_json=overlay_json)
    docs = [d for d in yaml.safe_load_all(raw) if d]
    return tuple(_freeze(d) for d in docs), raw


def _freeze(obj):
    if isinstance(obj, dict):
        return {k: _freeze(v) for k, v in obj.items()}
    if isinstance(obj, list):
        return tuple(_freeze(v) for v in obj)
    return obj


def _thaw(obj):
    if isinstance(obj, dict):
        return {k: _thaw(v) for k, v in obj.items()}
    if isinstance(obj, (list, tuple)):
        return [_thaw(v) for v in obj]
    return obj


def render_raw(extra_sets: tuple[str, ...] = (), release: str = RELEASE) -> str:
    return _render_raw(extra_sets=extra_sets, release=release)


def render_docs(extra_sets: tuple[str, ...] = (), release: str = RELEASE) -> list[dict]:
    docs, _ = _render_cached(tuple(extra_sets), release, "")
    return _thaw(list(docs))


def render_docs_overlay(overlay: dict) -> list[dict]:
    """Canonical render with an extra -f values overlay (planted falsifiers on
    the VALUES side, e.g. `{"config": <mutated model_list>}`)."""
    raw = _render_raw(overlay=overlay)
    return [d for d in yaml.safe_load_all(raw) if d]


def find_kind(docs: list[dict], kind: str) -> list[dict]:
    return [d for d in docs if d.get("kind") == kind]


def one_kind(docs: list[dict], kind: str, chunk: str = "C01") -> dict:
    got = find_kind(docs, kind)
    assert len(got) == 1, f"expected exactly one {kind}, got {len(got)} ({chunk})"
    return got[0]


def deployment(docs: list[dict]) -> dict:
    return one_kind(docs, "Deployment")


def main_container(dep: dict) -> dict:
    ctrs = dep["spec"]["template"]["spec"]["containers"]
    assert len(ctrs) == 1, f"litellm ships exactly one container, got {len(ctrs)}"
    return ctrs[0]


def pod_annotations(dep: dict) -> dict:
    return (dep["spec"]["template"].get("metadata") or {}).get("annotations") or {}


def rendered_config(extra_sets: tuple[str, ...] = ()) -> dict:
    """Parse the ConfigMap data config.yaml (the LiteLLM front's whole config
    surface). Lookup is by the data KEY, not a name literal: the ConfigMap's
    metadata name is the dev's template choice; the contract is that exactly
    one ConfigMap carries config.yaml."""
    docs = render_docs(extra_sets=extra_sets)
    cms = [d for d in find_kind(docs, "ConfigMap") if "config.yaml" in (d.get("data") or {})]
    assert len(cms) == 1, (
        f"expected exactly one ConfigMap with a config.yaml key, got {len(cms)} "
        "(C01 templates/configmap-litellm.yaml renders .Values.config to data.config.yaml)"
    )
    cfg = yaml.safe_load(cms[0]["data"]["config.yaml"])
    assert isinstance(cfg, dict), "rendered config.yaml does not parse as a YAML mapping"
    return cfg


def chart_values() -> dict:
    return yaml.safe_load((CHART_DIR / "values.yaml").read_text())


# ---------------------------------------------------------------------------
# Config-shape readers (pure functions over the parsed config, so every
# checker can be proven to fire against an in-memory fabrication)
# ---------------------------------------------------------------------------


def model_list(cfg: dict) -> list[dict]:
    ml = cfg.get("model_list")
    assert isinstance(ml, list) and ml, "config has no non-empty model_list (C02 not landed?)"
    return ml


def route_sep(cfg: dict) -> str | None:
    """Separator used by the route alias surface (":" or "-"), DERIVED from
    the rendered config — the OQ-8 probe gate may flip the spelling and these
    suites must follow the config, not the prose. None = no route surface.
    [AD-437 ROUND-3 C16, dated: the F4 shape moved route names OFF model_list
    (groups are the impl class, the names are alias keys), so the sep derives
    from either side — the era-robust law is one separator across BOTH.]"""
    seps = {m.group(1) for e in model_list(cfg)
            if (m := re.match(r"^(?:impl:)?route([:-])[a-z0-9-]+$", str(e.get("model_name", ""))))}
    seps |= {m.group(1) for key in alias_map(cfg)
             if (m := re.match(r"^route([:-])[a-z0-9-]+$", str(key)))}
    assert len(seps) <= 1, f"mixed route alias separators {seps} — half a sweep landed"
    return seps.pop() if seps else None


def route_alias_entries(cfg: dict) -> dict[str, dict]:
    """suffix -> model_list entry for every route alias.
    [AD-437 ROUND-3 C16, dated: two eras read identically through this door —
    pre-F4 the name itself is the group; post-F4 (DECISIONS :52) the name is an
    alias KEY and the graded entry is its target group. Resolving the alias is
    what keeps every consuming arm GRADED, never silently vacuous: an empty
    return would drop the census to zero rows and turn 16 arms into green
    lies (the scout §5 / launch B warning).]"""
    sep = route_sep(cfg)
    if not sep:
        return {}
    out: dict[str, dict] = {}
    by_name = {str(e.get("model_name")): e for e in model_list(cfg)}
    for e in model_list(cfg):
        m = re.match(rf"^route{re.escape(sep)}([a-z0-9-]+)$", str(e.get("model_name", "")))
        if m:
            out[m.group(1)] = e
    for key, val in alias_map(cfg).items():
        m = re.match(rf"^route{re.escape(sep)}([a-z0-9-]+)$", str(key))
        if not m:
            continue
        target = str(val.get("model") if isinstance(val, dict) else val)
        e = by_name.get(target)
        if e is not None:
            out.setdefault(m.group(1), e)
    return out


def lane_entries(cfg: dict) -> dict[str, dict]:
    """model_name -> entry for the radiance lane deployments. Host-based on
    purpose: the classifier survives the cf-205 C08 rename (lane-* -> lane:*)."""
    out = {}
    for e in model_list(cfg):
        p = (e.get("litellm_params") or {})
        # The bare-id Experiment row now shares the glimmer-q8 host; it is not
        # a lane deployment and carries no timeout bytes — lane rows only.
        if is_lane_name(str(e.get("model_name", ""))) and LANE_HOST_RE.match(str(p.get("api_base", ""))):
            out[str(e.get("model_name"))] = e
    return out


def is_passthrough(entry: dict) -> bool:
    return str((entry.get("litellm_params") or {}).get("api_base", "")) == PASSTHROUGH_BASE


def lane_host(api_base) -> str | None:
    """The service host of a radiance lane URL, or None (passthrough/other).
    Exact-segment match on purpose: a substring test on `gpu-radiance-q435`
    would also claim the resting `-tp2` sibling, whose vocabulary is unprobed."""
    m = re.match(r"^http://([a-z0-9-]+)\.default\.svc\.cluster\.local:8000/v1$", str(api_base or ""))
    return m.group(1) if m else None


def effort_lane(api_base) -> str | None:
    """The effort-vocabulary lane of an api_base (cf-205 C01). None means the
    lane is UNPROBED — the caller reports it, never grades it."""
    host = lane_host(api_base)
    return RADIANCE_LANE_BY_HOST.get(host) if host else None


def variant_words(lane: str) -> tuple[str, ...]:
    """The client-side variant word set of a lane: its settable efforts plus the
    engine-side off word (cf-205 C04, RESEARCH R1 §1)."""
    return EFFORT_VOCABULARY[lane] + (EFFORT_OFF_WORD,)


def num(x, default=0):
    """Numeric coercion for config thresholds — a null or stray string must
    read as the default (and fail its threshold loudly), never TypeError the
    suite past the point where a red names the chunk."""
    return x if isinstance(x, (int, float)) and not isinstance(x, bool) else default


def passthrough_entries(cfg: dict) -> dict[str, dict]:
    return {str(e["model_name"]): e for e in model_list(cfg) if is_passthrough(e)}


def engine_id(entry: dict) -> str:
    return str((entry.get("litellm_params") or {}).get("model", "")).split("/")[-1]


def group_names(cfg: dict) -> list[str]:
    return [str(e.get("model_name")) for e in model_list(cfg)]


def alias_map(cfg: dict) -> dict:
    return ((cfg.get("router_settings") or {}).get("model_group_alias") or {})


def exposed_surface(cfg: dict) -> dict[str, list[str]]:
    """Every name LiteLLM lists on /v1/models -> list of providers/sources.
    cf-178 law: a bare name carried twice has NO clean route (the router
    resolves the FIRST match kind, D13/EXPLORE §9), so this is the uniqueness
    surface: model_name groups ∪ model_group_alias keys."""
    out: dict[str, list[str]] = {}
    for e in model_list(cfg):
        out.setdefault(str(e.get("model_name")), []).append("model_name")
    for key in alias_map(cfg):
        out.setdefault(str(key), []).append("model_group_alias")
    return out


def duplicate_exposed(cfg: dict) -> dict[str, list[str]]:
    return {k: v for k, v in exposed_surface(cfg).items() if len(v) > 1}


# [AD-441 C01, dated 2026-12-22 (DECISIONS D19/D27, Q-V3/Q-V1): the exactly-once
# law narrows to the sanctioned group duplicates only — Medium ×3 and
# Experiment ×2 as model_name, with distinct model_info.ids and the ruled
# order sets. [AD-437 C31, dated 2026-12-23: Listen ×1, Speak ×2 {1,2} and
# Embedding ×1 join the sanctioned set beside the bare rows.] [AD-519 C07,
# dated 2026-12-30: Medium widens to ×4 {1,2,3,4} — the parked spellbreak lane
# takes the failover tail seat beside its own lane row.] duplicate_exposed
# above stays the raw counter (it still flags the sanctioned pairs); this
# view is the law the shipped config must pass.]
SANCTIONED_GROUP_COUNTS = {"Medium": 4, "Experiment": 2, "Listen": 1, "Speak": 2, "Embedding": 1}
SANCTIONED_GROUP_ORDERS = {"Medium": {1, 2, 3, 4}, "Experiment": {1, 2},
                           "Listen": {1}, "Speak": {1, 2}, "Embedding": {1}}


def uniqueness_violations(cfg: dict) -> dict[str, list[str]]:
    """Names that break the AD-441 uniqueness law, with why.

    Every model_name outside the sanctioned groups must appear exactly
    once; a sanctioned group must appear exactly its ruled number of
    times, with distinct model_info.ids and the ruled order set inside
    litellm_params. Any alias key that shadows a model_name — sanctioned
    group or not — is a violation."""
    violations: dict[str, list[str]] = {}
    by_name: dict[str, list[dict]] = {}
    for entry in model_list(cfg):
        by_name.setdefault(str(entry.get("model_name")), []).append(entry)
    for name, rows in by_name.items():
        if name in SANCTIONED_GROUP_COUNTS:
            if len(rows) != SANCTIONED_GROUP_COUNTS[name]:
                violations.setdefault(name, []).append(
                    f"sanctioned group carries {len(rows)} rows, want {SANCTIONED_GROUP_COUNTS[name]}")
            ids = [(r.get("model_info") or {}).get("id") for r in rows]
            if len(set(ids)) != len(ids) or any(not i for i in ids):
                violations.setdefault(name, []).append(
                    f"sanctioned group model_info.ids are not distinct/non-empty: {ids}")
            orders = {(r.get("litellm_params") or {}).get("order") for r in rows}
            if orders != SANCTIONED_GROUP_ORDERS[name]:
                violations.setdefault(name, []).append(
                    f"sanctioned group order set is {sorted(o for o in orders if isinstance(o, int))}, "
                    f"want {sorted(SANCTIONED_GROUP_ORDERS[name])}")
        elif len(rows) != 1:
            violations.setdefault(name, []).append(
                f"name carried {len(rows)} times, want exactly once")
    for key in alias_map(cfg):
        if str(key) in by_name:
            violations.setdefault(str(key), []).append(
                "alias key shadows a model_name group")
    return violations


# [AD-441 follow-up, dated 2026-12-22 (owner correction; research pinned
# LiteLLM v1.114.2 + radiance v2.12.0): the D23 deferral lifts for local
# members. Every reasoning row declares model_info.reasoning_effort_levels
# (LiteLLM rounds an undeclared request level to the nearest declared
# one, `none` first); the two OpenRouter cloud members carry a
# template-family inference flagged UNPROVEN beside their rows. Keyed by
# (model_name, model_info.id) — lane/Small/vision rows carry no id. Bare
# non-reasoning rows (embedding/whisper/spellbreaker) carry no model_info
# and declare no levels. litellm_params.reasoning_effort stays forbidden
# on every row except the single AD-503 C03 `Quick` row, where exactly
# "none" is the ruled default-off byte (a per-deployment default on one
# single-member group, so no failover member can miss it; any other
# value, or the key on any other row, still reddens).]
REASONING_EFFORT_LEVELS: dict[tuple[str, str | None], tuple[str, ...]] = {
    ("Small", None): ("none", "low", "high", "xhigh"),
    # AD-503 C03, dated 2026-12-25: Quick is a single row on the Small
    # backend, so it keys on (Quick, None) with the full swift set — the
    # full set keeps rounding truthful; the thinking-off mechanism is the
    # litellm_params.reasoning_effort: "none" default, not a levels clamp.
    ("Quick", None): ("none", "low", "high", "xhigh"),
    ("Medium", "medium-glimmer-q4-tp2"): ("none", "low", "medium", "high", "xhigh"),
    ("Medium", "medium-swift-flash-tp2"): ("none", "low", "medium", "xhigh"),
    ("Medium", "medium-flash-tp2"): ("none", "low", "medium", "xhigh"),
    # AD-519 C07: the Medium spellbreak seat rides the glimmer five-word set,
    # the same set its lane row declares (one pack, one vocabulary).
    ("Medium", "medium-glimmer-spellbreak-tp2"): ("none", "low", "medium", "high", "xhigh"),
    ("Large", "large-qwen3.8-2.4t-a95b"): ("none", "low", "medium", "xhigh"),
    ("lane:flash-tp1-524k", None): ("none", "low", "medium", "xhigh"),
    ("lane:flash-tp2-524k", None): ("none", "low", "medium", "xhigh"),
    ("lane:swift-tp1-1m", None): ("none", "low", "high", "xhigh"),
    ("lane:swift-tp2-1m", None): ("none", "low", "high", "xhigh"),
    ("lane:swift-flash-tp2-524k", None): ("none", "low", "medium", "xhigh"),
    ("lane:glimmer-q4-tp2-1m", None): ("none", "low", "medium", "high", "xhigh"),
    ("lane:glimmer-q8-tp2-1m", None): ("none", "low", "medium", "high", "xhigh"),
    # AD-519: the spellbreak lane row carries the glimmer five-word set.
    ("lane:glimmer-spellbreak-tp2-1m", None): ("none", "low", "medium", "high", "xhigh"),
    ("vision", None): ("none", "low", "high", "xhigh"),
    ("Experiment", "experiment-glimmer-q8-tp2"): ("none", "low", "medium", "high", "xhigh"),
    ("Experiment", "experiment-qwen3.8-27b"): ("none", "low", "medium", "xhigh"),
    # AD-537 (owner decision 2, dated 2026-12-30): the runtime-adapter trio
    # declares its engine's own word-set — the swift child rows (lane row +
    # Small Uncensored) the swift four-word set, Medium Uncensored the
    # glimmer five-word set (the disjoint-vocabulary law above).
    ("lane:swift-spellbreak-tp2-1m", None): ("none", "low", "high", "xhigh"),
    ("Small Uncensored", "small-uncensored-swift-spellbreak-tp2"): ("none", "low", "high", "xhigh"),
    ("Medium Uncensored", "medium-uncensored-glimmer-spellbreak-tp2"): ("none", "low", "medium", "high", "xhigh"),
}


def check_reasoning_effort_levels(cfg: dict) -> list[str]:
    """Every reasoning row declares exactly its ruled levels and no other
    row declares any; no row carries a litellm_params.reasoning_effort
    default except the single AD-503 C03 `Quick` row, which must carry
    exactly "none". Pure over the parsed config so tests can plant
    falsifiers. A model_info block that declares no levels (the C31
    id-only group rows) is not a declaration — flagging it would grade
    absence as presence, so the unruled-row arm fires only on an actual
    reasoning_effort_levels key."""
    errs: list[str] = []
    seen: set[tuple[str, str | None]] = set()
    for entry in model_list(cfg):
        name = str(entry.get("model_name"))
        info = entry.get("model_info")
        effort = (entry.get("litellm_params") or {}).get("reasoning_effort")
        if effort is not None and not (name == "Quick" and effort == "none"):
            errs.append(f"{name} carries a litellm_params.reasoning_effort default — "
                        "per-deployment defaults mislead on failover, declare levels instead "
                        "(AD-503 C03 carve-out: Quick only, value exactly \"none\")")
        if not isinstance(info, dict):
            continue  # bare non-reasoning rows carry no model_info at all
        if "reasoning_effort_levels" not in info:
            continue  # id-only model_info declares nothing to grade
        key = (name, info.get("id"))
        want = REASONING_EFFORT_LEVELS.get(key)
        if want is None:
            errs.append(f"{name} (id={info.get('id')!r}) declares reasoning_effort_levels "
                        f"but is not a reasoning row: {info.get('reasoning_effort_levels')!r}")
            continue
        seen.add(key)
        got = tuple(info.get("reasoning_effort_levels") or ())
        if got != want:
            errs.append(f"{name} (id={info.get('id')!r}) reasoning_effort_levels is {got!r}, want {want!r}")
    missing = set(REASONING_EFFORT_LEVELS) - seen
    if missing:
        errs.append(f"reasoning rows missing from the model_list: {sorted(missing, key=str)}")
    return errs


def walk_keys(obj, path="$"):
    """Yield (path, key, value) for every mapping key in a parsed tree."""
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield f"{path}.{k}", str(k), v
            yield from walk_keys(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from walk_keys(v, f"{path}[{i}]")


def normalize_fallbacks(rs: dict) -> dict[str, list[str]]:
    """router_settings.context_window_fallbacks accepted shapes (RESEARCH
    Q5/S14): a list of single-key maps [{group: [targets]}] or a map of lists.
    Anything else is a shape error (returned under a __shape__ key)."""
    raw = rs.get("context_window_fallbacks")
    if raw is None:
        return {}
    out: dict[str, list[str]] = {}
    if isinstance(raw, dict):
        pairs = [(k, v) for k, v in raw.items()]
    elif isinstance(raw, list):
        pairs = []
        seen = set()
        for item in raw:
            if not isinstance(item, dict) or len(item) != 1:
                return {"__shape__": [f"entry {item!r} is not a single-key mapping"]}
            (k, v), = item.items()
            if str(k) in seen:
                # two entries for one source is ambiguous (precedence unclear),
                # and dict-merging here would silently drop the earlier hop
                return {"__shape__": [f"duplicate chain source {k!r} — one entry per source"]}
            seen.add(str(k))
            pairs.append((k, v))
    else:
        return {"__shape__": [f"context_window_fallbacks is {type(raw).__name__}"]}
    for k, v in pairs:
        # [AD-437 C05, dated: the restructured contract's shape is the FLAT
        # SCALAR MAP {source: terminal} — a scalar target wraps to the
        # one-element list the checkers iterate; both list forms stay accepted.]
        if isinstance(v, str):
            out[str(k)] = [v]
        elif isinstance(v, list):
            out[str(k)] = [str(t) for t in v]
        else:
            return {"__shape__": [f"targets for {k} are {type(v).__name__}, not a list-or-scalar"]}
    return out


def rung_of_group(cfg: dict, group: str) -> int | None:
    """Declared context rung of a chat group = its deployments' max_input_tokens
    (must be internally consistent; inconsistency surfaces in the rung
    checker, here the first value stands)."""
    rungs = set()
    for e in model_list(cfg):
        if str(e.get("model_name")) == group:
            mi = e.get("model_info") or {}
            rungs.add(mi.get("max_input_tokens"))
    if not rungs or rungs == {None}:
        return None
    assert len(rungs) == 1, f"group {group} declares conflicting rungs {rungs}"
    return int(next(iter(rungs)))


# ---------------------------------------------------------------------------
# Catalog reader (D16 source of truth — rungs and lane ids are READ from the
# live catalog, never from chunk prose)
# ---------------------------------------------------------------------------


def strip_jsonc(text: str) -> str:
    """Drop // and /* */ comments outside string literals — the catalog is
    strict JSON once comments go (its own vllm note documents that shape)."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            out.append(c)
            i += 1
            while i < n:
                out.append(text[i])
                if text[i] == "\\":
                    out.append(text[i + 1])
                    i += 2
                    continue
                if text[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            i += 2
            while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
                i += 1
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


@functools.lru_cache(maxsize=1)
def catalog_gpu_models() -> dict:
    doc = json.loads(strip_jsonc(CATALOG.read_text()))
    provs = doc.get("providers") or doc.get("providerMetas")
    assert provs and "gpu-ai" in provs, "catalog has no gpu-ai provider — reader broken, not a red"
    return provs["gpu-ai"].get("models") or {}


def catalog_trio_table() -> dict[str, dict[str, int]]:
    """modelID -> {row_key: priority} for every live body.priority row (D16:
    the 8 trios stay through the transition; the count itself is a C04
    preservation fact)."""
    trios: dict[str, dict[str, int]] = {}
    for key, row in catalog_gpu_models().items():
        body = row.get("body") or {}
        if isinstance(body, dict) and isinstance(body.get("priority"), int):
            trios.setdefault(str(row["modelID"]), {})[key] = body["priority"]
    return trios


def lane_context_rungs() -> dict[str, int]:
    """engine wire id -> declared limit.context (the rung EXPLORE §4 table
    records and C02's model_info.max_input_tokens must mirror)."""
    out = {}
    for mid, rows in catalog_trio_table().items():
        contexts = {(((catalog_gpu_models().get(k) or {}).get("limit") or {}).get("context"))
                    for k in rows}
        assert len(contexts) == 1 and None not in contexts, f"trio {mid} rows disagree on limit.context"
        out[mid] = int(next(iter(contexts)))
    return out


# [cf-205 C12, dated 2026-12-13, owner rulings D-P39/D-P41 (serve face) + D-P43
# (catalog face): the two reconfigured lanes carry RUNGS the raw catalog trios
# deliberately do NOT mirror. radiance-flash-tp1 ships 524288 via yarn:2 (D-P41,
# the fleet's SECOND rope byte) and radiance-q435-tp2 ships the native 1048576
# (D-P39 "BOTH FACES" — litellm lane row + serving env land atomically), while
# D-P43 rules their raw trios UNMOVED (the client-facing ladder stays the
# declared-era figure; a follow-the-serve move would be its own dated era).
# So the RENDERED lane rows grade against these ruled figures, the catalog
# suites keep grading the catalog as shipped, and the lag is ruled law — never
# drift. When a future era moves the trios, these values equal lane_context_rungs()
# again and this overlay retires.]
LANE_RUNG_RULINGS: dict[str, int] = {
    "qwen3.8-flash-next-tp1": 524288,   # D-P41 yarn:2 524k
    # [AD-437 C07 convergence, dated: the qwen4-35b-radiance-tp2 (D-P39) and
    # nemochonk-nano-radiance-tp2 (AD-401) entries retired with their lanes —
    # neither engine renders any more. The two survivors keep their ruling:
    # flash-tp1's raw trio stays 262144 by D-P43 while the serve face is 524288;
    # swift-flash carries no catalog trio row at all, so the overlay IS its rung
    # source (the AD-401 breakout pattern, C05's 524288 move).]
    "swift-flash-tp2": 524288,
    # ROUND 6 follow-up 2 (dated 2026-12-22): Smart rides the glimmer-q4 lane,
    # which serves 1048576 — the declared rung is real, no catalog trio row
    # exists for the glimmer engines, so the overlay is their rung source.
    "muse-glimmer-30b-i4r": 1048576,
    "muse-glimmer-30b-i8": 1048576,
    # AD-519: the spellbreak lane serves its 1.5-trained 1048576 window; no
    # catalog trio row exists for it, so the overlay is its rung source.
    "muse-glimmer-30b-spellbreak": 1048576,
    # AD-537: the runtime-adapter child serves the base lane's 1048576 window
    # (RESEARCH A3: one resident pod answers base+child); no catalog trio row
    # exists for the colon id (D-P2), so the overlay is its rung source too.
    "swift-qwen4-35b-tp2:spellbreak": 1048576,
}


def lane_row_rungs() -> dict[str, int]:
    """engine -> the rung every row on that engine must render: the live catalog
    trio figure, overlaid by the owner-ruled serve rungs above. From cf-205 C13 the
    overlay is not lane-row-only — D-P42 moves 40 grammar rows onto
    qwen3.8-flash-next-tp1, whose served 524288 is the yarn:2 ruling and
    whose raw trio stays at 262144 by D-P43 — so a route row resolves through the
    overlay too, and the rung it must render is the figure its family held before
    the move."""
    return {**lane_context_rungs(), **LANE_RUNG_RULINGS}


def vision_catalog_ids() -> list[str]:
    return sorted(k for k, v in catalog_gpu_models().items()
                  if re.search(r":(caption|tags)$", str(v.get("modelID", ""))))


def catalog_route_rows() -> dict[str, dict]:
    """key -> row for every `route:*` catalog row (cf-205: the surface the
    parity and variant arms grade; modelID==key is c1's law, not re-checked)."""
    return {k: v for k, v in catalog_gpu_models().items()
            if str(v.get("modelID", "")).startswith("route")}


def lane_top_rungs(cfg: dict) -> dict[str, int]:
    """[AD-437 C07 convergence, dated 2026-12-21 (coord ruling: READ THE RENDER) —
    the C07 catalog prune left the pack priorities nowhere in the catalog (the 4
    surviving trios carry their own base/low/urgent rows only), so the RENDER is
    the sole source: the top rung per pack is the max stamped extra_body.priority
    across the pack's rendered route rows — route_lane_v3 maps suffix -> leg and
    the leg's first column is the pack. Derived from the render, never recalled.]"""
    out: dict[str, int] = {}
    # [AD-437 ROUND-3 C16, dated: the census walks route_alias_entries — the
    # era-robust door (pre-F4 groups, post-F4 alias-resolved impl groups); the
    # raw model_list scan would read zero rows and silently empty the ladder.]
    for suffix, e in route_alias_entries(cfg).items():
        pack = difficulty_pack(suffix)
        pri = ((e.get("litellm_params") or {}).get("extra_body") or {}).get("priority")
        if isinstance(pri, int):
            out[pack] = max(out.get(pack, pri), pri)
    return out

