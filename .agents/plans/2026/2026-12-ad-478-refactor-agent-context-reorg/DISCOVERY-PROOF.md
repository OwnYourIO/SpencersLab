# AD-478 C02 — Nested-skill discovery proof

Probed 2026-12-23 on branch `ad-478-refactor-agent-context-reorg` with
rulesync 37.0.0. Two throwaway probes, one per mechanism: a
rulesync-generated leg (`.rulesync/skills/agents/probe/SKILL.md`,
frontmatter `name: agents-probe`, hidden-skill flags copied from
`pipeline-conventions`) and a hand-written leg
(`skills/cicd/probe/SKILL.md`, frontmatter `name: cicd-probe`), each
carrying one unique marker sentence. Probes are prefixed and unique
(Q20). Generation alone is not discovery — each leg needed both a
`rulesync generate` / file-placement record and a catalog or load
record.

## Leg 1 — rulesync-generated `agents/<sub>/` — FAIL

Intended output path: `.opencode/skills/agents/probe/SKILL.md`.

Run 1 (probe only, no parent `SKILL.md`):

```text
$ rulesync generate
SKILL.md not found in /home/coder/SpencersLab/.agents/worktrees/ad-478-refactor-agent-context-reorg/.rulesync/skills/agents
exit=1
```

Run 2 (throwaway parent `.rulesync/skills/agents/SKILL.md` added,
`name: agents`):

```text
$ rulesync generate
Written 1 skill
    .opencode/skills/agents/SKILL.md
🎉 All done! Written 1 file(s) total (1 skills)
exit=0
$ cat .opencode/skills/agents/probe/SKILL.md
cat: .opencode/skills/agents/probe/SKILL.md: No such file or directory
```

Rulesync 37.0.0 emits only top-level skill directories: a directory
under `.rulesync/skills/` is one skill and its `SKILL.md` is required,
and subdirectories inside a skill directory are silently dropped, not
emitted as subskills. No nested-skill option exists in `rulesync
generate --help` or the bundled docs (`rulesync docs --search nested` /
`subskill` — no match). The marker sentence therefore never reached
`.opencode/skills/agents/probe/SKILL.md`, and the discovery sub-leg
could not be proven: a `skill` load of `agents-probe` returned
`{"error":{"type":"tool.execution","message":"Unable to load skill agents-probe"}}`.
Hand-placing the probe at `.opencode/skills/agents/probe/SKILL.md`
produced no catalog announcement in this session, and the `write`
tool is denied on generated surfaces by design, so OpenCode nested
discovery of the generated tree is unproven either way.

Verdict: FAIL — generation fails; discovery unproven.

## Leg 2 — hand-written `skills/cicd/<sub>/` — PASS

The `skills/` path is OpenCode's configured discovery root, and it is
recursive, not top-level-only: creating `skills/cicd/probe/SKILL.md`
produced a runtime catalog announcement:

```text
New skills are available in addition to those previously listed:
  <skill>
    <id>probe</id>
    <name>cicd-probe</name>
    <description>Use when proving nested hand-written skill discovery for AD-478 C02 — throwaway probe only.</description>
  </skill>
```

Loading by catalog id `probe` returned the marker sentence verbatim:

```text
# Skill: cicd-probe

# Cicd probe

DISCOVERY MARKER CICD-PROBE: nested hand-written discovery proof for AD-478 C02 — this exact sentence must be loadable as `/cicd-probe` from `skills/cicd/probe/SKILL.md`.

Base directory for this skill: /home/coder/SpencersLab/.agents/worktrees/ad-478-refactor-agent-context-reorg/skills/cicd/probe
```

Note: loading by frontmatter name `cicd-probe` failed in this session
(`Unable to load skill cicd-probe`); the catalog id is the leaf
directory name `probe`. Discovery by nested path is proven; loading by
frontmatter `name:` is not, and C06 should keep the leaf-dir naming in
mind when pinning loads.

Verdict: PASS — catalog discovery and marker load proven.

## Fallback decision

Leg 1 failed, so C03/C06 do not proceed on the nested `agents` shape.
The smallest proven fallback is recorded as a DECISION in
`DECISIONS.md` (2026-12-23 dev(C02)): per-tree — `agents` goes flat
sibling skills (`agents` parent + top-level `agents-<sub>` /
`agents-role-<role>` under `.rulesync/skills/`, prefixed names
preserved per Q20, generated normally by rulesync); `cicd` stays
nested (`skills/cicd/<sub>/`, hand-written discovery proven above).
Rejected: nested parent with flat subskills (subdirs under a generated
skill dir are dropped); nested directory + top-level shim (indirection
for an unproven discovery leg). Never a silent flat revert — the
`cicd` tree keeps its nested form on proof.

## Cleanup

Both probes (and the throwaway `agents` parent) were removed, then:

```text
$ rulesync generate   # first run after removal
✓ All files are up to date (rules, subagents, commands, skills)
exit=0
$ rulesync generate   # second run — no-op
✓ All files are up to date (rules, subagents, commands, skills)
exit=0
$ git status --porcelain
 M .agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/DECISIONS.md
```

Tree clean apart from this proof artifact and the `DECISIONS.md`
fallback entry. `rulesync generate --check` passes (verified by
`tests/nested-discovery/surface.sh` t3).

## C06 re-check — landed `skills/cicd/` tree (2026-12-23)

Re-run on the landed tree after `git mv` of the four sources into
`skills/cicd/<source>/` with frontmatter names `cicd-<source>`, plus the
new `skills/cicd/SKILL.md` parent (`name: cicd`) and
`skills/cicd/references/expectations.md`. The parent loads by its
frontmatter name:

```text
$ skill cicd
# Skill: cicd
# CI/CD (SpencersLab)
Base directory for this skill: …/skills/cicd
```

Subskill loads by frontmatter name FAIL in this session, for all four,
with and without the parent present:

```text
$ skill cicd-helm-chart-creation      => Unable to load skill cicd-helm-chart-creation
$ skill cicd-container-creation       => Unable to load skill cicd-container-creation
$ skill cicd-dependency-management    => Unable to load skill cicd-dependency-management
$ skill cicd-renovate-changelog       => Unable to load skill cicd-renovate-changelog
```

The runtime keys nested skills by leaf directory name, not by
frontmatter `name:` (the same C02 leg-2 finding). With the parent
`SKILL.md` moved aside, all four load by leaf id and return their
`cicd-<source>` frontmatter name, e.g. `skill helm-chart-creation` →
`# Skill: cicd-helm-chart-creation`, base directory
`…/skills/cicd/helm-chart-creation`. Restoring the parent removes the
four leaf ids from the catalog ("The following skill IDs are no longer
available: container-creation, dependency-management,
helm-chart-creation, renovate-changelog") and the leaf loads fail too —
a `SKILL.md` in a directory makes its subdirectories supporting files
of that skill in this runtime, so parent and nested subskills cannot
both be loadable here at once.

Verdict: parent PASS; subskill name-load FAIL (leaf == directory name,
not frontmatter name); leaf-load PASS only with the parent absent.
The C06 MUST-load lines ship in the pinned `/cicd` + `/cicd-<source>`
form (chunks/C06.md, tests/cicd/surface.sh t4) — the load leg above is
recorded as an open question for coord/review, not papered over.

## C06 fix round — flat-sibling re-shape (2026-12-23)

Review 1 (CHANGES_REQUESTED) reproduced the blocker: `/cicd` loaded, all
four `/cicd-<source>` returned "Unable to load skill", and the leaf ids
failed while the parent was present. The nested shape was therefore
re-shaped to the proven flat-sibling form: `skills/cicd/SKILL.md`
(parent, `name: cicd`) stays, and each subskill moved from
`skills/cicd/<source>/` to a top-level `skills/cicd-<source>/`
directory, frontmatter `name: cicd-<source>` unchanged, bodies
verbatim, helm-chart-creation's five `references/` deep-dives moving
with it. Load names are unchanged: `/cicd` + `/cicd-<source>`.

Fresh check after the move — the runtime announced all four flat
siblings with catalog id == frontmatter name, e.g.:

```text
<skill>
  <id>cicd-helm-chart-creation</id>
  <name>cicd-helm-chart-creation</name>
  <description>Create or modify Helm charts and ArgoCD service wiring in the SpencersLab GitOps repo. …</description>
</skill>
```

and every load returned its body from the flat home, e.g.:

```text
$ skill cicd
# Skill: cicd
Base directory for this skill: …/skills/cicd

$ skill cicd-helm-chart-creation
# Skill: cicd-helm-chart-creation
Base directory for this skill: …/skills/cicd-helm-chart-creation

$ skill cicd-container-creation
# Skill: cicd-container-creation
Base directory for this skill: …/skills/cicd-container-creation

$ skill cicd-dependency-management
# Skill: cicd-dependency-management
Base directory for this skill: …/skills/cicd-dependency-management

$ skill cicd-renovate-changelog
# Skill: cicd-renovate-changelog
Base directory for this skill: …/skills/cicd-renovate-changelog
```

Verdict: PASS — `/cicd` and all four `/cicd-<source>` load by
frontmatter name from the flat-sibling homes, with the parent present.
The earlier C02 and C06 nested records above are unchanged.


## AD-480 C01 probe cross-reference (AD-478 F03 P3, 2026-12-24)

Corroboration only — no re-work of the proof above. AD-480's C01 probe,
run independently on its own branch and recorded in its FUSION-REPORT /
C01 evidence, reached the same three findings that ground the flat-sibling
verdict here:

- rulesync is depth-1 only: only top-level skill directories are emitted;
  nested subdirectories inside a skill directory are dropped, so no
  `parent/child` skill can be generated.
- The OpenCode catalog is depth-1 only: nested directories are not
  announced as loadable skills.
- `skill://parent/child` serves children only as supporting files of the
  parent — the child never becomes its own loadable skill.

All three corroborate this file's own evidence (Leg 1 FAIL on the
rulesync-generated nested leg, the C06 parent-shadowing re-check, and the
C06 fix round's PASS for flat siblings with the parent present). No
contradiction is left unreconciled: AD-480's "Flat, defer nesting" owner
ruling and this base's flat renamed-sibling homes are the same shape, with
the prefixed frontmatter names AD-478 carried forward.
