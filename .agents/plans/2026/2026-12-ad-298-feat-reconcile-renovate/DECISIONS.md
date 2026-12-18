# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Source of truth for the duty text is `.rulesync/skills/boards/SKILL.md`; the generated mirror rides the same commit (rulesync same-commit law).

## Decisions
- 2026-12-18 plan: the duty rides the boards skill's Reconcile section, NOT the loop file — rejected: editing `.agents/loops/card-reconcile.md` body (rotates the owner-owned loopFingerprint; the loop's tick text already delegates to "the boards skill's Reconcile section", verified — the duty rides cleanly, no loop edit needed).
- 2026-12-18 plan: detection keyed on `head.ref.startsWith("renovate/")` with `user.login` corroboration — rejected: labels (`dependencies` label measured absent from every live PR row) and title-prefix (grouped PRs vary); rejected: author alone (identity-based, moves with the PAT account).
- 2026-12-18 plan: sweep is the reconciler's own typed `readonly-forgejo` read — rejected: card-runner plugin precompute (new plugin machinery; the within-grant read needs none).
- 2026-12-18 plan: one chunk (C01) — rejected: splitting test/dev — single subsystem, source + mirror must land in one commit.
- 2026-12-18 plan: created cards carry no `parent_id`, no lineage edge, no labels — origin is a PR, not a card; the follow-up lineage pair exists because a follow-up has a parent card; owner waiver stands for the edge interlock (launch brief OWNER OVERRIDE).
- 2026-12-18 plan: cadence = per tick — hourly suffices (renovate PRs arrive in one daily 06:17 UTC pass) and needs no cadence counter; the report-named truncation + five-creation cap bound the worst burst.
- 2026-12-18 plan: tracked-check ships the text-scan degrade now, `PRs`-field shape named alongside — rejected: blocking on the AD-296 C04 owner apply (stalls the ticket on an owner leg).
- 2026-12-18 plan: plan-approval pause call recorded — HITL blank defaults: `Deployment` checked (always), `Planning` UNCHECKED (the four-or-more containers/charts/services threshold; this ticket touches zero).

- 2026-12-18 plan (rework, user answers): Q3 deviation taken — the dependency-manager contract alignment RIDES THIS TICKET as C02 (user: ALIGN HERE), superseding the deferral above; shaped as a SECOND chunk, not a widened C01 — rejected: widening C01 (two subsystems — boards Reconcile prose vs dependency contract — disjoint generated mirrors; separate chunks keep review blast radius clean); the two are independent, run in id order.
- 2026-12-18 plan (rework): C02 scope = `pipeline-role-dependency` SKILL.md walk text + `agent-dependency-manager.md` body/description prose only — rejected: editing `.agents/loops/renovate-followup.md` (loop file, byte-frozen owner-owned surface) and any permission-block or permission-matrix change (no grant change rides Q3; A24 census grades the block).
- 2026-12-18 plan (rework): Q2 confirmed coord pickup, no gating label — the earlier "card body routes the work" guess stands as the shipped shape.
- 2026-12-18 plan (rework): HITL pause RE-JUDGED after the Q3 widening — still not LARGE (zero containers/charts/services; the widening is two doctrine sources + their mirrors) — `Planning` stays unchecked, `Deployment` checked (blank default). plan_status left `draft`: the coord records the no-pause call and sets `approved`; the plan session never approves on the user's behalf.

## Deferred
- (none — the AD-297 §C alignment deferral was superseded by the user's Q3 answer on 2026-12-18; it rides C02)

- 2026-12-18 coord: HITL no-pause call recorded — HITL blank default judged from the approved plan: zero containers/charts/services touched (blast radius far under the four-or-more threshold), so `Planning` stays an unchecked stop point and the plan-approval pause does NOT fire; `plan_status` flipped to `approved` on that call. Batched round (Q1-Q5) fully answered by the user; QUESTIONS.md carries the resolution.