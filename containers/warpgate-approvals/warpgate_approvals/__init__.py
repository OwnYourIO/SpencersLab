"""Approval service for the AD-252 Warpgate per-command gate.

The contract this package implements is the runbook's Phase 5 table (card AD-252,
`CARD.yaml`): four endpoints plus `/health`, in-memory pending state, fail-closed in
every path. Read `README.md` before changing anything here — the env roster, the
route table and the token rules are the deployed contract (C08 renders the chart
from the same roster, C05's wrapper polls these statuses).
"""

__all__ = ["__version__"]

__version__ = "0.1.0"
