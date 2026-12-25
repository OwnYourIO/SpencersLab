# Site-facts schema (supporting file, not a skill)

The single schema home for the boards site-facts contract. The parent
`boards` skill states the pointer contract; this file defines the two
schemas it points at. Site facts have exactly one home — the control
card — read live. There is no precedence chain, no cache, and no
duplicated fact store anywhere: `control.yaml` is identifiers only,
the control card is the sole fact store.

## Pointer — shared `/home/coder/control.yaml`

One shared file for every project. It carries identifiers only — no
host, key, roster, list, swimlane, label, field, checklist or other
fact key belongs in it. The owner alone writes this file; an agent
never creates or edits it.

```yaml
controls:
  - project: <repo identity>
    board_id: <board id>
    control_card_id: <control-card id>
  - project: <repo identity>
    board_id: <board id>
    control_card_id: <control-card id>
```

Each `controls` entry has exactly `project`, `board_id` and
`control_card_id` — identifiers only. Selection is by repo identity:
the run selects the entry whose `project` matches the run's repo
identity (the Repo identity law in `boards-lifecycle`). No other
selection key exists: never the board title, never the card title,
never a list or swimlane.

## Control-card `site-facts:` block

The control card lives in Inbox (In Process swimlane, far left). The
facts live in a structured fenced `site-facts:` YAML block in the
control-card description. Prose is never parsed — only this block is
read. The owner alone writes this block; an agent never writes the
control card's description.

```yaml
site-facts:
  board:
    title: <board title>
    key: <board key>
  hosts:
    wekan_api: <bot/API host>
    wekan_human: <human-facing host>
    forge: <forge host>
    inference:
      ai_router: <inference front host>
      llama_swap: <llama-swap host>
  swimlanes:
    - <primary swimlane title>
    - <backlog swimlane title>
  lists:
    - <list title>
  labels:
    - <label name>
  fields:
    - <custom-field name>
  checklists:
    - <checklist name>
  forge:
    owner: <forge owner>
    repo: <forge repo>
```

Field ids are resolved by name from this roster at read time; no
field-id literal is stored in any skill. The roster names here are
the live vocabulary read from the card, not a freeze — the board
structure is human-owned and drifts.

## Read-live law

1. Read `/home/coder/control.yaml` and select the `controls` entry
   by repo identity. Then read the control card live by ID with
   `get_card_details` by id, carrying only that entry's `board_id`
   and `control_card_id`. No list/swimlane id is needed: the
   `get_card_details` response returns `list_id`/`swimlane_id`, so
   no list or swimlane lookup precedes the read. There is no title
   discovery: never a title search, never a list or swimlane scan
   for the control card.
2. Absent file: stop-and-report (FAIL LOUD). Absent entry — no
   matching `controls` entry for the repo identity — stop-and-report
   (FAIL LOUD). Absent ID or an unresolvable ID (the entry's
   `board_id`/`control_card_id` does not resolve) — stop-and-report
   (FAIL LOUD). On any of these, never title-search, never guess a
   host, never fall back to a plugin default for discovery, and
   never write `control.yaml`. Report the missing file, entry or ID
   and stop.
3. Once the card is resolved by ID, parse the `site-facts:` block.
   The live read is the only fact source. A card or block that
   answers but carries no parseable block is reported as such —
   never a hard-coded host, never a cached copy, never a precedence
   chain over the live read.
