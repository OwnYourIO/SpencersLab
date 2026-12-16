# C01 tests — content rubric for `PR277-COMMENT.md` (agent-test wrote; review runs as first step)

Validation is a content rubric + grep anchors, NOT helm/pytest (plan Commands; DECISIONS 2026-12-16 plan:
zero code/chart change). Run all commands from the worktree root.

Setup:

```sh
TF=.agents/plans/2026/2026-12-ad-277-dep-nodejs-4a58077
C=$TF/PR277-COMMENT.md
```

## A. Artifact grep anchors — every anchor must pass; each names the criterion it covers

| # | AC | Command | Must hold because |
|---|----|---------|-------------------|
| A1 | AC2 | `grep -q '28147155' "$C"` | old digest short form present (digest-vs-version fact, AC2) |
| A2 | AC2 | `grep -q '4a58077' "$C"` | new digest short form present (AC2) |
| A3 | AC2 | `grep -q 'node:26-bookworm-slim' "$C"` | the SAME tag both sides — digest-only, not a version bump (AC2) |
| A4 | AC2 | `grep -qE '26\.12\.1' "$C" && grep -qE '26\.15\.0' "$C"` | Round 2 names the node versions behind each digest as RESEARCH.md resolved them (AC2) |
| A5 | AC1 | `grep -qiE 'safe to merge\|needs review\|needs configuration' "$C"` | the recommendation is stated explicitly, in the cf-207 vocabulary (AC1) |
| A6 | AC3 | `grep -q 'docker.io/library/node' "$C"` | the rule-exists half of the rule-coverage finding is reported (AC3) |
| A7 | AC2 | `grep -q 'https://git\.spencerslab\.com/CuratedForest/SpencersLab/pulls/3' "$C"` | the comment names the PR it is about (AC2 context; the posted comment must be self-identifying) |
| A8 | AC3 | `grep -q '44\.181\.5' "$C"` | mechanics claims name the Renovate version they were verified against (chunk task; plan Risks: version skew) |
| A9 | AC3 | `grep -qi 'C02' "$C"` | the comment says the rule extension ships in this branch — the finding is NOT reported as "policy satisfied, no change" (AC3) |

## B. Repo greps (plan Commands — must hold at C01 time)

| # | AC | Command | Expected |
|---|----|---------|----------|
| B1 | AC4 input | `grep -c '"docker.io/library/node"' renovate.json` | `1` — the node rule exists (the finding's "exists" half is true in the repo too) |
| B2 | AC5 | `grep -rn 28147155 containers/ tests/ services/` | hits ONLY `containers/renovate-mcp/Dockerfile:21` — single live pin, nothing in tests re-pins |
| B3 | AC5 | `git status --porcelain` | shows ONLY ticket-folder paths (`$TF/…`); nothing else uncommitted |
| B4 | AC5 | `git diff --name-only main...HEAD` | every path is under `$TF/` or is `renovate.json` (C02's commit rides the same branch) — zero edits outside those |

## C. Reviewer checklist — not greppable; review judges each against the AC text

- [ ] AC1 — self-contained: a PR reviewer can act without opening `RESEARCH.md`; every load-bearing
      fact from the two rounds is IN the comment.
- [ ] AC2 — digest-vs-version framing correct: no version-bump narrative (cf-224 prior art is
      version-framed; this PR is digest-only); both digests resolved to node 26.12.1 / 26.15.0.
- [ ] AC3 — the rule-coverage finding reads as MEASURED: rule exists, does NOT match the bare `node`
      packageName (test_package_rules evidence, 44.181.5), extension ships in this branch via C02 —
      never "policy satisfied, no change".
- [ ] Q4 shape — decision-first: recommendation + risk line at top, round detail and sources below;
      no restated-research bloat (comment-slop discipline).
- [ ] Forgejo-postable: Markdown only, no attachments, no HTML Forgejo would strip (chunk dev note).
- [ ] No overclaim beyond RESEARCH.md's resolved facts (plan Risks: fidelity is the quality bar).

## D. Baseline state at test-write time (2026-12-16)

- A1–A9 red: `$C` does not exist yet — expected; the artifact is C01 dev's output.
- B1 pass (rule at `renovate.json:600-606`), B2 pass (single Dockerfile pin), B3 pass (worktree
  clean apart from the ticket folder), B4 pass at test-write time (branch had no commits beyond main).