# litellm

LiteLLM front for the gpu cluster, served at `ai-router.spencerslab.com`
(the `gpu-ai` provider).

## Fast / Smart tiers

`Fast` and `Smart` are client-addressable `model_list` groups. Call them
directly as `gpu-ai/Fast` or `gpu-ai/Smart`; `route:*` names remain the
role surface, and callers never write served ids.

Backend bytes live on the `Fast` row (`&leg-fast`) and on the
`lane:glimmer-q8-tp2-1m` lane row (`&leg-smart-live`); the `Smart` row
duplicates that anchor literally. The 77 `route:*` rows and the vision
row merge those anchors, so a backend swap edits the defining row and
flows to every route and to vision, with no runtime hop.

- Fast: `lane:swift-tp1-1m` — 1M served.
- Smart: `lane:glimmer-q8-tp2-1m` (glimmer-q8, i8) — 1048576 served; the
  declared 1M is real, so overlong Smart requests have the full window.
  Dated 2026-12-22 (AD-437 round 6 follow-up): the former
  `lane:flash-tp2-524k` seam — declared 1M, serving 524288, with
  overlong Smart requests dying at the backend — is gone.

Pick Fast for speed and full 1M context; pick Smart for depth. Heavy is
deferred: when it lands it is a third tier row, not a rename.
