# PLAN: wekan-mcp — bounded `delete_checklist` tool (card-scoped checklist removal)
feature: 2026/2026-12-ad-193-feat-wekan-mcp-delete-checklist-tool
card: `CARD.yaml` — BOARD RUN (coordinator writes it at kickoff from one `get_card_details`; it is not in this folder yet). Schema + writer law: the wekan-mcp skill's CARD.yaml section — cited, not restated.

## Goal

Add the fourth bounded destructive write verb, `delete_checklist(board_id, card_id, checklist_id)`, to `containers/wekan-mcp/wekan_mcp/server.py` over the card-scoped REST route `DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId`, on the route-trust posture RESEARCH.md proves at the deployed WeKan revision (v12.99, commit `1f12b20291dc`). Ship it in one cohesive round that re-pins every count and prose surface (43 → 44 = 20 reads + 24 writes) and adds the archive-card-style test suite, so the verb, docs, and suites land green together.

## Out of scope
- `delete_card` / `delete_list` / `delete_board` / member removal — the omission law stands; no bulk form, no cascade flag, no board-/list-wide variant (card Non-goals).
- Deploy pins in `services/dev/prod/values.yaml` + `services/gpu/prod/values.yaml` (`:v162`) — the rebuild fan + Renovate re-pin + human merge + ArgoCD sync are the owner/user leg (EXPLORE §7, §8: don't "fix" the pin shape here).
- The five-card ghost clear (#177 `f2zQ9NF74AB6Akc5N`, #64, #67, #65, #66) — deferred to a post-deploy, explicitly owner-directed step; the recipe is cf-178 FOLLOW-UP-CARD-B L102-116 (ids read FRESH via `get_card_details`, only exact 0-item ghosts, one call per id, re-read to report). It cannot run pre-deploy: the deployed `:v162` does not carry the verb.
- Preload Arm B (adding `id` to preload item dicts) — rejected, see OQ-3 / DECISIONS D3.
- A client-side membership pre-read belt — rejected, see OQ-2 / DECISIONS D2.
- `scripts/provision-board.py` and the `wekan-board-provision` skill's engine law (additive-only) — the runbook's *why* is re-worded, the engine never loosens (EXPLORE §4 item 5).
- The readonly tier's tool list (the verb rides the existing `@_write_tool` gate; nothing new to hide), rules/rule extras, `tests/cf96-deploy/` historic probe records.

## Commands
Every command from the worktree root. No helm involved (container + skills + docs work); pytest does not run here — `tests/wekan-mcp/` is bash static + offline-exec suites that **abort at first red** (run id-subsets when debugging).

- registry count truth: `python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py` → must print `20 24 44` post-ship
- doc count claims: `python3 tests/wekan-mcp/registry-parity.py claims containers/wekan-mcp/wekan_mcp/server.py containers/wekan-mcp/README.md skills/wekan-mcp/SKILL.md skills/wekan-mcp/references/call-shapes.md skills/wekan-api/SKILL.md` → pass
- doc table rows: `python3 tests/wekan-mcp/registry-parity.py rows containers/wekan-mcp/wekan_mcp/server.py containers/wekan-mcp/README.md skills/wekan-mcp/references/call-shapes.md` → pass
- suites (full folder, all green): `bash tests/wekan-mcp/delete-checklist.sh` (new), `bash tests/wekan-mcp/tools.sh`, `bash tests/wekan-mcp/archive-card.sh`, `bash tests/wekan-mcp/skill-surface.sh`, `bash tests/wekan-mcp/card-details.sh`, `bash tests/wekan-mcp/dependencies.sh`, `bash tests/wekan-mcp/preload-folds.sh`
- syntax: `python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py`
- rulesync (obliged by the boards-skill source edit, same commit): `rulesync generate && rulesync generate --check`
- quality gate (CI-primary; every touched file must clear it): `npx aislop ci --changes`
- readonly-tier proof, offline: covered by the new suite's t1 arms; the live import proof (`WEKAN_MCP_READ_ONLY=true python3 -c 'from wekan_mcp.server import mcp; …'` — FOLLOW-UP-CARD-B L164-170) runs only if fastmcp imports in this workspace, else report `no-deps, suite-static-deferred` honestly; the authoritative done-proof is the post-deploy `tools/list` probe (owner/user leg, present with exact steps, never run blind).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | `delete_checklist` verb + full doc/pin sweep in one commit | M | 1 | [] | sole chunk — the `claims`/`rows` parity arms read the LIVE registry, so server.py's +1 write and the four doc surfaces' count moves cannot land apart without reddening the suites mid-run (EXPLORE §0, §5) |

One chunk is deliberate: the verb, its module-docstring ledger move, the four parity-pinned docs, the two prose-only docs, and the regenerated boards mirror form one reviewable unit — the AD-284 archive-card round is the in-repo exemplar ("the freshest single-commit write-tool+docs round", EXPLORE §5). Splitting the prose-only surfaces into a second chunk would mint a chunk a single S task could have joined (role-plan rule). Test files land BEFORE dev per the repo pipeline law (`agent-test` writes the whole round first — designed-red is sanctioned, cf-68/AD-284 precedent).

## Wave order
1. C01 — `agent-test` writes `tests/wekan-mcp/delete-checklist.sh` + the `tools.sh` t2 and `preload-folds.sh` a0 re-pins → `agent-dev-local` lands C01 green → `agent-review` re-runs the whole Commands list → Final Review over the whole plan. The deploy chain and ghost-clear wave are recorded `deferred` in STATE.json, owner/user-owned.

## Risks / assumptions
- **Deployed-build lag**: every new claim ships stamped `source-only 2026-12` (call-shapes legend law); nothing may claim the *deployed* surface changed until the owner's post-deploy `tools/list` probe lands. The boards-skill sentence ("`dev-boards` registers no `delete_checklist` verb") describes the agent path from repo source; its re-word is part of C01 per EXPLORE §4 item 6 (verified: `.rulesync/skills/boards/SKILL.md:19` carries it verbatim and it truly goes false on ship).
- **`preload-folds.sh` a0 is red at BASE** (pins 20/21/41; registry is 20/23/43 — AD-284's missed re-pin, EXPLORE §5). C01 absorbs the re-pin to 20/24/44 with a dated attribution comment (decision OQ-4/D4), so this run hands off fully green and the attribution lives in the commit text and DECISIONS.md, not in silence.
- Prose drift the parity arms do NOT catch (EXPLORE §8 sweep patterns): `git grep -in 'no verb\|never through this surface\|no whole-checklist\|no delete_checklist\|three marked-destructive\|43 = 20\|full, 43\|43-tool\|43 typed\|all 43'` — every surviving hit must be an arithmetic note explaining 44, never a stale claim.
- Cascade is a server property (RESEARCH F4): items and ticks die with the checklist; the hook is best-effort DB-side, invisible to the caller — the docstring says so honestly and the plan adds no client answer (a retry re-404s the gone checklist).
- Upgrade-watch, doc-line at most (RESEARCH I7): WeKan 13.x adds `assertListNotRefused` to the route — still a real 4xx the client raises; no code action.
- The aislop CI gate scores every touched file, including the regenerated `.opencode/skills/boards/SKILL.md` mirror.

## Open questions
All five carried in from EXPLORE §9 / the launch brief; every one is adjudicated from the folder's evidence (EXPLORE + RESEARCH + cf-178 card B) — none blocks the plan, none needs user input. Recorded per the board deferred-approval ruling (HITL set omits Planning; plan ships approved, note D10).

- **OQ-1 (EXPLORE §0).** Is the ship target 42 or 44? — best-guess taken: **44 = 20 reads + 24 writes** (measured `registry-parity.py counts` → `20 23 43` at base; AD-284 moved the base the card text predates) — impact: every count literal and both arithmetic spellings move to 44; card text's 41/42 is stale, suites read the live registry so only the two named literal pins move.
- **OQ-2 (RESEARCH §I1-2).** Refusal mechanism for a wrong-card/nonexistent checklist id? — best-guess taken: **route-trust + `_embedded_error` belt** (upstream v12.99 `server/models/checklists.js` L394-404 compound `{_id, cardId}` selector → real 404 with `Checklist not found or does not belong to the specified card`; no 200-embedded-error arm on this route) — impact: zero extra client code for scoping; the pre-read belt is documented as a rejected alternative (ceremony: duplicates the server check, costs a round-trip, no extra correctness per RESEARCH F2 race note); the docstring is pinned to the verified revision so the claim stays falsifiable.
- **OQ-3 (EXPLORE §6).** Preload Arm A (document the item-id gap) vs Arm B (add `id` to preload item dicts)? — best-guess taken: **Arm A** — impact: `delete_checklist` needs only `checklist_id` (preload carries it); item-level verbs already require `get_checklist` for item ids; Arm B would re-shape three byte-pinned suites (`dependencies.sh` t9, `card-details.sh` t2, `preload-folds.sh`) against an undocumented-size posture for a verb that does not need it. C01 states on the `list_checklists`/`get_checklist`/`delete_checklist_item`/`preload_board` rows that item ids come ONLY from `get_checklist` — the card's "do not leave it implicit" is satisfied doc-side.
- **OQ-4 (EXPLORE §5).** Absorb the pre-existing `preload-folds.sh` a0 red or attribute it? — best-guess taken: **absorb with dated attribution** (re-pin 21→24 / 41→44, header comment naming AD-284's missed re-pin and AD-193's +1) — impact: the run hands off all-green (review can re-run the whole Commands list with no exclusion list); pure attribution would leave every future review carrying a known-red exemption. Recorded here and in DECISIONS.md so it reads as an explicit call, not a silent fix.
- **OQ-5 (EXPLORE §8 / card B).** Run the five-card ghost clear inside this ticket post-deploy? — best-guess taken: **out of ticket** (deferred) — impact: the clear needs the DEPLOYED verb (`:v162` predates it) and the whole chain merge→fan→Renovate re-pin→human merge→ArgoCD sync is owner/user-owned; the ticket ships the recipe pointer + probe checklist as the deploy note, and the clear runs later as its own owner-directed wave (ruling 19 says the ghosts wait on this verb — they wait one more step, on its deploy).
