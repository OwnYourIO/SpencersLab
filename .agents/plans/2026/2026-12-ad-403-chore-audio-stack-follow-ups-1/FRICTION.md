# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-23 · plan (run -1) · the deployed `dev-boards` `get_card_details` returned no `comments` block (pre-cf-169 build) and empty `slug_stack`/`current_session`, so the re-pick defect record and the run-1 `Sessions` line could not be read from the card thread · resolution: CARD.yaml written from the available read (description/checklists/fields) with the degrade noted in its header; defect evidence grounded from `EXPLORE.md` + run 1's frozen `DECISIONS.md`/`chunks/C03.md` · fixed