#!/usr/bin/env python3
"""provision-board.py — offline board-provisioning engine for the AI-Dev board.

Reads a board snapshot (schema `wekan-board-snapshot/1`: swimlanes, lists,
labels, rules; schema `wekan-board-snapshot/2` additionally carries the
createCard rule's `checklist_extras`; schema `wekan-board-snapshot/3`
additionally carries the captured `custom_fields` roster and is otherwise
schema 2) and prints the ordered, idempotent action list that brings the
board to the built-in spec: the Backlog→Planning list mirror, one
`Pipeline: <list>` label plus a createCard/moveCard rule pair per Planning
list, the Provider: API / Provider: Local and Research: Parallel labels, the
Inbox ensure, the In Process Awaiting Answers + Timeout ensures (O3 =
PROVISION BOTH), the thirteen-dropdown + two-text-field custom-field roster
(AD-377 C02: Model Map, nine per-role Model cells, Interactive, Parallel
Sessions, Coord, PRs, Variant), and — schema 2 and 3 — the createCard checklist spec diff. Printing the plan
IS the dry run (C01 AC5): this engine never applies — no network module, no
credential argument, no environment read (C01 AC4) — because agent sessions
hold no board credentials and every mutation is gated by the
wekan-board-provision skill's human confirmation.

Why one label and two rules per list: WeKan rule actions take a fixed
labelId with no variable substitution, so no generic "Pipeline: {listname}"
rule exists, and a created card fires createCard, not moveCard (RESEARCH
F1). The `swimlaneName: Planning` matcher in every emitted trigger is
load-bearing: identical list titles exist as separate list documents in
Backlog and Farm, and an unscoped rule would cross-fire into them.

Why the checklist diff emits a runbook entry instead of an applicable
action: WeKan rule checklist extras are creatable only through the UI
wizard or Rules → Import JSON — never REST (v12-upgrade research) — so the
cutover's apply leg belongs to a human taking a board backup first, and the
engine's role ends at naming the artifact. Against a schema-1 snapshot the
extras cannot be verified at all: the engine prints an UNVERIFIABLE note on
stderr instead of an action, because a note is not an action — idempotence
of the zero-action re-run must not depend on what a snapshot failed to
capture.

Why a stored option list is REPORTED and never fixed by the engine: the
drift action names the field and both lists so the human (or the apply leg)
sees the exact difference. Since AD-376 the wekan-mcp source carries bounded
field-management verbs, deploy-gated like everything in that chain — the
engine itself stays offline and renders no applicable action for drift. A spec
field captured under another type reads option-less and lands here too:
retyping a human-made field is the owner's move, never the engine's. Against
a schema-1 or schema-2 snapshot the roster was never captured, so the field
spec is UNVERIFIABLE and the engine prints a stderr note instead of actions —
the same posture as the checklist extras, because a note is not an action and
a blind spot must not fabricate a plan.

Everything keys on titles: snapshot ids are realism for the apply step,
which resolves them live. Matching is case-insensitive and the engine only
adds — existing lists, labels, and rules are never renamed, recolored, or
deleted, so the human typo list `Outside Proccess` in Farm and any board
color an owner changed survive untouched. A field name the board carries but
the spec does not list is left alone for the same reason.
"""

import argparse
import json
import sys

SOURCE_SWIMLANE = "Backlog"
TARGET_SWIMLANE = "Planning"
INBOX_LIST = "Inbox"
# The two C09 ensures (O3 = PROVISION BOTH, ruled 2026-11-23): the
# reconciler-owned pause list and the reaper destination, both in the
# In Process swimlane. The INBOX_LIST shape applies to both:
# case-insensitive title match, never-rename, no Pipeline label, no rule
# pair, never mirrored into Planning.
IN_PROCESS_SWIMLANE = "In Process"
AWAITING_ANSWERS_LIST = "Awaiting Answers"
TIMEOUT_LIST = "Timeout"
# Dated retirement (2026-12-17, AD-296 C05, owner Q6): the label family this
# engine ensures was Bucket-prefixed until this ticket moved it into the
# Pipeline: family; nothing reads the old prefix any more, and the live
# board's old labels + rule pairs are an owner-applied migration leg (the
# engine's drift report naming them is the designed truth-teller).
PIPELINE_PREFIX = "Pipeline: "
# The per-list label swatch (card #90 ruling, re-coloured in vocabulary with
# the family rename); presence is judged by name only, so an apply never
# recolors a label an owner changed.
PIPELINE_COLOR = "darkgreen"
# Provider colors are palette defaults, not pinned intent: presence is
# judged by name only, so an apply never recolors a label an owner changed.
PROVIDER_LABELS = (("Provider: API", "purple"), ("Provider: Local", "yellow"))
# Same posture for the parallel-research label the coord loop keyed on (C06's
# per-ask research split); orange is the palette default — the owner may
# recolor, the plan only ensures existence by name. Dated 2026-12-14 (cf-259
# Q17/D24): the sessions-ceiling field subsumed that driver, so no run reads
# the label now; the ensure stands until the owner deletes it in P3.
PARALLEL_LABEL = ("Research: Parallel", "orange")
RULE_ACTIVITIES = ("createCard", "moveCard")
# U+2014 separator: the rule-title convention the board's per-list rules use,
# e.g. "Pipeline: Context — createCard".
RULE_TITLE_SEP = " — "
SNAPSHOT_SCHEMA = "wekan-board-snapshot/1"
SNAPSHOT_SCHEMA_V2 = "wekan-board-snapshot/2"
# Schema 3 is schema 2 plus the captured custom-field roster: a collector that
# can read the fields reads the rule extras too, so `checklist_extras` stays
# required under it and every schema-2 leg keeps running.
SNAPSHOT_SCHEMA_V3 = "wekan-board-snapshot/3"

# The Lifecycle stage names exactly as the boards skill (`.rulesync/skills/
# boards/SKILL.md`) lands them — that text is the authority, copied not
# retyped (the cf96 cutover suite pins the equality and fails loudly on
# drift). Twelve names in card order: the merged `Kickoff (rename + worktree)`
# LEADS (both kickoff legs as one gate — cf-124 D15's genuine-gate law, the
# owner's 2026-11-30 merge), and the owner's 2026-12-06 ruling both reinstated
# `Pre Plan Research`/`Post Plan Research` either side of `Planning` — reversing
# cf-124's retirement, the pair being the explicit-timing alternative to `Agent
# Decides Research` — and dropped `Human in the Loop` plus `Follow-up cards
# created` (the first is the mirror's own name; the second stopped being a
# stage bit: follow-up creation follows the request). The HITL mirror was
# TRIMMED 11→3 on 2026-12-17 (AD-296 C05, owner), then CORRECTED 3→4 on
# 2026-12-18 (AD-309 C02, owner Q1): the human stops are `Research`,
# `Planning`, `Final Review` and `Deployment` — Research is a DIRECTION
# stop (checked only for direction-setting research asks), the trimmed
# names stay legal STAGES and Stage-map rows, and both moves are HITL-only,
# and the two lists differ BY DESIGN and must never be collapsed onto one
# constant. Nothing
# arrives checked (the extras carry no
# `checkItem`), so the blank defaults govern: the nine stage names of the
# blank default (Deployment joins per Q15, superseding D16/OQ3), the
# four-item stop set as the blank HITL default (Research never defaults).
# Services is the SPLIT law (cf-124 D22): the folder half is DERIVED from
# `ls services/` — the surface test regenerates it from the repo, so folder
# drift reddens loudly (D9) — while the six non-folder work targets are
# FIXED text, deliberately not folder-derived. The four worker-repo names
# are real checklist targets, not a typo for a later reader to "fix"; their
# spellings are shared with the boards skill's `Repo:` table, one canonical
# spelling per repo (D22: the exact directory basename). Type carries
# the seven shipped kinds; Model(s) carries the current vocabulary
# generation — cf-106 renamed the dense label only, no model id moved.
LIFECYCLE_ITEMS = [
    "Kickoff (rename + worktree)",
    "Exploration",
    "Agent Decides Research",
    "Pre Plan Research",
    "Planning",
    "Post Plan Research",
    "Initial Deployment",
    "Chunk Development",
    "Chunk Review",
    "Final Review",
    "Deployment",
    "Single Session",
]
# The corrected stop-set roster (AD-309 C02, owner Q1 2026-12-18): the human
# stops are Research, Planning, Final Review and Deployment — Research joins
# the AD-296 C05 three (2026-12-17) as a DIRECTION stop, checked only when
# the human's ask is direction-setting research. NOT derived from
# LIFECYCLE_ITEMS — the old Lifecycle-minus-kickoff mirror is retired with
# the trim, and a future stage addition must not silently re-grow the stop
# list. A LIST literal, not a tuple: the backfill suite's AST reader of
# CHECKLIST_SPEC only resolves list literals into the imported spec.
HITL_ITEMS = ["Research", "Planning", "Final Review", "Deployment"]
CHECKLIST_SPEC = {
    "Services": {
        "items": [
            "backups",
            "dev",
            "gpu",
            "gpu-ai",
            "grow",
            "home",
            "infra",
            "media",
            "monitoring",
            "personal",
            "proxy-backup",
            "proxy-local",
            "proxy-remote",
            "home-assistant",
            "agent context",
            "HomeAssistant",
            "Home-Assistant-Label-based-Features",
            "brother-ptouch-automation",
            "CuratedForest.com",
        ],
        "checked": [],
    },
    "Type": {
        "items": ["feat", "bug", "debug", "dep", "refactor", "chore", "docs"],
        "checked": [],
    },
    # [2026-11-28 cf-160 C05] "Local (gpu-ai)" names the PROVIDER / routing
    # class, not a serving cluster: the move repointed that provider's
    # endpoint to the gpu cluster (radiance fleet relocated, batched Q7)
    # while the provider literal stayed owner-gated (cf-143 D27) — so the
    # label text stands byte-unchanged; renaming it is the owner's call. The
    # Services list above already holds both `gpu` and `gpu-ai`.
    "Model(s)": {
        "items": ["Qwen Large", "Qwen Dense", "Qwen Flash", "Local (gpu-ai)"],
        "checked": [],
    },
    "Lifecycle": {"items": LIFECYCLE_ITEMS, "checked": []},
    "Human in the Loop": {"items": HITL_ITEMS, "checked": []},
}
# The rules-import artifact the drift action points the human at: this
# generation's, re-issued by AD-504 C04 for the Initial Deployment stage
# (named for the deployed v12.99 pin; tracked at the charts home per the
# cf-196 D11/D20 placement ruling — the lineage runs from cf-124's 13-item
# generation through cf-140's kickoff-merge file, AD-178's research-rounds
# file and AD-296's hitl-trim file, which stay beside this one as the
# applied history). Modify-only and never
# applied by an
# agent — the owner imports it after a board backup, and Rules → Import
# JSON appends rather than replaces, so the stale rule's extras are cleared
# first. Every earlier artifact stays as applied history. Rule titles match
# case-insensitively and the import re-titles, so until the owner lands it the
# next dry-run reports drift — the engine telling the truth.
RULES_ARTIFACT = "charts/wekan/rules/board-rules-v13.00-initial-deployment.json"

# The custom-field roster (AD-377 C02 restructure, owner rulings Q2/Q3 of
# 2026-12-19, superseding the AD-296 C04 generation).
# ORDERED, and the order is the apply order: `Model Map` leads because it
# picks the lane, the nine per-role model cells follow in the alias grammar's
# own role order (`coord` first, then the card's eight), then the behaviour
# fields, then the live-born additions. This constant is the roster's only
# home: the provision skill's prose, the boards doctrine and the alias tables
# cite it, and `tests/wekan-board-provision/surface.sh` f8 reddens when prose
# and data diverge.
# Nine model FIELDS and not one, because a WeKan card holds one value per
# field and the card asks for per-role control (DECISIONS D8). `dev` is
# deliberately unaddressable — the implementer's lane is reached through the
# `code` cell (D6). The lane words are DATA here and their resolution law
# lives in `pipeline-models` (the collapse + Fast rows), never in this file.
# `Parallel Sessions` options are the STRINGS the card dictated (Q2): a dropdown
# cannot store an int, so the number is text here and consumers coerce it.
MODEL_ROLES = (
    "coord",
    "explore",
    "research",
    "plan",
    "test",
    "code",
    "review-chunk",
    "review-full",
    "deploy",
)
MODEL_OPTIONS = (
    "Default",
    "Easy",
    "Hard",
    "Low",
    "High",
    "Urgent",
    "Interactive",
    "Skip",
    # APPENDED, never inserted (AD-296 C04): the option-id mint is
    # `cf259<letter><index>` and live cards already store ids, so an insertion
    # would shift every later index and silently invalidate the stored answers.
    "Medium",
    # APPENDED 2026-12-19 (AD-377 C02, owner Q2 — the KEEP-Medium override):
    # `Medium` stays at index 8 and `Fast` joins after it, same append-only
    # id-stability law as Medium's own append (`Fast` mints `cf259b<9>`).
    "Fast",
)
# Dated retirement (2026-12-17, AD-296 C04, owner Q7/Q9): the `Provider`
# dropdown FIELD is deleted from this roster — per-card routing keeps riding
# the `Provider:` LABELS (PROVIDER_LABELS above, untouched); its LIVE removal
# is an owner-applied board leg (the AD-376 delete verb post-deploy, or the
# owner UI) — and the `slug`/`Priority` pair was never here (the engine owns
# neither). Dated restructure (2026-12-19, AD-377 C02, owner Q2/Q3):
# `Difficulty` renames `Model Map` — options Small/Medium/Large retire and
# `Fast` joins — and the nine `Effort:` cells rename `Model:` at the
# ten-option list above; the live-born `Coord` dropdown and `Variant` text
# field join; the live `Parallel sessions` renames to this spec spelling on
# the BOARD side (Q3) — the engine's case-insensitive presence match absorbs
# the case drift meanwhile. Letter stability: the mint letter is the field's
# POSITION, and every minting dropdown keeps its letter (`Model Map` a, the
# nine `Model:` cells b–j, `Interactive` k, `Parallel Sessions` l). `Coord`
# sits at position 12 but carries its LIVE option ids verbatim — it was
# created board-side outside this engine's mint grammar, so the
# `cf259<letter><index>` derivation never runs for it — and `PRs` (13) and
# `Variant` (14) are text and mint nothing, so no stored option id moves
# anywhere in this restructure.
CUSTOM_FIELD_SPEC = [
    {
        "name": "Model Map",
        "type": "dropdown",
        "options": ["Default", "Easy", "Hard", "Fast"],
    },
    *(
        {"name": f"Model: {role}", "type": "dropdown", "options": list(MODEL_OPTIONS)}
        for role in MODEL_ROLES
    ),
    {
        "name": "Interactive",
        "type": "dropdown",
        "options": ["Real Time", "Async", "None"],
    },
    {"name": "Parallel Sessions", "type": "dropdown", "options": ["1", "2", "4", "6", "8"]},
    # Coord was created board-side 2026-12-19 OUTSIDE this engine (live field
    # TJqSSy8QyNxbB4k5Q), so its stored option ids are not cf259 mints — the
    # entry carries them verbatim and the create path below rides them instead
    # of minting (AD-377 C02 task 3). AD-504 C05 (D16) re-mints the options
    # to PR / Commit-only / Dependency with NEW ids coord-pr /
    # coord-commit-only / coord-dependency; cards still storing the old ids
    # or labels are consumed through the boards-kickoff transition read
    # until the owner read-backs the live cutover, and the live rename is
    # an owner apply leg (POST-BACKUP), never an agent edit.
    {
        "name": "Coord",
        "type": "dropdown",
        "options": ["PR", "Commit-only", "Dependency"],
        "option_ids": ["coord-pr", "coord-commit-only", "coord-dependency"],
    },
    # The engine's text fields: no options, so no dropdownItems and no minted
    # ids — `create_custom_field` takes `settings` as optional ({} for
    # non-dropdowns, the wekan-mcp tool signature), and the create action
    # below carries no settings payload for them. `Variant` mirrors `Sessions`
    # (board-side text field; the engine ensures presence and never writes a
    # value into either text field).
    {"name": "PRs", "type": "text", "options": []},
    {"name": "Variant", "type": "text", "options": []},
]

# Why the engine mints option ids at all: the pinned v12.99 REST create stores
# the caller's `settings.dropdownItems` verbatim — it never runs the server's
# own `Random.id` mint — and it rejects a bare option string outright
# (`ValidationError: Dropdown items must be of type Object`, cf-259 C02's live
# apply). A plan whose apply is meant to land, and to land the same thing
# twice, therefore has to carry ids.
# The grammar is the one that apply used (prefix + field letter + option
# index, `cf259a0`…`cf259l9` under the AD-377 C02 roster) rather than a label
# hash, so re-provisioning the ruled roster names the options the live board
# already carries. Minting from the spec keeps that reproducible; no consumer
# hardcodes an id, because the create path being caller-supplied means only a
# `get_custom_field` read names the truth (F3). The one entry that does NOT
# mint is `Coord` — its live ids ride the spec's `option_ids` verbatim (the
# comment above the entry records why).
OPTION_ID_PREFIX = "cf259"


def fail(message):
    print(f"provision-board: {message}", file=sys.stderr)
    raise SystemExit(2)


def load_snapshot(path):
    try:
        with open(path, encoding="utf-8") as fh:
            snapshot = json.load(fh)
    except OSError as exc:
        fail(f"cannot read fixture {path}: {exc.strerror or exc}")
    except json.JSONDecodeError as exc:
        fail(f"fixture {path} is not valid JSON: {exc}")
    if not isinstance(snapshot, dict):
        fail("fixture must be a wekan-board-snapshot object")
    schema = snapshot.get("schema")
    if schema not in (SNAPSHOT_SCHEMA, SNAPSHOT_SCHEMA_V2, SNAPSHOT_SCHEMA_V3):
        fail(
            f"fixture {path} has schema {schema!r}, "
            f"want {SNAPSHOT_SCHEMA!r}, {SNAPSHOT_SCHEMA_V2!r} or "
            f"{SNAPSHOT_SCHEMA_V3!r} — the engine reads pinned "
            "snapshot shapes; a schema change needs deliberate support here, not a "
            "silently misread diff"
        )
    if schema in (SNAPSHOT_SCHEMA_V2, SNAPSHOT_SCHEMA_V3) and not isinstance(
        snapshot.get("checklist_extras"), dict
    ):
        # A schema-2/3 snapshot without the map is a collector bug: guessing "no
        # extras" would emit a full drift plan from a snapshot that merely
        # failed to look.
        fail(
            f"fixture {path} declares {schema} but has no "
            "`checklist_extras` object — collect the createCard rule's extras "
            "or capture a schema-1 snapshot"
        )
    if schema == SNAPSHOT_SCHEMA_V3 and not isinstance(
        snapshot.get("custom_fields"), dict
    ):
        # Same law for the roster: an absent map means the collector never read
        # the fields, and guessing "no fields" would print the whole spec as
        # creates against a board that may already carry them.
        fail(
            f"fixture {path} declares {SNAPSHOT_SCHEMA_V3} but has no "
            "`custom_fields` object — collect the roster with list_custom_fields "
            "and each field's settings with get_custom_field, or capture a "
            "schema-2 snapshot"
        )
    return snapshot


def swimlane_titles(snapshot, swimlane_name):
    """List titles of one swimlane, snapshot order.

    `swimlanes` maps name→id and `lists` maps id→titles; the pair is the
    only route from a swimlane name to its lists.
    """
    swimlanes = snapshot.get("swimlanes")
    lists = snapshot.get("lists")
    if not isinstance(swimlanes, dict) or not isinstance(lists, dict):
        fail("snapshot needs `swimlanes` (name→id) and `lists` (id→titles) maps")
    if swimlane_name not in swimlanes:
        fail(f"snapshot has no {swimlane_name!r} swimlane")
    return [str(title) for title in lists.get(swimlanes[swimlane_name]) or []]


def mirror_titles(backlog_titles):
    """Backlog titles minus the three never-mirrored lists, deduplicated case-insensitively.

    Inbox is a parking list, never a bucket: the first ruling excludes it
    from the Planning mirror (C01 AC3). Awaiting Answers and Timeout are
    In Process outcome lists — never Planning-vocabulary lists — so a
    human-placed Backlog homonym of either is excluded the same way:
    the exclusion is by title (case-insensitive), and a homonym in
    Backlog must not earn a Planning mirror, a Pipeline label, or a rule
    pair.
    """
    never_mirror = {
        INBOX_LIST.lower(),
        AWAITING_ANSWERS_LIST.lower(),
        TIMEOUT_LIST.lower(),
    }
    mirror, seen = [], set()
    for title in backlog_titles:
        key = title.lower()
        if key in never_mirror or key in seen:
            continue
        seen.add(key)
        mirror.append(title)
    return mirror


def existing_rule_keys(rules):
    """Case-folded identity of every rule already on the board.

    A rule counts under its own title and, when trigger AND action
    together pin this spec's per-list rule (a Planning-scoped
    createCard/moveCard adding that list's own Pipeline label), under the
    canonical per-list title — so an applied rule still matches even if its
    stored title drifted. A Planning-scoped activity alone is not
    a per-list rule: a human checklist or notification rule on a mirrored
    list must not cancel the pair the spec wants to add. WeKan's "*"
    means "any", not "planning" or a list name, so wildcard triggers
    contribute no canonical key.
    """
    keys = set()
    for rule in rules or []:
        if not isinstance(rule, dict):
            continue
        keys.add(str(rule.get("title") or "").strip().lower())
        trigger = rule.get("trigger") or {}
        if (
            str(trigger.get("swimlaneName") or "").strip().lower()
            != TARGET_SWIMLANE.lower()
        ):
            continue
        activity = str(trigger.get("activityType") or "").strip()
        list_name = str(trigger.get("listName") or "").strip()
        pipeline_label = f"{PIPELINE_PREFIX}{list_name}"
        adds_label = str((rule.get("action") or {}).get("addLabel") or "")
        if (
            list_name
            and adds_label.strip().lower() == pipeline_label.lower()
            and activity.lower() in (a.lower() for a in RULE_ACTIVITIES)
        ):
            keys.add(f"{pipeline_label}{RULE_TITLE_SEP}{activity}".lower())
    return keys


def checklist_extras_drift(extras):
    """Every createCard-extras difference between the snapshot and the spec.

    Item ORDER is part of the spec (the Lifecycle names are "in card
    order"), so items compare as lists; checked-state is a bag, so those
    compare sorted. One entry per drifted checklist, deterministic order.
    """
    drift = []
    for name in sorted(CHECKLIST_SPEC):
        want = CHECKLIST_SPEC[name]
        got = extras.get(name)
        if not isinstance(got, dict):
            drift.append(f"{name}: absent from the rule")
            continue
        got_items = [str(item) for item in (got.get("items") or [])]
        got_checked = [str(item) for item in (got.get("checked") or [])]
        if got_items != want["items"]:
            drift.append(f"{name}: items {got_items} want {want['items']}")
        if sorted(got_checked) != sorted(want["checked"]):
            drift.append(f"{name}: checked {got_checked} want {want['checked']}")
    for name in sorted(set(extras) - set(CHECKLIST_SPEC)):
        drift.append(f"{name}: on the rule but outside the spec (v2 dropped it)")
    return drift


def option_texts(items):
    """Option TEXTS in stored order, from either shape a capture can hold.

    The option diff compares texts and the snapshot contract renders its
    capture that way, but the shape the server stores — what `get_custom_field`
    answers, and what an apply of this engine's own plan writes — is the
    `{_id, name}` object. Reading only bare strings would turn a verify run
    against a fresh capture of an applied board into one phantom
    `custom_field_options_drift` per field.
    """
    texts = []
    for option in items or []:
        if isinstance(option, dict):
            texts.append(str(option.get("name") or option.get("text") or option))
        else:
            texts.append(str(option))
    return texts


def dropdown_items(field_index, labels, option_ids=None):
    """The `{_id, name}` pairs one `create_custom_field` action carries.

    A spec entry may carry `option_ids` — the field's LIVE option ids, for a
    field created outside this engine's mint grammar (Coord, AD-377 C02):
    they ride verbatim and no letter is derived. Otherwise the mint is the
    `cf259<letter><index>` grammar, letter = the field's spec position.
    """
    if field_index >= 26:
        # Past 'z' the letter grammar would silently mint brace-prefixed ids.
        fail(
            f"custom-field roster exceeds the {OPTION_ID_PREFIX}<letter><index> "
            f"option-id grammar at field #{field_index} — the mint needs a new grammar"
        )
    if option_ids is not None:
        if len(option_ids) != len(labels):
            fail(
                f"custom-field entry carries {len(option_ids)} option_ids for "
                f"{len(labels)} options — the ids must line up 1:1"
            )
        return [
            {"_id": str(option_id), "name": label}
            for option_id, label in zip(option_ids, labels)
        ]
    letter = chr(ord("a") + field_index)
    return [
        {"_id": f"{OPTION_ID_PREFIX}{letter}{index}", "name": label}
        for index, label in enumerate(labels)
    ]


def custom_field_drift(snapshot):
    """One action per CUSTOM_FIELD_SPEC entry the captured roster does not satisfy.

    Absent field → a create; present dropdown whose stored `dropdownItems`
    differ → an option-drift report. A text field grades PRESENCE only — it
    carries no options to drift, so its create action carries no settings
    payload (the `create_custom_field` tool takes settings as optional and
    defaults it to {}). Option lists were final at creation through the
    older sanctioned surface; since AD-376 the wekan-mcp server source
    carries the bounded `rename_custom_field` / `replace_dropdown_options`
    / `delete_custom_field` verbs (deploy-gated — the fleet runs the pinned
    image, so probe `tools/list` before trusting them), and the second
    shape is applied by whichever leg the deploy state allows: those verbs
    once the chain lands, the owner UI as the interim fallback. The engine
    itself renders no action for it — naming both lists is the whole
    service it can render. Presence is judged by NAME, case-insensitively, like every other
    engine match: a human-spelled near-miss keeps its spelling and earns no
    create.
    """
    captured = snapshot["custom_fields"]
    by_name = {str(name).strip().lower(): value for name, value in captured.items()}
    actions = []
    for index, field in enumerate(CUSTOM_FIELD_SPEC):
        is_dropdown = field["type"] == "dropdown"
        want = option_texts(field.get("options")) if is_dropdown else []
        key = field["name"].lower()
        if key not in by_name:
            action = {
                "action": "create_custom_field",
                "name": field["name"],
                "type": field["type"],
            }
            if is_dropdown:
                action["settings"] = {
                    "dropdownItems": dropdown_items(index, want, field.get("option_ids")),
                }
            actions.append(
                {
                    **action,
                    # Intent, not effect: the deployed create ignores the
                    # always-on flag and backfills nothing, so the flag states
                    # what future cards get and existing cards are attached by
                    # set_card_custom_field (cf-259 C02's read-back leg).
                    "automatically_on_card": True,
                }
            )
            continue
        if not is_dropdown:
            continue
        entry = by_name[key]
        settings = entry.get("settings") if isinstance(entry, dict) else None
        items = settings.get("dropdownItems") if isinstance(settings, dict) else None
        got = option_texts(items)
        if got != want:
            actions.append(
                {
                    "action": "custom_field_options_drift",
                    "name": field["name"],
                    "got": got,
                    "want": want,
                }
            )
    return actions


def print_checklist_note(snapshot):
    """Schema-1 snapshots cannot verify the checklist spec — say so on stderr.

    The note never rides the action list: an unread property must not make
    every fresh schema-1 plan non-empty and break the zero-action verify.
    """
    if snapshot.get("schema") == SNAPSHOT_SCHEMA:
        print(
            "provision-board: schema-1 snapshot captures no checklist_extras, so the "
            f"createCard checklist spec is UNVERIFIABLE from it — the runbook stays the "
            f"human-executed WeKan UI → Rules → Import JSON of {RULES_ARTIFACT} "
            "(board backup first; the engine never applies)",
            file=sys.stderr,
        )


def print_custom_field_note(snapshot):
    """Schema-1/2 snapshots cannot verify the field roster — same note posture.

    The roster leg of the spec is unreadable below schema 3, and emitting the
    full create plan anyway would turn "the collector did not look" into a plan
    that looks like a bare board. A note keeps the zero-action verify
    deterministic for every snapshot generation.
    """
    if snapshot.get("schema") in (SNAPSHOT_SCHEMA, SNAPSHOT_SCHEMA_V2):
        print(
            "provision-board: this snapshot captures no custom_fields, so the "
            "custom-field roster spec is UNVERIFIABLE from it — re-collect as "
            f"{SNAPSHOT_SCHEMA_V3} (the field roster plus each field's "
            "settings.dropdownItems) before planning a field apply",
            file=sys.stderr,
        )


def plan_actions(snapshot):
    backlog_titles = swimlane_titles(snapshot, SOURCE_SWIMLANE)
    planning_titles = swimlane_titles(snapshot, TARGET_SWIMLANE)
    planning_seen = {title.lower() for title in planning_titles}
    mirror = mirror_titles(backlog_titles)

    actions = []
    if INBOX_LIST.lower() not in {title.lower() for title in backlog_titles}:
        actions.append(
            {"action": "create_list", "title": INBOX_LIST, "swimlane": SOURCE_SWIMLANE}
        )
    for title in mirror:
        if title.lower() not in planning_seen:
            actions.append(
                {"action": "create_list", "title": title, "swimlane": TARGET_SWIMLANE}
            )
    in_process_titles = swimlane_titles(snapshot, IN_PROCESS_SWIMLANE)
    in_process_seen = {title.lower() for title in in_process_titles}
    for title in (AWAITING_ANSWERS_LIST, TIMEOUT_LIST):
        if title.lower() not in in_process_seen:
            actions.append(
                {
                    "action": "create_list",
                    "title": title,
                    "swimlane": IN_PROCESS_SWIMLANE,
                }
            )

    label_seen = {name.lower() for name in (snapshot.get("labels") or {})}
    rule_seen = existing_rule_keys(snapshot.get("rules"))
    for title in mirror:
        pipeline_label = f"{PIPELINE_PREFIX}{title}"
        if pipeline_label.lower() not in label_seen:
            actions.append(
                {"action": "create_label", "name": pipeline_label, "color": PIPELINE_COLOR}
            )
        for activity in RULE_ACTIVITIES:
            rule_title = f"{pipeline_label}{RULE_TITLE_SEP}{activity}"
            if rule_title.lower() in rule_seen:
                continue
            actions.append(
                {
                    "action": "create_rule",
                    "title": rule_title,
                    "trigger": {
                        "activityType": activity,
                        "listName": title,
                        "swimlaneName": TARGET_SWIMLANE,
                    },
                    "label": pipeline_label,
                }
            )
    for name, color in (*PROVIDER_LABELS, PARALLEL_LABEL):
        if name.lower() not in label_seen:
            actions.append({"action": "create_label", "name": name, "color": color})

    # Field actions sit after the label ensures and before the checklist drift:
    # the apply order is lists → labels → rules → fields → the human import leg,
    # and a fixed position keeps two runs on one snapshot byte-identical.
    if snapshot.get("schema") == SNAPSHOT_SCHEMA_V3:
        actions.extend(custom_field_drift(snapshot))

    if snapshot.get("schema") in (SNAPSHOT_SCHEMA_V2, SNAPSHOT_SCHEMA_V3):
        drift = checklist_extras_drift(snapshot["checklist_extras"])
        if drift:
            actions.append(
                {
                    "action": "update_createcard_checklists",
                    "artifact": RULES_ARTIFACT,
                    "drift": drift,
                }
            )
    return actions


def render_create_list(action):
    return f'create_list "{action["title"]}" into {action["swimlane"]}'


def render_create_label(action):
    return f'create_label "{action["name"]}" ({action["color"]})'


def render_create_rule(action):
    trigger = action["trigger"]
    return (
        f'create_rule "{action["title"]}": on {trigger["activityType"]} in list '
        f'"{trigger["listName"]}" ({trigger["swimlaneName"]} swimlane) add label "{action["label"]}"'
    )


def render_create_custom_field(action):
    settings = action.get("settings")
    if not settings:
        # A text field carries no dropdownItems (AD-296 C04's PRs): the
        # create call's settings default to {} server-side.
        return f'create_custom_field "{action["name"]}" ({action["type"]}: no options)'
    return (
        f'create_custom_field "{action["name"]}" ({action["type"]}: '
        f"{', '.join(item['name'] for item in settings['dropdownItems'])})"
    )


def render_field_options_drift(action):
    return (
        f"HUMAN-EXECUTED: raw REST / owner — the sanctioned surface registers no "
        f'field-update verb, so "{action["name"]}"\'s option list is reported, never '
        f"applied: board stores {action['got']}, spec wants {action['want']}"
    )


def render_checklist_drift(action):
    return (
        f"HUMAN-EXECUTED: WeKan UI → Rules → Import JSON {action['artifact']} "
        f"(backup first) — createCard checklist extras drift: "
        f"{'; '.join(action['drift'])}"
    )


# One renderer per action shape, keyed by the name the JSON plan carries, so a
# new action adds a plan leg and a line here rather than another branch in a
# growing selector. The JSON plan is the machine contract; this map is only the
# human reading of it.
TEXT_RENDERERS = {
    "create_list": render_create_list,
    "create_label": render_create_label,
    "create_rule": render_create_rule,
    "create_custom_field": render_create_custom_field,
    "custom_field_options_drift": render_field_options_drift,
    "update_createcard_checklists": render_checklist_drift,
}


def render_text(action):
    return TEXT_RENDERERS[action["action"]](action)


def parse_args():
    parser = argparse.ArgumentParser(
        description="Diff a WeKan board snapshot against the built-in provisioning spec and print "
        "the idempotent action plan. Printing the plan IS the dry run; applying belongs to the "
        "wekan-board-provision skill.",
    )
    parser.add_argument(
        "--fixture",
        help=f"Path to a {SNAPSHOT_SCHEMA}, {SNAPSHOT_SCHEMA_V2} or {SNAPSHOT_SCHEMA_V3} JSON file",
    )
    parser.add_argument(
        "--format", choices=("json", "text"), default="json", help="Plan output shape"
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Accepted no-op: the engine never applies, so every run is the dry run.",
    )
    parser.add_argument(
        "--emit-create-defaults-env",
        metavar="BOARD_ID",
        help="Print the WEKAN_CREATE_DEFAULTS_JSON value for BOARD_ID, derived from "
        "CHECKLIST_SPEC's checked bags, then exit. Print-only and offline: it is the "
        "deployment value's single home, so no second defaults artifact can grow "
        "beside the spec (cf-194 C08).",
    )
    return parser.parse_args()


def emit_create_defaults_env(board_id: str) -> None:
    """Print the create-defaults map for one board id, derived — never copied —
    from CHECKLIST_SPEC's `checked` bags.

    Only the kickoff-answer checklists (those with a non-empty `checked` list)
    appear, matching what a deployment must carry; an empty bag would emit a
    defaults entry that ticks nothing. The value is a one-entry map so the
    server's per-board lookup reads it directly. The board id is required and
    never invented: a fabricated id would ship a map no board resolves, exactly
    the second-artifact hazard this mode exists to close."""
    if not board_id:
        raise SystemExit("provision-board: --emit-create-defaults-env needs a board id")
    checked = {name: spec["checked"] for name, spec in CHECKLIST_SPEC.items() if spec["checked"]}
    print(json.dumps({board_id: checked}))


def main():
    args = parse_args()
    if args.emit_create_defaults_env is not None:
        emit_create_defaults_env(args.emit_create_defaults_env)
        return
    if not args.fixture:
        raise SystemExit("provision-board: --fixture is required unless --emit-create-defaults-env is given")
    snapshot = load_snapshot(args.fixture)
    print_checklist_note(snapshot)
    print_custom_field_note(snapshot)
    actions = plan_actions(snapshot)
    if args.format == "json":
        print(json.dumps(actions, indent=2, ensure_ascii=False))
    elif actions:
        print("\n".join(render_text(action) for action in actions))
    else:
        print("no actions — snapshot already satisfies the spec")


if __name__ == "__main__":
    main()
