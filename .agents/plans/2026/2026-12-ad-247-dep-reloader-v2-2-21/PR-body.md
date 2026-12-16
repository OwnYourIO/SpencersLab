## Dependency research: Reloader 2.2.18 → 2.2.21 (AD-247)

Bumps the reloader helm chart (stakater) pin 2.2.18 → 2.2.21 in `charts/base/values.yaml` (one line), matching Renovate PR #17, and delivers the card's research deliverables — the full findings are posted on PR #17 (comment 2496).

**Research TLDR** (RESEARCH.md, both rounds, in the ticket folder):
- **Round 1** — a viable external changelog source exists (public repo; GitHub Releases carry real bodies for chart-v2.2.19/20/21). PR #17's empty Release Notes are a `chart-vX.Y.Z` tag-family mismatch in Renovate's release matcher — NOT a token/config gap (the lab's donor token is wired, proven by PR #349). Embedding is unreachable by config; this PR adds the link-only `changelogUrl` to the existing reloader rule (census re-pinned 24/10/1).
- **Round 2** — 42 commits (app v1.4.22 → v1.4.25): bug fixes, CVE bumps (x/net CVE-2026-78661/CVE-2026-97045; Go CVE-2026-111943), inert chart additions. Zero breaking changes, deprecations or migrations; nothing intersects this repo's usage.
- **Recommendation: SAFE TO MERGE** — no configuration changes needed. Merging PR #17 stays the human's decision.

**Validations:** `tests/renovate/reloader-pin.sh` 4/4 (red→green recorded), `chart-yaml-legs.sh` 9/9, `helm lint` + `helm template charts/base` green, `aislop ci --changes` 0 errors/0 warnings. Final whole-plan review: APPROVED.

wekan-card: AD-247 · ad-247-dep-reloader-v2-2-21 · card=qbpmMvdHWTj3oTjsP · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/qbpmMvdHWTj3oTjsP

## Open questions
- [x] Why does PR #17 embed no Release Notes despite the existing sourceUrl? — options: donor-token gap | tag-family mismatch | nothing to fix — taken: tag-family mismatch PROVEN from Renovate source; donor token ruled out (PR #349); link-only changelogUrl added (rung research)
- [x] Proactively add changelogUrl for reloader? — options: only if link-only is the honest ceiling | never — taken: yes — embedding is unreachable by config (rung reversible)
- [x] Pin-test placement/shape? — options: tests/renovate/reloader-pin.sh | no test — taken: written, T1-T4, red→green recorded (rung reversible)
- [x] Anything in scope beyond reporting? — options: no (merge/cluster/CI human-owned) | broader — taken: no; run ends at push + PR comment (rung placeholder)

## Friction
- [ ] agent-dev-pr/coord edit floors block PR-COMMENT.md (no new .md creatable in the ticket folder mid-chunk) — resolution used: posted body recorded verbatim in DECISIONS.md D7; the posted comment is the deliverable
- [ ] chart-yaml-legs.sh header comment carries stale pre-existing census figures — resolution used: left untouched, out of scope of the re-pin
- [ ] external-dns-changelog-rule.sh pre-existing red at merge-base — resolution used: recorded, not this run's to fix
- [ ] helm template charts/base needs `helm dependency build` first in a fresh worktree — resolution used: build before the template leg; worth a Commands note for future chart chunks
