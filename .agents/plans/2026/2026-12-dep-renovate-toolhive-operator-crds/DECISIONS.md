# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-18 plan: The deliverable is an ASSESSMENT (findings file + PR comment), not a repo change — the bump rides renovate's branch `renovate/toolhive-operator-crds-0.x` and the merge is human-owned (AD-296 C12: agents never merge/close/rebase). Rejected: applying the pin bump on the ticket branch (hand-bump law + renovate ownership).
- 2026-12-18 plan: No `renovate.json` change — the changelog ladder is at its ceiling: the AD-230 toolhive `sourceUrl` rule works (PR #418 already embeds full v0.81.0 release notes), so no standing-policy rule add fires. Rejected: adding `changelogUrl` (redundant second link, AD-214/AD-235 reasoning); `extractVersion` (unsafe, AD-207).
- 2026-12-18 plan: One assessment covering the #417+#418 PAIR (operator + crds released together upstream; the version-skew question is only tellable with both), comment posted on #418 per the card, #417 cross-referenced. Rejected: #418-only assessment (misses the skew story); a second card/comment for #417 (its own walk owns it).
- 2026-12-18 plan: Single S chunk — assessment + delivery, no code change in scope; test leg is the grep/verification checks in the plan's Commands. Rejected: multi-chunk split (nothing separates into independently reviewable deliverables at this size).
- 2026-12-18 plan: Expected verdict **safe to merge** (low risk) — grounded: PR scope is exactly Chart.yaml+Chart.lock; the upstream CRD delta is one additive CRD (`virtualmcpservers`, the vMCP scope-authorization settings); the fleet's served CRDs (`mcpservers`, `mcptoolconfigs`) are untouched; no exact-pin test or floor (`>=0.63.0`) breaks. Merge stays human-owned either way.
- 2026-12-18 human: USER DIRECTIVE post-close-out — (a) pull main into the branch (coord merged origin/main ff2d1b92b, clean; PR #418 MERGED human-side 21:55:35Z so crds 0.81.0 is now main's state), (b) fix the lock (verify-first: `helm dependency update`, commit only if it changes), (c) group the two toolhive packages in renovate so they update together at the SAME version in ONE PR — the #417/#418 split is the defect. Recorded as chunk C02 (STATE.json `chunks.C02.brief`; chunk file unwritable by coord's grant — brief rides STATE + launch). No version hand-bumps (Hard rule); the AD-230 sourceUrl rule is preserved, not replaced.

## Deferred
- ...