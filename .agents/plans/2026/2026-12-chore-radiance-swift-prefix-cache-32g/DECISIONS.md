# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Comments and dated annotations are append-only; the "family figure 16384" history sentences in values, testlib and receipt_gate prose are era record — annotate, never erase (roster note D38 row :151 is the precedent text shape).

## Decisions
- 2026-12-14 plan: one chunk (C01, S) — the values byte move and the testlib/pair-law re-pin land in ONE commit. Alternative rejected: split values-edit and test-re-pin chunks. Why: a values move without the re-pin leaves FLASH_PAIR_LAW red between commits (a chunk must build with validations green); the pieces are one subsystem, one review.
- 2026-12-14 plan: proceed at 32768 (32 GiB) on the card as the ruling; the 40Gi/60Gi band-vs-tier sizing question rides as a dated boot-print-adjudicated risk rider (plan Q1), never resolved in-tree. Alternative rejected: pre-emptively editing the memory band. Why: the card's ask is the tier byte only, fleet convention is PRINT ADJUDICATES, and a band edit is a separate owner-sized decision.
- 2026-12-14 plan: only the swift-tp2 row moves; every other RADIANCE_PREFIX_CACHE_MIB lane keeps its figure (do-not-harmonize, D38 precedent). Alternative rejected: harmonizing the family to 32768. Why: D38 recorded "do not harmonize" for exactly this class of move; the eviction evidence is swift-tp2-specific.
- 2026-12-14 plan: cite the radiance chart/FORM, not the llama-swap skill — the card's "llama-swap --prefix-cache-mib" wording is a naming slip (EXPLORE §0): swift-tp2 is the radiance engine, served by charts/radiance; the env channel is RADIANCE_PREFIX_CACHE_MIB.
- 2026-12-14 coord: C01 tasks 2-6 (radiance_testlib.py + receipt_gate.py re-pin) routed to the test session ses_d8925515effeZI0lewAEmj66KO — the agent-dev-pr floor denies edit on charts/**/tests/** by repo law; the test lane owns those files and cannot commit, dev lands the single commit afterwards. Alternative rejected: widening the dev floor (a reverted-state bug class per permissions.md) or committing the between-state. Why: mechanical routing that honors every floor; the plan's content is unchanged, so no replan.

## Deferred
- Owner boot-print adjudication of the doubled tier against the 60Gi ceiling (plan Q1 rider) — post-merge, boot is an owner/deploy leg.