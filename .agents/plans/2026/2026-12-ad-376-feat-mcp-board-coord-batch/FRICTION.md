# FRICTION.md — append-only (coord appends; lifecycle open → fixed/ignored)

## F1 — 2026-12-19 — HANDOFF.md write denied by coord edit grant — OPEN
- What: the owner's fallback route names HANDOFF.md in the ticket folder; `agent-board-coord-pr`'s edit grant denies both absolute and relative `HANDOFF.md` paths in the batch folder (permission.rejected ×2), while QUESTIONS.md/DECISIONS.md/CARD.yaml writes to the same folder succeed.
- Resolution used: owner's alternate carrier — batch content rides the cards (batch-intake comments posted on all 7 sibling cards; batch shape recorded in DECISIONS D1 + the AD-376 claim comment).
- Note for owners: if HANDOFF.md is meant to be coord-writable, the agents-sync permission matrix needs the row (the boards skill's Long-form handoff section assumes it exists).

## F3 — 2026-12-19 — six prior-ticket scope guards structurally red on any 3b6d080d9-rider branch — OPEN (coord wording leg)
- What: review-full round 2 recorded (not charged) six prior-ticket scope guards pinned to the shared range base — ad-301, ad-306, ad-350, feat-step10-deploy-watch, services/hivetools-kubernetes-mcp-docs, services/mariadb-ilias-oldmode — structurally red for ANY later branch (same family as the whitelisted cf254 s6). None speaks to this batch's code.
- Resolution used: reviewer suggested folding them into the standing whitelist wording; recorded here for the close-out's whitelist statement (owner leg for any suite repair).

## F2 — 2026-12-19 — parallel scouts clobbered the shared EXPLORE.md — FIXED
- What: scouts B, C and D each reported appending their section, but the four parallel writers raced on the one shared file and last-writer-left won — only Scout A's section survived on disk (caught by agent-plan's read, recorded in its Risks).
- Resolution used: serialized recovery — each scout session re-appended its section from context, one at a time (B, then C, then D), preserving the prior sections byte-for-byte; all four sections now on disk.
- Lesson: multi-scout fan-out on the ONE shared file needs serialization (or per-scout fragment files) — the append-only contract assumes no read-modify-write race.