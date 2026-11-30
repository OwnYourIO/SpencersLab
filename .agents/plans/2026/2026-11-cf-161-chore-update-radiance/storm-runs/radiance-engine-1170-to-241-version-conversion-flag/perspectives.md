# Perspectives — cf-161 radiance 1.17.0 → 2.x version conversion

Derived from the ticket's five asks; each lens has a distinct stake.

1. **P1 — Release historian.** Lens: what actually shipped, when, and what the
   release notes say. Stake: the owner's "2.3" belief vs the registry reality;
   changelog deltas 1.17.0 → 2.3.x → 2.4.x are evidence, not memory.
2. **P2 — Config-vocabulary archaeologist.** Lens: the CLI-flag surface of 1.17
   vs the config-key surface of 2.x. Stake: the chart's boot law ("each flag
   exactly once") makes every rename/removal a boot-time refusal; needs a
   flag→status→evidence table.
3. **P3 — KV-cache quantisation engineer.** Lens: what KV dtypes each version
   actually accepts, and their precision/memory/throughput profiles. Stake:
   the card's "current KV vs new smaller KV" pair must map onto formats that
   exist in the target version, not the 1.x ones.
4. **P4 — AMD driver/ISA hardware engineer.** Lens: the W7900's ISA target, PCI
   ids, ROCm support status, and radiance's RDNA3 kernel coverage. Stake: the
   repo's GPU pool is created by an exact (device,revision) amdgpu.ids row — a
   wrong pair means Pending-forever by the chart's minimality law.
5. **P5 — GitOps conversion operator.** Lens: what in `charts/radiance` +
   `services/gpu/prod` breaks on the bump. Stake: the digest ledger D2 law,
   the pack-fetch law, receipt gates, peers contract, and the stale Renovate
   branch — the plan must not ship a bump that boots nothing.
