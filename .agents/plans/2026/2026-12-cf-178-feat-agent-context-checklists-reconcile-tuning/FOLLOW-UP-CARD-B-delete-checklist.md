# AD-178 · Follow-up card B — `delete_checklist` verb in `wekan-mcp`

Payload for a follow-up card. Nothing here has been written to the board.

**Load-bearing by ruling 19, not nice-to-have.** The owner ruled (round 1, row 19) that
they **will not hand-run raw REST** to clear board state an agent created. AD-177's four
ghost checklists therefore persist **until this verb ships** — they are not waiting on an
owner keystroke, they are waiting on code. A workflow that needs a human to paste `curl`
to undo an agent's mistake is a missing verb, and this card is that verb.

## Card fields

| field | value |
|---|---|
| **Title** | `wekan-mcp: delete_checklist verb (fourth bounded destructive op) — clears AD-177's ghost checklists` |
| **Destination** | **Inbox (Backlog swimlane — re-resolve the id via `list_lists` at use time)** |
| **Labels** | `Pipeline: Context`, `Provider: Local`, `Bucket: Context` — the parent's labels **minus `Research`** (copy the parent's set, drop any research label; this parent carries none today) |
| **`parent_id`** | `b6cg9XYGMe8MqLWF8` (AD-178) |
| **`fixes` edge** | drawn **on the child**, child → AD-178 (`add_card_dependency` on the child, type `fixes`) |
| **`Priority`** | **left unset** (unset is the default class) |
| **Checklists** | **none added, nothing ticked.** C01's law: an agent never hand-creates a card checklist and never ticks one; a blank standard checklist **is** an answer. |
| **Description** | below, ready to paste |

## Description (ready to paste)

### The situation

AD-177 was created by a session that hand-added the five standard checklists not knowing
the board's `createCard` rule already provisions them. The duplicates could not be
removed: the `dev-boards` MCP surface exposes the checklist/item **creation** verbs plus
`toggle_checklist_item` and `delete_checklist_item` — **no checklist delete** — so the
cleanup emptied the duplicates item by item and left **four ghost checklists**,
`Lifecycle`, `Type`, `Services` and `Human in the Loop`, each with **0 items**, on card
`f2zQ9NF74AB6Akc5N`. The board is shared ground truth for every pipeline run, and it now
carries four empty checklists that no agent may remove.

Ruling 19 closed the alternative: the owner will not hand-run raw REST. Ship the verb.

### The change

One new `@_write_tool` in `containers/wekan-mcp/wekan_mcp/server.py`, **`delete_checklist`**,
over the endpoint R1 Q3 verified in the fork's own route table:

```
DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId
```

That endpoint is what the UI's own "Delete checklist" control calls, and it **cascades**:

- the checklist's **items go with it** — no orphaned checklist-item documents;
- the **ticks die with it** — the card's checked-item set is cleaned of the deleted
  checklist's items, so deletion cannot leave a phantom tick behind.

Both properties must be **re-verified on a scratch checklist before the verb is trusted**
(commands below), and the card's RESULT must name the WeKan revision it verified against:
the cascade is a property of the server, not of this client, and this repo pins the
server.

### Fourth bounded destructive operation

`delete_checklist` joins the existing destructive verbs — `remove_rule` and
`delete_checklist_item` — and inherits their discipline unchanged:

- the **fourth bounded destructive op**: it deletes one named checklist on one named card
  of one board. No globs, no title matching, no "delete everything called `Services`",
  no bulk form. If a caller needs four deletions it makes four calls, and each one is
  separately visible in the log;
- **docstring-marked like `remove_rule` / `delete_checklist_item`** — the same
  explicit "destructive, irreversible, name the id" wording those two carry, so a reader
  and any policy that keys on that marking see the blast radius from the signature;
- the write tier is where it lives: `WEKAN_MCP_READ_ONLY=true` hides every write tool
  from the catalog (the shipped mechanism at `server.py` L21/L51-54), so the verb is
  unreachable on the readonly tier by construction, exactly as the other three;
- **no relaxation of the prevention law.** The existence of a delete verb does not make
  a mid-run duplicate cheap: recreating a standard checklist to "fix its name" produces
  the same ghost this card exists to clean up. Prevention at creation stays the rule;
  this verb is a janitor's bucket, not a workflow.

### Docs and pin ripple (all of it, not some)

The tool count is load-bearing text in four places — `containers/wekan-mcp/README.md:9`
("**41 typed tools**"), `skills/wekan-mcp/SKILL.md:41` and `:42` (the `dev-boards` and
`admin-global-wekan` tier rows, each "full, 41 tools"), `:50` and `:107` (the "41 = 20
reads + 21 writes" arithmetic). **41 → 42** and the arithmetic becomes **20 reads + 22
writes**, in every one of those places, plus:

- `skills/wekan-mcp/references/call-shapes.md` — a row for the new verb, and the
  **"Surface deliberately absent"** section (line 96) re-worded: it currently lists
  checklist deletion as deliberately absent, and that sentence becomes false the day this
  ships. **Re-word availability, never licence** — C01's prevention sentence stays
  verbatim above it, so the section still says the agent does not create or recreate
  standard sets, and now adds that deletion exists as a bounded repair for
  human-created mistakes, not as a retry mechanism.
- the `.rulesync/skills/...` source and the regenerated `.opencode/skills/...` mirror, in
  the same commit (`rulesync generate`; never hand-edit the generated copy).
- image **rebuild + ToolHive redeploy** — the MCP servers run as containers under
  ToolHive, so a merged change is inert until the image is rebuilt and the server
  redeployed. The card is not done at merge.
- no new dependency, no `pyproject.toml` change: the REST client (`wekan_mcp/wekan.py`)
  already speaks this verb's shape.

### Clearing AD-177's ghosts, after ship + deploy

Read the card fresh, show what is there, then delete **only** exact 0-item ghosts:

1. `get_card_details` on `f2zQ9NF74AB6Akc5N`, and record the four checklist ids **from
   that read** — this payload deliberately stores no ids, because a saved list of board
   object ids goes stale the moment anyone touches the board, and delete is the worst
   verb to run off a stale list;
2. confirm each candidate has **0 items** and is a duplicate of a standard set that the
   `createCard` rule provisions;
3. one `delete_checklist` call per id;
4. re-read the card and report: five standard checklists remain, each with its items, and
   nothing else was touched.

Anything that is not an exact 0-item ghost is left alone and reported.

### Out of scope

Mid-run checklist "repair" or recreation (that is the duplicate C01 prevents, with a new
excuse); rules and their extras (card A); the upstream filings (card C); drift alerting
(card D); any change to the readonly tier's tool list.

## Provenance for the description

- `DECISIONS.md` **round-1 rulings table, row 19 (L65)** — "**Wait for the MCP
  `delete_checklist` verb** — owner will not hand-run raw REST; makes the wekan-mcp verb
  card load-bearing."
- `DECISIONS.md` **P1 (L456, in the `## Planning` section)** — the prevention law is
  **agent-scoped, not a platform claim**: the text must say the `dev-boards` surface has no
  delete verb and item-deletes leave ghosts, which is exactly the gap this card closes.
- `DECISIONS.md` **P21 (L500, in the `## Rework after ruling round 1` section)** — the
  five-payload list; B is the one this ticket's own fix depends on.
- `CARD.yaml` L15, L20, L25 — the observed fact (four ghosts, `Lifecycle`/`Type`/
  `Services`/`Human in the Loop`, 0 items, card `f2zQ9NF74AB6Akc5N`), the required record
  that **prevention is the only clean path**, and the owner-side cleanup note.
- `RESEARCH.md` **§R1 Q3** — the `DELETE /api/boards/:b/cards/:c/checklists/:cl` route and
  its cascade, read from the fork's route table and handlers.
- `containers/wekan-mcp/wekan_mcp/server.py` — the shipped verb list and the
  `WEKAN_MCP_READ_ONLY` mechanism that hides writes; `remove_rule` and
  `delete_checklist_item` are the docstring-marking models this verb copies.
- `skills/wekan-mcp/references/call-shapes.md:96` — the "Surface deliberately absent"
  text this card must re-word.

## Files the card will touch

| file | change |
|---|---|
| `containers/wekan-mcp/wekan_mcp/server.py` | one `@_write_tool delete_checklist`, destructive-docstring-marked |
| `containers/wekan-mcp/README.md` | verb + cascade note; **41 → 42** |
| `skills/wekan-mcp/SKILL.md` (+ `.rulesync` source) | tier rows, 41 → 42, arithmetic, pointer to the new shape |
| `skills/wekan-mcp/references/call-shapes.md` | new row; re-word "Surface deliberately absent", prevention sentence intact |
| image rebuild + ToolHive redeploy | the release leg |

## Validation commands the card runs

```bash
# 1. the verb exists, is a write tool, and is destructive-marked
git grep -n "def delete_checklist" -- containers/wekan-mcp
git grep -n -B2 "def delete_checklist" -- containers/wekan-mcp   # the docstring marking
python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py

# 2. the readonly tier really hides it — this is the proof, not the assertion
WEKAN_MCP_READ_ONLY=true python3 -c '
from wekan_mcp.server import mcp
import asyncio
tools = asyncio.run(mcp.list_tools())
names = sorted(t.name for t in tools)
assert "delete_checklist" not in names, "readonly tier exposed a destructive verb"
print("readonly tier:", len(names), "tools, no delete_checklist")'

# 3. the cascade, on a SCRATCH checklist on a scratch card — never a production card
#    create scratch checklist -> add one item -> tick it -> delete_checklist -> re-read.
#    The checklist is gone, no item remains, and no checked-item id survives that
#    belonged to it. Record the WeKan revision this was verified against.

# 4. the count ripple is complete
git grep -n "41" -- containers/wekan-mcp/README.md skills/wekan-mcp
# every surviving hit must be an arithmetic note that explains 42, not a stale count

# 5. rulesync, because a skill file moved
rulesync generate && rulesync generate --check

# 6. the ghosts, live, AFTER deploy: get_card_details -> four ids read fresh ->
#    delete_checklist x4 -> get_card_details again. Five standard sets remain.
```
