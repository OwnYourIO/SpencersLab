---
name: plugin-lanes-ts
description: >-
  The repo's TypeScript contract for the type-stripped surfaces
  (.opencode/plugin/** and tests/opencode/**): the erasable-syntax hard-error
  list, the .ts-extension law, the type-keyword law, node: prefixes, the pinned
  tsc gate (never bare npx tsc), the node --test runner boundary, and the
  existing gates this gate does not replace. Load before writing or editing
  plugin-lane TypeScript, and together with typescript-strict when repairing
  type errors.
---
# Plugin-lanes TS contract

This repo's TypeScript surfaces — `.opencode/plugin/**/*.ts` and
`tests/opencode/**/*.test.ts` — run on Node v26 type-stripping, which strips
types with zero type-checking. The pinned `tsc` gate below is the only type
check; `node --test` is the runner, and types never run. The runtime suite
(`node --test tests/opencode/*.test.ts`) is the behavior floor: a gate pass
must never change it, and a gate failure is a type defect, not a runtime one.

## Erasable-syntax-only (hard errors)

`erasableSyntaxOnly` is on, mirroring Node's type-stripping contract. These
are hard errors in every plugin-lane file:

- `enum` (use const objects + union types)
- runtime `namespace` (use modules)
- parameter properties (constructor `public`/`private`/`protected` shorthand)
- the `import = <name>` alias form (use `import` statements)
- decorators

## Import laws

- `.ts` extensions are mandatory in local imports
  (`allowImportingTsExtensions`): `import { x } from "../other/index.ts"`.
- The `type` keyword is mandatory for type-only imports
  (`verbatimModuleSyntax`): `import type { T } from "..."` — a type-only
  import written as a value import survives into the runtime and breaks the
  strip.
- `node:` prefixes are mandatory on builtins (`node:fs`, `node:crypto`,
  `node:test`, ...).

## The gate

`tsconfig.opencode.json` (repo root, hand-written, Node-shaped: `noEmit`,
`module` `nodenext` + `target` `esnext`, `allowImportingTsExtensions`,
`erasableSyntaxOnly`, `verbatimModuleSyntax`, `strict`, `types: ["node"]`)
type-checks exactly the type-stripped surfaces, nothing else. The two
vocabularies never overlap: `nodenext` is a `module` value only, and
`target` takes `es5`/`es6`…`es2025`/`esnext` — a `target: "nodenext"` is
TS6046 on every published major (measured on 7.0.2 and 5.9.3). Never
re-introduce `nodenext` into `target`. Precondition: `npm ci` first
(restore from the committed root `package.json` + `package-lock.json`) —
a fresh tree without `node_modules` makes the pinned command alone
report `TS2688` (missing type definition for 'node'), which is a
missing-precondition artifact, not a code defect. Run it pinned:

`npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json`

The pins are the contract (frozen by the C20 R-11 probe; `typescript@7.0.2`
is the latest stable of the native-port 7 line, `@types/node@26.6.6` is its
aligned types package). Never run a bare `npx tsc`: the deprecated 2.0.4 stub
package on npm resolves it and checks nothing.

## Baseline-first law

Establish the baseline before changing anything, and do not add opt-outs to
get green: no `strict: false`, no new `exclude`, no narrower `include`, no
suppressed config. `@ts-expect-error` is preferred over `@ts-ignore` (it fails
if the error goes away) and needs a recorded reason. Load `typescript-strict`
for the full repair loop.

## npm posture (probe-forced)

The planned zero-dep npx-ephemeral shape did not survive the R-11 probe:
`@types/node` in the npx cache is invisible to `tsc`'s `typeRoots` walk
(measured, `TS2688`). The forced shape is the repo's first npm surface: a
`devDependencies`-only root `package.json` (typescript + @types/node only —
no runtime dependency surface), a committed lockfile (the vendored skill's
`npm ci` restore leg), and `node_modules/` gitignored (npx on npm 11.17.0
measured NOT to materialize `node_modules/` in cwd; the ignore line is the
safety net for other npm versions). The ESM declaration is scoped (owner
ruling 2026-11-24): the root `package.json` carries NO `type` field, so root
`.js` stays CommonJS-by-default — a shebang'd vendored CLI
(`.agents/skills/writing-skills/render-graphs.js`) must not break — and
minimal `package.json` files inside `.opencode/plugin/` and
`tests/opencode/` carry `"type": "module"` for their subtrees. `module:
nodenext` reads the NEAREST package.json per file, so the ESM interpretation
comes from the scoped files, matching how Node's module syntax detection
runs the type-stripped surface.

## What this gate does not replace

The tsc gate adds a type check only. It does not replace `aislop-gate`
(auto findings on edits), `aislop ci --changes` (the CI floor: score >= 80 +
zero error-severity on touched files), or `comment-slop` (the comment
discipline). All three keep running exactly as before.
