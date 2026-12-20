---
name: pipeline-model-map
description: "Board-side Model Map routing semantics for board runs — Model Map sets the per-class DEFAULT for the whole run, a populated Model: <role> cell overrides that role's default, the Fast expansion, and blank/unset stays an answer. Documents board-side semantics ONLY; pipeline-models stays the resolution/alias authority (cited, never restated). MUST-loaded by the board-coord variants and the scheduled reconciler; never auto-selected."
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Board-side Model Map routing semantics (AD-378)

This skill carries the BOARD-SIDE field semantics of the AI-Dev board's model-routing inputs for board runs. It holds no resolution law of its own: `pipeline-models` is the resolution/alias authority — the alias table, the discovery-first procedure and the launch rules — and every word named here resolves through it. Cite it, never restate.

## The semantics, stated once

- `Model Map` sets the per-class DEFAULT for the whole run: its word picks the run-wide lane mapping every role starts from.
- A populated `Model: <role>` cell OVERRIDES that role's default — the configured field wins for that role.
- Fast expansion: `Fast` reads as Easy for coord/explore/research/test/code/review-chunk/deploy, and as Default for plan and review-full (owner ruling Q2, AD-377 C02). The collapse table that owns this law is `pipeline-models`' Model Map section; this sentence is its board-side reading, never a second table.
- blank/unset stays an answer: no preference, never a gap — an unset routing input routes nothing and the run inherits under `pipeline-models`' launch rules.

## Authority — cited, never restated

- Resolution of any field word to a route lives in `pipeline-models`' Board routing dropdowns section — that section is the single authority for what a winning input resolves to; this skill owns only the semantics above.
- The both-fields-carry-words collision mechanics (which field wins the lane, and how a tier word rides) live in `pipeline-models`' "When the two fields carry words at once" paragraph — cite it, never restate it.
- `Skip` routing nothing, and the field names and option lists themselves (DATA in `scripts/provision-board.py`'s `CUSTOM_FIELD_SPEC`) — `pipeline-models` and the provision engine own them; cite, never duplicate.