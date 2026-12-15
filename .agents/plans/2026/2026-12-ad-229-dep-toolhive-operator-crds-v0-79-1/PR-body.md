## What

Replaces the never-firing toolhive `sourceUrl` packageRule in `renovate.json` with the validated corrected shape (full OCI `packageName`s instead of bare chart names), so the next Renovate tick's toolhive PRs actually carry Release Notes. This is card AD-229's research delivery: Round 1 (changelog source) + Round 2 (version-change risk) findings ride the PR #75 comment; the code deliverable is the rule fix.

## Why

The shipped rule matched bare chart names (`toolhive-operator`, `toolhive-operator-crds`), but Renovate's `matchPackageNames` matches `packageName`, which the helmv3 manager resolves to the full OCI path `ghcr.io/stacklok/toolhive/toolhive-operator{,-crds}` for `oci://` chart deps — so the rule never fired (proven: `test_package_rules` 0-vs-1 match; #302/#303 note-less while same-batch sibling rules fired).

## Scope notes

- **No version bump**: v0.79.1 is already on main (landed via AD-251 C02) and rated SAFE — no config changes needed for the bump. The card's bump premise is stale (PR #75 closed/superseded).
- #302/#303 (0.80.0 successors) are maintenance-only, safe-to-merge — the merge decision is human-owned.
- The t8 count re-pin 38→39 rides the implementation commit (AD-221 #296 landed the 39th rule without re-pinning; pair-whole law).

## Validation

`tests/services/forgejo-renovate.sh` exit 0 (t8 count 39) · 7-leg shape block green (byte-exact RESEARCH.md rule shape) · `git diff` entry-containment clean (only the toolhive entry moved) · `global-renovate validate_config` valid:true · `aislop ci --changes` 0 errors · chunk review APPROVED + final whole-plan review (see plan folder).

## Open questions

- [ ] Q1 card premise is stale — PR #75 closed, v0.79.1 already on main — options: rule-fix + risk record | extend to #302/#303 | close card — taken: rule-fix + risk record — why: standing policy makes the rule fix a no-ask add; both research rounds answered either way
- [ ] Q2 rule-fix vehicle — options: in-place one-commit replace | add a new rule — taken: in-place one-commit — why: the RESEARCH.md shape is validated for replace-in-place, count unchanged
- [x] Q3 suite re-pin — resolved: t8 is count-only (38→39 re-pin verified, no re-pin needed beyond the test agent's)
- [x] Q4 plan filename date — resolved: workspace clock wins (2026-12-14)
- [ ] Q5 post the findings comment on closed PR #75 anyway — options: yes | no — taken: yes (degrade to a card comment if the write is denied) — why: the card explicitly asks for it and it is informational

## Friction

- [ ] tests/renovate/external-dns-changelog-rule.sh is red on main independent of C01 (stale contract suite: T3 needs a live base..HEAD diff — its cf-223 edit already merged; T4 census pins 38/8 vs actual 39/9) — resolution used: left as-is (one branch one concern) — options: follow-up card | leave

wekan-card: AD-229 · ad-229-dep-toolhive-operator-crds-v0-79-1 · card=dWNZLDRepaP2sZYFA · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/dWNZLDRepaP2sZYFA
