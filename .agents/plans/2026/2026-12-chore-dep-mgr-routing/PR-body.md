Tests-first pin for AD-347: amend the AD-296 C12 "coord launches agent-dep-mgr ONLY on request" posture to DEFAULT routing of dependency-management (renovate) work to `agent-dep-mgr`, visibly naming AD-296 C12 (prior) + AD-347 (amendment), with the nightly-walk exclusion surviving. This PR carries the Test Writing session's contract pin `tests/agent-dep-mgr/ad-347-routing-posture.sh` (G1-G5); the implementation (sources + `rulesync generate`) lands in the dev round. CI reds on the pin legs are EXPECTED-RED until dev lands C01.

Card: [AD-347](https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/kyi9PD6otg5tWjjWR) · coord session: [ses_d735fb3caffe](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d735fb3caffeQcak8g2cu7Co6u)

## Open questions
- [ ] Q1 (card ask (b)): Does the fix need a Stage-map/coord-loop dep-mgr routing leg (a new stage)? — why: planning judged the coord routing-duty amendment sufficient (D2)
  - [ ] new stage
  - [x] amend coord routing duty only (taken best guess — D2: default loop already carries dep-mgr-lane exception surfaces; new stage is a boards-owned redesign the Easy card forbids)
- [ ] Q2 (scope): Does the nightly scheduled walk stay excluded from the amendment? — why: folding it in would contradict the AD-296 C12 scheduled-run architecture
  - [x] excluded (taken best guess — D3: nightly walk remains the scheduled run's; only coord-ROUTED dep work changes)
  - [ ] folded in
- [ ] Q3 (scope): Should the fleet-table "For" cells also name the default route? — why: the cells describe purpose and stay accurate
  - [ ] reword cells
  - [x] leave unchanged (taken best guess — D4: rewording is cosmetic gold-plating)
- [ ] Q4 (wording): Add an explicit "never route dep work to planner" deny sentence? — why: EXPLORE §5 grounded zero dep→planner routing text anywhere
  - [ ] add deny
  - [x] rely on default-routing wording (taken best guess — D5: a deny would legislate against a non-existent route)

## Friction
- none recorded at test-write

wekan-card: AD-347 · ad-347-chore-dep-mgr-routing · card=kyi9PD6otg5tWjjWR · https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/kyi9PD6otg5tWjjWR