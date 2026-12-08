# AD-178 · Control card — `Pipeline Control` (the cap + `Pipelines` filter the reconciler reads)

Payload for the **control card** C06's cap machinery reads. Nothing here has been written
to the board; creation is the coordinator's post-approval act.

## Card fields

| field | value |
|---|---|
| **Title** | `Pipeline Control` — **exactly** this string; the reconciler's read chain looks the card up by title |
| **Destination** | **Inbox (Backlog swimlane — re-resolve the id via `list_lists` at use time)**. Inbox is deliberate: it is a list the walk never visits, so it is a safe home for a switch the walk reads. |
| **Labels** | `Pipeline: Context`, `Provider: Local`, `Bucket: Context` — the parent's labels **minus `Research`** |
| **`parent_id`** | `b6cg9XYGMe8MqLWF8` (AD-178) |
| **`fixes` edge** | drawn **on the child**, child → AD-178 |
| **`Priority`** | **left unset** |
| **Checklists** | **THE ONE SANCTIONED EXCEPTION — read the section below before acting.** This is the only card of the five that gets a hand-created checklist, and the only one whose items are created checked. |
| **Description** | below, ready to paste |

## The checklist exception, named so C01 and C08 cannot drift into contradiction

C01's law says an agent **never hand-creates a card checklist** and **never ticks a
checklist item** the human did not ask for, because the board's `createCard` rule
provisions all five standard sets and a blank standard checklist **is** an answer. That
law is not being bent here; this card is the case C01's own wording carves out — **a
non-standard checklist the owner explicitly requested**.

Concretely, and this is the whole of it:

- `add_checklist(title="Pipelines", items=[…])` — **for `Pipelines` and nothing else**;
- then `toggle_checklist_item(…, done=true)` on **every** item — the owner asked for the
  active state, so this is not an un-requested tick;
- **never** hand-add any of the five standard sets
  (`Services`, `Type`, `Model(s)`, `Lifecycle`, `Human in the Loop`) — the `createCard`
  rule provisions those on its own, on this card too;
- **never pass `default_checked`** — that argument is not to be used anywhere on this
  card, or on any card: C01 removed it from the kickoff path precisely because a
  convenience default is an answer the human did not give.

`Pipelines` is not one of the five standard answer sets, so C01's never-tick law governs
the *answer* semantics of a card's standard checklists and does not forbid the owner-
requested state of this control card's non-standard one. The `boards` text says the same
thing from the other direction: *"An agent moves a box on this checklist only on the
owner's explicit direction: C01's never-tick law governs a card's five standard ANSWER
sets (Board facts) and this card is not one of them."*

## The `Pipelines` items: resolve them LIVE, do not copy a list

Items are **the board's `Pipeline:` labels, read live at authoring time**: `get_board`'s
label list, filtered to the `Pipeline:` prefix. **Take the live set** — whatever it
returns that minute, in that board's spelling and casing. It is not copied from this file,
from a skill, or from a previous run's log.

For orientation only (this is **not** the list to use): at authoring time of this payload
the board was seen carrying `Pipeline: Context`, `Pipeline: CICD`, `Pipeline: Local`,
`Pipeline: AI` and `Pipeline: Home Assistant`. Those five are an example of the *shape*,
and hardcoding them is the failure mode: a label added to the board later would be
invisible to a hardcoded list, and a renamed one would leave a dead item. The live read is
the deliverable; the number of items is whatever the read returns.

Every item created **checked = ACTIVE**. An unchecked item means *not pickable*, so a
freshly created control card with unchecked boxes would silently freeze intake on the very
hour it goes live.

## Description (ready to paste)

```
pipeline_cap: 1

The scheduled reconciler walk reads this card on a spawn decision (never on an empty
tick): it takes the cap from the line above and the active-pipeline set from this card's
Pipelines checklist, clamps the number to 1–10, and falls back to 1 when this card, the
line, or its value cannot be read; if the Pipelines checklist itself cannot be read the
filter fails OPEN and every pipeline is ACTIVE, and the tick report says so
(cap_source=default pipeline_filter=all-active).

Owner-editable from any browser: change the number, check or uncheck a pipeline. No
deploy, no fingerprint, no release. A checked item is ACTIVE; unchecked is not pickable.
```

Two parts, and both are load-bearing:

- **the machine line, exactly `pipeline_cap: 1`** — one integer, `key: value`, on its own
  line, first in the description. `1` is the owner's chosen default from ruling round 2:
  one pipeline at a time until slots are opened on purpose.
- **the prose line(s)** — what reads it, when, the `1–10` clamp, the fallback to `1` when
  unreadable, and the **fail-open** rule that an unreadable `Pipelines` checklist means
  **all pipelines active**. The clamp and the fallback live in the `boards` law; this card
  restates them so a human editing the number in a browser knows what the walk will do
  with what they typed.

## How to build it (the exact leg order)

Card creation is `dev-boards` work under the `boards` protocol, and this card adds exactly
one extra leg to the standard sequence — the sanctioned one above.

1. `list_lists` → resolve the **Inbox** list id (never a stored id).
2. `create_card` in Inbox, with the title and the description above, and `parent_id`
   `b6cg9XYGMe8MqLWF8`.
3. `set_card_labels` — the parent's labels minus `Research` (probe `tools/list`; if the
   verb is absent, print the label list as a "labels to apply" line for the owner).
4. `add_card_dependency` **on the child**, type `fixes` → AD-178.
5. `get_board` → read the live `Pipeline:` labels. **This is the item list.**
6. `add_checklist(board_id, card_id, title="Pipelines", items=[…live labels…])` — the
   ticket's one sanctioned checklist creation; **no** `default_checked` argument.
7. `toggle_checklist_item(…, done=true)` for each item, so all are ACTIVE.
8. Re-read with `get_card_details` and report: the machine line, the item count **as
   returned by the live read**, and every item's `finished` state.

## Ordering matters

Create this card **before the next scheduled tick** if the owner wants the cap honoured
immediately rather than defaulted. Until the card exists, C06's fallbacks govern — cap
`1`, every pipeline active — and the tick reports `cap_source=default
pipeline_filter=all-active`, which is a correct reading of the world, not an error. The
default and the card agree on the number anyway (`1`), so nothing breaks in the gap; what
the card adds is the owner's ability to open slots without a deploy.

## Why a board card and not a file (kept so the ruling is not re-litigated)

Ruling 14 rejected a cap constant in the agent's own context outright. A repo file would
need a `main` merge plus a pull into the runner's checkout; `.pipeline/**` is plugin-owned
and never read by an agent; a new board custom field would mutate the human-owned
two-field roster; a dedicated Control list would need an engine ensure, an owner apply and
pin churn for two values; session `metadata` is not owner-editable and rots; and a board
label carries neither a number nor a per-item switch. WeKan needs no deploy, no fingerprint
rotation and no release, and its entire cost is one card read on a tick that could spawn.

## Provenance for the description

- `DECISIONS.md` **round-1 rulings table, row 14 (L60)** — the cap must be **dynamic, not
  in context**; the reconciler reads it at tick time. (The card itself, its `pipeline_cap`
  line and its `Pipelines` checklist come from **D13 OQ-20 (L34)**, the round-2 answer.)
- `DECISIONS.md` **P19 (in the `## Rework after ruling round 1` section)** — the
  chosen shape: a human-owned `Pipeline Control` card in **Inbox**, and context keeps only
  the fallback.
- `DECISIONS.md` **P21 (L500, same section)** — the five-payload list; this is the control
  card in it.
- `.rulesync/skills/boards/SKILL.md` L196-202 (shipped by C06) — the authority this card
  must match: title exactly `Pipeline Control`, Inbox, the machine line
  `pipeline_cap: <int>`, live enumeration from `get_board`, one `get_card_details` read
  chain answering **both** cap and checklist, `PIPELINE_CAP_DEFAULT = 1`, clamp `1–10`,
  never a silent `0`, and the fail-open **all-active** filter posture with
  `cap_source`/`pipeline_filter` named in the tick report.
- `STATE.json` → `planning.notes` (round-2 deltas) — default `PIPELINE_CAP_DEFAULT=1`,
  clamp 1–10, **never 0**, one `get_card_details` read for cap **and** checklist, items
  enumerated from live `Pipeline:` labels, fail-open to all-active.
- `CARD.yaml` — the ask this answers: *"I may have 5 pipelines, but only 3 can run at a
  time"*, plus ruling round 2's owner choice to start at **1**.

## Validation after creation

```bash
# Save the reconciler's read chain output first:
#   list_lists -> Inbox id -> list_cards_in_list -> find title "Pipeline Control"
#   -> get_card_details (ONE read) -> write that JSON to a file, then check it:
python3 - /tmp/opencode/control-card.json <<'PY'
import json, re, sys
card = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else {}
desc = card.get("description", "")
m = re.search(r"^pipeline_cap:\s*(\d+)\s*$", desc, re.M)
print("machine line:", m.group(1) if m else "ABSENT — the walk will use the default")
pl = [c for c in card.get("checklists", []) if c.get("title") == "Pipelines"]
items = pl[0]["items"] if pl else []
print("Pipelines items:", len(items), "active:", sum(1 for i in items if i.get("isFinished") or i.get("finished")))
titles = sorted(c.get("title") for c in card.get("checklists", []))
std = {"Services", "Type", "Model(s)", "Lifecycle", "Human in the Loop"}
print("standard sets present (the createCard rule provisions them):", sorted(std & set(titles)))
PY
```

Three things must come back true: the machine line parses to `1`; **every** `Pipelines`
item reads active; and the item count equals the number of `Pipeline:` labels the same
session read from `get_board` — not five, unless the board truly has five.
