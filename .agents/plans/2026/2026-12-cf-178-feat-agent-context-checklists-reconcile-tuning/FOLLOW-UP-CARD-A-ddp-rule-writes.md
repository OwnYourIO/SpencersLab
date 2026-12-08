# AD-178 · Follow-up card A — DDP write leg in `wekan-mcp` (Route A)

Payload for a follow-up card. Nothing here has been written to the board.

## Card fields

| field | value |
|---|---|
| **Title** | `wekan-mcp: DDP write leg for board rules — make the rule checklist extras writable (Route A)` |
| **Destination** | **Inbox (Backlog swimlane — re-resolve the id via `list_lists` at use time)** |
| **Labels** | `Pipeline: Context`, `Provider: Local`, `Bucket: Context` — the parent's labels **minus `Research`** (this parent carries no research label today; the rule is: copy the parent's labels, drop any research label) |
| **`parent_id`** | `b6cg9XYGMe8MqLWF8` (AD-178) |
| **`fixes` edge** | drawn **on the child**, child → AD-178 |
| **`Priority`** | **left unset** |
| **Checklists** | **none added, nothing ticked.** C01's law: an agent never hand-creates a card checklist and never ticks one, and a blank standard checklist **is** an answer, not a neutral starting state. |
| **Description** | below, ready to paste |

## Description (ready to paste)

### What this card is, and what it is NOT (read this section first)

DDP rule writes give WeKan's **rule engine a writable automation surface**: the rule UI's
`extraActions` — the parts that carry a rule's checklist vocabulary — become creatable and
editable by this repo's MCP worker, so the board's rules can be built and amended from
code instead of a browser. R3 states the scope in one line, and that line is this card's
scope: "**DDP unlocks checklist *provisioning/vocabulary* automation only**"
(`RESEARCH.md` L317).

Scope any real work from a live `list_rules` read, never from this card. The only rule
shape any rules artifact in this repo contains is **one `createCard`-triggered rule with
five `addChecklistWithItems` parts** — `Model(s)`, `Services`, `Type`, `Lifecycle`, `Human
in the Loop` — which is what this ticket's `board-rules-v12.99-research-rounds.json` holds
(measured while correcting this card: one rule, five checklist-provision parts, zero
`checkItem` extras, no `moveCard` trigger anywhere in any tracked artifact). The
superseded generations of that artifact lineage did store `checkItem` extras —
`EXPLORE.md` L48–L50 names them, all on `createCard` rules — and those are dormant for the
reason in the next paragraph.

What it does **not** do is auto-tick anything. **Auto-tick on any released WeKan stays
impossible**, because the three-token `checkListId` typo sits in the rule engine's
*execution* path — `performAction`'s checklist-item lookup at `server/rulesHelper.js`
L1075/L1086 (`RESEARCH.md` L36, L351) — not in its creation path — a rule built
here, by this card or by the UI, still fires a no-op checklist action on every released
WeKan. Fixing that is an upstream filing, not a card of ours (see the follow-up card
naming the upstream filings). So this card's scope is **checklist creation and
vocabulary automation** — provisioning the standard sets and their rule wiring — and a
follow-up card that lands the upstream fix is the only thing that could ever make
rule-native auto-tick real. Keep that distinction in the card's title and body; a reader
who takes this card as the auto-tick fix will be disappointed and will re-litigate
ruling 12.

### Route A is the whole design — and its one open risk

Route A is **DDP**. The Meteor-native alternative (a real DDP client library) was
eliminated: every available DDP library is 8–11 years dead, and there is no external
Meteor SDK worth taking a dependency on — the client is hand-rolled, ~250–350 lines, in
Python, on `websocket-client`, which is the **one new dependency** this card adds.

The open risk, stated so the owner can weigh it before this card is started: **the service
user's DDP posture has never been probed** — R3's own risk 5, verbatim: "The **DDP posture
of the service user was never probed** (rule rows carry `source-only` stamps); first fire
must prove board-admin over DDP on a scratch rule." (`RESEARCH.md` L366.) REST works for
reads and mutations today, and the credential is expected to carry over: WeKan's REST login
mints exactly a Meteor resume token — `Accounts._generateStampedLoginToken()` +
`insertActiveLoginToken` — into `services.resume.loginTokens`, the same store the DDP
`login {resume}` handler queries (`RESEARCH.md` L328, L332; the DDP method itself is named
plainly `login`, implemented by `accounts._attemptLogin`, L326). What has NOT been
established is the gate the other way — the two methods this card drives,
`rules.createRule` and `rules.addPart`, are gated on `board.hasAdmin(this.userId)`
(`RESEARCH.md` L338, L340), and no one has read that answer for this user over a DDP
connection. R3 logged it as open question 4 as well
(L417: "First-fire probe for the implementer: board-admin posture of the login-mint user
over DDP"). The chain that left it unrun is **D6** (the owner's ask for this card) → **R3
risk 5 / OQ 4** (the probe, recorded and not executed) → **ruling 13** (DECISIONS.md L59:
the "card carries Route A + the caveat that ticking stays impossible"): no decision defers
this probe and none authorises it
either. So it is the **first pre-flight step** of this card, not a formality: if DDP is
unavailable to the service user, this card dies and the board-admin doctrine (cf-124 D11)
goes back to the owner with a different shape. Do not write `ddp.py` before the probe
passes.

### The concrete shape

New module **`containers/wekan-mcp/wekan_mcp/ddp.py`, ~250–350 lines**:

- **Handshake**: open the websocket, speak DDP version `1` (`connect` →
  `connected`), so the module pins the protocol it believes it is talking to.
- **Resume login with the already-minted REST token**: `login {resume}` against the
  **same `services.resume.loginTokens` store** the REST mint writes — no second
  credential, no second secret in the deployment. The REST token this server already
  holds is handed to the Meteor resume handler; the module never sees a password.
- **Id-correlated method calls**: every `method` message carries a generated id; the
  reply (`result` / `updated` / `ready` / `error`) is matched on that id, so concurrent
  calls cannot cross-talk.
- **Ping/pong** on the DDP interval, so an idle socket is noticed rather than assumed
  healthy.
- **One backoff reconnect** inside the **5-per-10 s login limiter** — exactly one
  reconnect attempt per call path, because a retry loop would burn the rate limit and
  turn one failure into a lockout.

Two new `@_write_tool`s on top of it:

1. **`apply_rules(board_id, rules[])`** — mirrors the UI's own sequence: `createRule` and
   then sequential `addPart`, with **mandatory client-side `stripDoc` and
   `normalizeTrigger` over `TRIGGER_MATCHING_FIELDS`**. This is the trap that would eat a
   week: the UI sends a trimmed doc with a normalised trigger, and the server stores what
   it is given, so a client that forwards a raw or over-complete doc produces a rule that
   **silently never matches** — it looks created, it reports success, and it does nothing
   forever. The normalisation is not a nicety; it is the difference between a working
   rule and a decoration.
2. **`update_rule_actions(board_id, rule_id, extra_actions[])`** — `removePart` followed
   by `addPart`, **in that order** (the reverse leaves a partially-ordered action list),
   under **`MAX_EXTRA_RULE_PARTS = 10`** (five fit, so a five-checklist provisioning rule
   sits well inside the bound — `RESEARCH.md` L347: "The five-checklist rule fits the cap
   (5 ≤ 10)"): the engine accepts only a bounded number of extra
   action parts, so a request that would exceed the bound must fail loud rather than send
   a truncated rule.

**Read-after-write via REST `get_rule`** — the DDP write is confirmed by reading the
rule back over the REST channel that is already proven to work. That is this card's
whole verification posture, and it is what makes the DDP write safe to ship at all:
a write whose effect can only be attested by the same unproven channel is not verified.

### Rejected routes, with their reasons (RESEARCH R3 TL;DR 3–5 (L316–L318), R3 Q4 (a)–(b) (L390, L392), R1 Q4 (L65), and `DECISIONS.md` D12)

| route | verdict |
|---|---|
| A real DDP library (Meteor client) | **rejected** — every candidate is 8–11 years unmaintained, and no external Meteor SDK exists that is worth the dependency. Hand-roll or nothing. |
| Playwright / browser automation of the rule UI | **kept as a one-off, owner-triggered fallback only** — R3: "a one-off, owner-triggered apply through an interactive agent session needs zero new code today — that is its honest niche", and it lands the same `rules.createRule`/`addPart` calls as Route A (`RESEARCH.md` L390). It is not a shipped verb: a headless browser inside the MCP container to click "Add action" ten times is not a maintenance story anyone wants, and R3 adds that the import it drives is append-only, so even the manual case re-adds rather than reconciles. |
| Raw Mongo writes | **out, permanently** — the cluster runs **FerretDB with no oplog**, so there is no change stream to reconcile against and no safe way to know what a direct write invalidated. It is also the one route that bypasses every permission check WeKan has. |

### Follow-on ripple

- **The full ripple, in one list** (each of these is a real edit, not an idea): the MCP
  tier table goes **41 → 43 tools** (`apply_rules`, `update_rule_actions`);
  `containers/wekan-mcp/README.md`; `skills/wekan-mcp/SKILL.md` **and**
  `skills/wekan-mcp/references/call-shapes.md` — including its **"Surface deliberately
  absent"** list (L96–L107, read in the C08 round-2 fix), which does **not** name rule
  writes: it lists whole-entity deletes, attachments, webhooks, imports/exports and
  member/user administration, while rule writes already sit on the surface at L83–L85
  (`create_rule`/`update_rule`/`remove_rule`). Card A's edit there is therefore new verb
  rows in the write-tools table, not that list; card B owns the list's whole-checklist
  line;
  `skills/wekan-api/references/rest-api-overview.md`'s rules section;
  `skills/wekan-board-provision/SKILL.md` **and** the `scripts/provision-board.py`
  docstring, where "only through the UI wizard" becomes "…or through the MCP rule
  tools"; the `boards` skill's cutover wording; and
  `tests/wekan-board-provision/board-provisioning.sh`'s registry pins.
- **Ship = image rebuild + ToolHive redeploy.** The MCP servers run as containers under
  ToolHive; a merged `containers/wekan-mcp` change does nothing until the image is
  rebuilt and the ToolHive-managed server is redeployed. The card is not done at merge.
- **The `wkp_` PAT stays required anyway.** DDP rides the already-minted REST token; it
  does not replace the token story, and nothing about this card relaxes the
  read-scoped-PAT gate on the readonly tier.
- **Doctrine stays with the owner.** cf-124 D11 — board-admin rule work is "never
  applied by an agent" — is not this card's to widen. The **first fire of these verbs
  must prove board-admin over DDP on a scratch rule**, deliberately, as an owner act,
  before any rule set is authored with them. This card ships capability; it does not
  spend the owner's doctrinal budget, and it does not decide that the board's existing
  rules may be touched by an agent.

### Out of scope

The checklist **execution** typo (upstream), `delete_checklist` (a separate card),
mid-run checklist recreation (prevented, not repaired — that prevention law is C01's),
the drift **alert** (read-only card), and any write to the live AI-Dev board rules from
this ticket.

## Provenance for the description

Every citation below was read off the tracked files at this ticket's HEAD, not from
memory. Line numbers are the cited file's own.

- `RESEARCH.md` **§R1 verdict (L10)** — the `checkListId` typo is still in WeKan `main`,
  in three spots, still unfiled upstream; **rule-driven auto-tick is impossible on any
  released WeKan** [V]. This is the caveat the first paragraph carries.
- `RESEARCH.md` **§R1 (L36), citing [S11][S12][S13]** — the typo mechanics:
  `checkItem`/`uncheckItem` query `{title, checkListId: …}` (capital-L) while stored
  items are keyed `checklistId`, and `getChecklistItem` is a pass-through with no key
  normalisation, so the selector can never match and the action is a silent no-op.
- `RESEARCH.md` **§R3 Q1 (L351)** — the typo is **not** in the write path:
  `rulesButton.js` contains no `checkListId` usage at all, the write methods store docs
  verbatim, so a DDP-written rule executes exactly what a UI-written rule executes.
- `RESEARCH.md` **§R3 TL;DR 4 (L317)** — "DDP unlocks checklist *provisioning/vocabulary*
  automation only" — the card scope in the source's own words.
- `RESEARCH.md` **§R1 (L40), [S15]** and **§R1 [S16]** — the searched-and-empty evidence
  that this is unfiled and unfixed (quoted verbatim on card C so nobody re-searches).
- `RESEARCH.md` **§R1 (L61), [S20][S21]** — what REST *can* do today (read single-action
  rules, pause/resume, export the board with full rules-with-extras, import as a *new*
  board), which is why an apply-over-REST story does not exist and DDP is the only wire.
- `RESEARCH.md` **§R3 (L384)** — "WeKan-specific rules/API wrapper: **none found**".
- `DECISIONS.md` **D12** — the R3 verdict: Rules → Import JSON is itself DDP
  (`rules.createRule` + sequential `rules.addPart`, board-admin gated); Route A is a
  hand-rolled DDP leg with one maintained dep (`websocket-client`) resuming the
  login-minted token; the full `rules.*` family is present at the deployed v12.99 pin;
  Route B dead; Playwright reaches the same wire result with browser fragility; raw Mongo
  out (FerretDB, no oplog → polling only). D12 sizes the module at **~400–500 LOC**; the
  plan (C08's contract) says **~250–350** — the card should re-size from its own probe
  rather than pick a number.
- `DECISIONS.md` **round-1 rulings table, rows 12 + 13 (L58–L59)** — the owner put both
  upstream filings on a card, and for route 13: "card carries Route A + the caveat that
  ticking stays impossible".
- `RESEARCH.md` **§R3 risk 5 (L366)** and **§R3 open question 4 (L417)**, read with
  `DECISIONS.md` **D6 (L17)** and ruling 13 — the whole basis for the "one open risk"
  paragraph: the probe exists in the record as an unrun risk and an open question, and no
  entry defers it.
- `RESEARCH.md` **§R3 Q1 (L326, L328, L332, L338, L340)** — the login/resume mechanics and
  the `board.hasAdmin(this.userId)` gate the probe has to read.
- `DECISIONS.md` **P21 (L500, in the `## Rework after ruling round 1` section)** — the
  payload list this file belongs to, and the requirement that the caveat sit in card A's
  first paragraph.
- `DECISIONS.md` **round-1 rulings table, row 19 (L65)** — the reason card B exists and
  why this card does not overlap it (`delete_checklist` is that card's scope, not this
  one's).
- `CARD.yaml` — the description's own ask: *"a related follow up card … that investigates
  and adds/fixes a rule to autocheck items … If it's not doable, let me know rather than
  working around as I have an alternative approach."* This card is that answer, with the
  not-doable half attached to it rather than quietly dropped.

## Files the card will touch

Paths verified against the tree: the package is `containers/wekan-mcp/wekan_mcp/`
(`server.py`, 2166 lines, 20 read + 21 write tools = the 41 in the tier table; HTTP lives
in `wekan.py`, which mints and attaches the token at L144).

| file | change |
|---|---|
| `containers/wekan-mcp/wekan_mcp/ddp.py` | **new** — the DDP client, ~250–350 lines (D12 sized it 400–500; re-size from the probe) |
| `containers/wekan-mcp/wekan_mcp/server.py` | two `@_write_tool`s (`apply_rules`, `update_rule_actions`) beside the existing `create_rule` / `update_rule` / `remove_rule`, which cover **single-action** rules only |
| `containers/wekan-mcp/wekan_mcp/wekan.py` | possibly the token hand-off to `ddp.py`'s resume login |
| `containers/wekan-mcp/pyproject.toml` | one new dep: `websocket-client` |
| `containers/wekan-mcp/README.md` | tool count 41 → 43, new verbs, the DDP-vs-REST posture, the auto-tick caveat |
| image rebuild + ToolHive redeploy | the change is inert until the image is rebuilt and the ToolHive-managed server is redeployed |
| `skills/wekan-mcp/{SKILL.md,references/call-shapes.md}` | tier table rows, new verb shapes, the "Surface deliberately absent" re-wording |
| `skills/wekan-api/references/rest-api-overview.md` | the rules section: extras are reachable, over DDP |
| `skills/wekan-board-provision/SKILL.md`, `scripts/provision-board.py` | the "only through the UI wizard" wording, plus its docstring |
| `.agents/skills/boards/SKILL.md` (+ `.rulesync` source) | the cutover wording for rule-authored checklist provisioning |
| `tests/wekan-board-provision/board-provisioning.sh` | registry/tool-count pins that name 41 |

**Nothing else is added to this list.** In particular there is **no `ddp_probe` module**:
the probe in the validation section is a throwaway script in a scratch directory, written
and discarded by the implementer, because it has to run before `ddp.py` exists. R3's own
change surface names exactly these files and no probe module (`RESEARCH.md` L364).

`containers/wekan-mcp/wekan_mcp/server.py` already ships `create_rule(board_id, title,
trigger, action)` and `update_rule` over REST: those take **one** action and no
`extraActions`, so a rule that carries extras is readable but not authorable through
them. That gap — not a missing REST verb — is what the DDP leg fills.

## Validation commands the card runs

No `docker` daemon exists in agent sessions, so the build is **CI-deferred**: the
container lane's designed shape is a build that runs in Forgejo CI on the pushed branch,
and the card captures build-critical facts from the pinned base image (`FROM
python:3.15-slim`) rather than pretending to build locally. Credentials stay in the
process environment — a token is never a command-line argument.

```bash
# 1. the probe FIRST — nothing else runs until it passes. There is NO probe module in this
#    card's file list and none is to be shipped: the probe is a throwaway script the
#    implementer writes in a scratch directory (outside the repo), because it must run
#    before ddp.py exists. It needs three things only: open the websocket at the site root
#    plus `/websocket` (https→wss, `RESEARCH.md` L322), send
#    {"msg":"connect","version":"1","support":["1","pre2","pre1"]} and wait for
#    {"msg":"connected"} (L322), then {"msg":"method","method":"login",
#    "params":[{"resume": <token>}]} with the token already in the environment (L328), and
#    one `rules.*` call against a scratch rule to read the board-admin answer (L338).
#    The env names are the shipped ones — WEKAN_BASE_URL and WEKAN_TOKEN
#    (containers/wekan-mcp/README.md L29, L84-90) — and the token is read from the process
#    environment, never passed as a command-line argument.
python3 /tmp/opencode/ddp_probe.py            # not committed, not shipped
# the probe must show a DDP "connected" for version "1", an ok resume-login result, and
# one method round-trip whose reply carries the request id (L324). Any auth failure means
# STOP and report — do not write ddp.py against a protocol that cannot authenticate.

# 2. the module and the two verbs compile
python3 -m py_compile containers/wekan-mcp/wekan_mcp/ddp.py \
  containers/wekan-mcp/wekan_mcp/server.py

# 3. the normalisation is really applied (the silent-never-match trap)
git grep -n "strip_doc\|normalize_trigger\|TRIGGER_MATCHING_FIELDS" -- containers/wekan-mcp
git grep -n "MAX_EXTRA_RULE_PARTS" -- containers/wekan-mcp     # and its value is 10
python3 -m pytest tests/wekan-mcp -q                            # this container's suite

# 4. the tier table and the tool count move together
git grep -n "41\|43" -- containers/wekan-mcp/README.md skills/wekan-mcp | head
# both must read 43 (20 reads + 23 writes) once the verbs exist

# 5. read-after-write, live, on a SCRATCH rule only — through the MCP tool, then read it
#    back with the REST `get_rule` path and compare the stored parts against what was
#    sent: same trigger fields, normalised, parts in order, 10 or fewer extras. Then
#    remove the scratch rule. No existing board rule is touched — the shape to keep is
#    additive, "never touch the primary action of rules you didn't author"
#    (RESEARCH.md L366 risk 4) — and the
#    first fire of the write path over DDP is an owner act on a scratch rule (cf-124 D11).
```
