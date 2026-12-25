// C13 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// card-runner FORGE-AWARENESS leg — the card↔PR join (RESEARCH §4.3) as a
// plugin-direct credential-free REST read (§6.7: zero deps, fetch), a bounded
// ≤3-line delta forward on state transitions, and the ONE forge record slot
// (P7: the per-card store row, never STATE.json). ALL writes stay
// owner-gated (O4): this leg is read-only everywhere — no PAT is minted, no
// writer exists, both forges serve this repo publicly (R5 F1.3).
//
// Honest-limit posture (C13 Notes): this ticket's own run pushes NOTHING
// (Deployment unchecked) — the forge leg's first live exercise is a future
// -pr run; the tests + config + degrade laws are the whole proof here. The
// evidence stays research-grade [live-forge] until the owner's C19 probe leg
// (O6): nothing in this suite or its pins presents the lookup as pod-proved.
//
// R5 F4.2 six-point bound: forge polling is per-card-per-tick bounded — ONE
// lookup per card per tick, kept OUT of the tick's board reads.
//
// Run from the repo root: node --test tests/opencode/card-runner-forge.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, NO
// live forge calls in tests — the injected fetch below is the only network
// collaborator; the store legs run against real tmp dirs).
//
// Red before C13: the card-runner forge leg does not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/
// index.ts — the C03 core + C04 hook surface + C08 question leg + C10
// clearQuestionRecord + C12 detection leg are additive; C13 adds the forge
// leg):
//   lookupForgePr(env, slug, base?) -> Promise<{state, ...}> — the
//     zero-write branch→PR lookup (R5's research-grade [live-forge] probe):
//     GET <forge.baseUrl>/api/v1/repos/<forge.owner>/<forge.repo>/pulls/
//     <base>/<head> with head = the slug (the branch law — the branch name
//     IS the slug; re-picks <slug>-1 are distinct branches → distinct
//     lookups, correct by construction) and base = the forge default branch
//     (this repo: "main"; the optional third arg overrides). NO
//     /pulls/{index}/pull (does not exist at this tag — 404s deceptively).
//     CREDENTIAL-FREE (O4 RULED 2026-11-23): the fetch attaches NO
//     Authorization header and the module reads no FORGEJO_* env (the scope
//     trap is recorded for a future writer ticket: on a public repo a
//     wrongly-scoped token fails where no token succeeds). Answer states:
//     landed (merged_at set) | pending (open PR) | none (404/empty — no PR
//     for this branch) | unknown (ANY failure → {state:"unknown", reason}
//     RECORDED, never a stall — the R5 bound). The repo-wide
//     GET /repos/{o}/{r}/issues?state=all&type=pulls&since=<RFC3339> delta
//     is the OPTIONAL accelerator (at most one per tick; /pulls alone has
//     NO since — never build the naive variant).
//   Config (the C03 readConfig seam): forge.{enabled (default true),
//     baseUrl/owner/repo (default null — AD-478 C09: site facts supplied
//     by config only; O5 RULED 2026-11-23 that Forgejo prod IS the
//     canonical card-link surface and GitHub stays the main-mirror, but
//     the leg ships no host literal)} — a future flip is config-only,
//     no code change.
//     SPLIT-BRAIN TRAP (RESEARCH §4.4): agents-push-pr pushes the branch
//     to Forgejo prod but opens the PR with gh pr create on GitHub — the
//     KNOWN divergence, documented, NOT fixed by this chunk; the
//     reconciler's "did it land?" answer is trustworthy ONLY against the
//     canonical surface (GitHub-side PRs for agent branches answer none BY
//     DESIGN).
//   The ONE forge record slot (P7): the .pipeline/cards/<cardId>.json row
//     gains forge: {state, pr_number?, pr_url?, head_sha?, merged_sha?,
//     checked_at} — ONE record, plugin-owned, never STATE.json (two copies
//     recreate drift). TTL staleness: re-check at most once per tick; a
//     row whose checked_at is fresh within the tick window skips the
//     re-lookup (never per-prompt re-reads).
//   The bounded forward on TRANSITION only (none→pending, pending→landed,
//     *→unknown once): ≤3 lines (state + URL + sha — the R5 F4.2 bound),
//     <300 chars (inherited from C12), via the C12 forward machinery
//     (synthetic + delivery:"queue", idempotent id derived from
//     (cardId, "forge", state, head_sha)); NEVER PR bodies/timelines/diffs;
//     never mirrored onto the board beyond the run's existing
//     summary-comment line. No-op-ended/gone sessions: persist undelivered
//     (the C07 delivery table).
//   env extension over the C12 makeEnv shape: fetch — the injected
//     zero-dep transport (the capability surface; absent fetch degrades,
//     never fails).

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

// cf-140 C21 re-scope (2026-11-26, pre-move): the plugin is being split
// into a module set under .opencode/plugin/card-runner/ (the C21 probe
// proved plugin discovery is dir-index-only — a nested .ts is never a
// plugin entry, so the split is safe). The claims below are about the
// plugin as a whole, so the read is the concatenation of every .ts in
// the directory (sorted, newline-joined). Pre-move the set is {index.ts}
// — byte-identical to the old single-file read; post-move it covers every
// leg module without a re-pin. Only the read's scope changed; every
// assertion is verbatim (change SCOPE, never the CLAIM).
function pluginSource(): string {
  const dir = ".opencode/plugin/card-runner";
  return readdirSync(dir)
    .filter((f: string) => f.endsWith(".ts"))
    .sort()
    .map((f: string) => readFileSync(path.join(dir, f), "utf8"))
    .join("\n");
}

const mod = plugin as Record<string, any>;

function seam(name: string): (...args: any[]) => any {
  const fn = typeof mod[name] === "function" ? mod[name] : mod.default?.[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/card-runner/index.ts)`,
    );
  }
  return fn;
}

async function makeEnv(overrides: Record<string, any> = {}) {
  const real = {
    mkdir: fs.mkdir,
    writeFile: fs.writeFile,
    rename: fs.rename,
    rm: fs.rm,
    readdir: fs.readdir,
    stat: fs.stat,
    readFile: fs.readFile,
    appendFile: fs.appendFile,
  };
  let now = Date.parse("2026-11-24T12:00:00Z");
  const logLines: string[] = [];
  const runtimeDir = overrides.runtimeDir ?? (await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-forge-")));
  const env: Record<string, any> = {
    runtimeDir,
    fs: { ...real, ...overrides.fs },
    now: () => now,
    log: (msg: string) => {
      logLines.push(String(msg));
    },
    eventsPath: path.join(runtimeDir, ".pipeline", "events.log"),
    locksDir: path.join(runtimeDir, ".pipeline", "locks"),
    // V1 piece 1 (C13 review, the three-way runState law): NO getSession key
    // unless an override supplies one — a default `async () => undefined` is
    // "lookup ran, found nothing" (the GONE world that kills every forge
    // forward), not the "lookup absent" (unknown) world the arms run in.
    // Mirrors the detect file's re-pin; the world lives in the env.
    ...(overrides.getSession ? { getSession: overrides.getSession } : {}),
    mcp: overrides.mcp,
    // AD-478 C09: readConfig defaults are null now, so the harness injects
    // the canonical forge config unless a test passes its own config (the
    // null-default arm passes config: {} explicitly to exercise the nulls).
    config: overrides.config ?? { forge: { baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" } },
    fetch: overrides.fetch,
  };
  return {
    env,
    setNow: (n: number) => {
      now = n;
    },
    logLines,
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
}

function fakeTickCtx(over: Record<string, any> = {}) {
  const forwards: Array<{ message: string; opts: any }> = [];
  const ctx: Record<string, any> = {
    ...over,
    session: {
      // V1 piece 2 (the B1 contract): the host calls synthetic with ONE object
      // ({sessionID, text, delivery, id}); capturing the retired two-argument
      // shape made the fake more permissive than the host — the forward
      // landed as "[object Object]" with an empty opts, and the shape/
      // idempotent-id asserts could not see the real call.
      synthetic: (input: any = {}) => {
        forwards.push({ message: String(input?.text ?? ""), opts: { delivery: input?.delivery, id: input?.id, sessionID: input?.sessionID } });
      },
    },
    log: (m: string) => {
      (ctx.__logs ??= []).push(String(m));
    },
  };
  return { ctx, forwards };
}

// The injected fetch (the ONLY network collaborator — no live forge calls):
// captures every call, hands back the scripted response, and lets a test
// assert the credential-free + URL + once-per-tick laws on the calls.
function forgeFetch(responder: (url: string, init: any) => Promise<any> | any = async () => ({ ok: true, status: 200, json: async () => null })) {
  const calls: Array<{ url: string; init: any }> = [];
  const f = async (url: string, init: any = {}) => {
    calls.push({ url: String(url), init });
    return responder(String(url), init);
  };
  f.calls = () => calls;
  f.prCalls = () => calls.filter((c) => /\/pulls\//.test(c.url));
  f.accelCalls = () => calls.filter((c) => /\/issues\?/.test(c.url) && c.url.includes("type=pulls"));
  return f;
}

const card = (over: Record<string, any> = {}): any => ({
  _id: "card-1",
  title: "Title",
  description: "desc",
  listId: "list-1",
  swimlaneId: "lane-1",
  checklists: [{ title: "Checklist", items: [{ title: "item", finished: false }] }],
  customFields: [
    { name: "slug", value: "cf-140" },
    { name: "Priority", value: 3 },
  ],
  labelIds: ["lb-b", "lb-a"],
  archived: false,
  comments: [{ _id: "cm-1" }, { _id: "cm-2" }],
  parentId: null,
  dependencies: [{ targetId: "card-2", type: "blocks" }],
  modifiedAt: "2026-11-24T10:00:00Z",
  dateLastActivity: "2026-11-24T10:00:00Z",
  sort: 1000,
  ...over,
});

function cardMcp(initial: any, over: Record<string, any> = {}) {
  let current = initial;
  const m: any = {
    getCardDetails: async (_b: string, _c: string) => current,
    setCard: (c: any) => {
      current = c;
    },
    ...over,
  };
  return m;
}

const tracked = () => [{ cardId: "AD-140", slug: "cf-140-feat-x", sessionID: "ses_1", planDir: "" }];

// A v12.99-ish PR answer fixture (the /pulls/<base>/<head> shape).
const prAnswer = (over: Record<string, any> = {}): any => ({
  state: "open",
  number: 7,
  url: "https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/7",
  merged_at: null,
  head: { sha: "sha-head-1" },
  title: "the pr title",
  body: "PR-BODY-MARKER must never reach a forward",
  ...over,
});

const FORGE_STATES = ["landed", "pending", "none", "unknown"];

// --- f1: the lookup URL construction (the zero-write branch→PR route) ------
describe("f1: the lookup URL — the /pulls/<base>/<head> route, head = the slug law (C13 AC1, R5 F4.2)", () => {
  it("an explicit forge config builds <baseUrl>/api/v1/repos/<owner>/<repo>/pulls/<base>/<slug> — and NEVER the /pulls/{index}/pull route (AD-478 C09: defaults are null, config supplies the host)", async () => {
    const o = await makeEnv({ config: { forge: { baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" } } });
    const f = forgeFetch(async () => ({ ok: true, status: 404, json: async () => null }));
    o.env.fetch = f;
    await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    const pr = f.prCalls();
    assert.equal(pr.length, 1, "exactly one PR lookup (per-card-per-tick bounded; this arm is the direct seam)");
    assert.equal(
      pr[0].url,
      "https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/pulls/main/cf-140-feat-x",
      "the explicit config (O5 RULED canonical surface, owner CuratedForest, repo SpencersLab, base = the forge default branch, head = the slug — the branch law)",
    );
    assert.ok(!/\/pulls\/\d+\/pull/.test(pr[0].url), "the /pulls/{index}/pull route does not exist at this tag (404s deceptively) — it must never be built");
    await o.cleanup();
  });
});

// --- f2: the state vocabulary — every failure arm is {state:"unknown", reason}
describe("f2: the state mapping — landed | pending | none | unknown, never a throw, never a stall (C13 AC2)", () => {
  it("merged_at set => landed; an open PR => pending", async () => {
    const o = await makeEnv();
    const f = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer({ merged_at: "2026-11-24T09:00:00Z", state: "closed" }) }));
    o.env.fetch = f;
    const landed = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(landed.state, "landed", "merged_at set => landed (the 'did it land?' answer)");
    const f2 = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer() }));
    o.env.fetch = f2;
    const pending = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(pending.state, "pending", "an open PR => pending");
    await o.cleanup();
  });
  it("404 and empty answers => none (no PR for this branch)", async () => {
    const o = await makeEnv();
    o.env.fetch = forgeFetch(async () => ({ ok: false, status: 404, json: async () => null }));
    assert.equal((await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main")).state, "none", "a 404 => none");
    o.env.fetch = forgeFetch(async () => ({ ok: true, status: 200, json: async () => null }));
    assert.equal((await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main")).state, "none", "an empty answer => none");
    await o.cleanup();
  });
  it("throw / non-200 / malformed => {state:'unknown', reason} — RECORDED, never a throw, never a stall (the R5 bound)", async () => {
    const o = await makeEnv();
    o.env.fetch = forgeFetch(async () => {
      throw new Error("fetch timeout");
    });
    const a = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(a.state, "unknown", "a thrown fetch => unknown");
    assert.ok(typeof a.reason === "string" && a.reason.length > 0, "the unknown answer carries its reason (RECORDED, never a stall)");
    o.env.fetch = forgeFetch(async () => ({ ok: false, status: 500, json: async () => null }));
    const b = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(b.state, "unknown", "a non-200 => unknown");
    assert.ok(typeof b.reason === "string" && b.reason.length > 0, "the non-200 carries its reason");
    o.env.fetch = forgeFetch(async () => ({ ok: true, status: 200, json: async () => "not-json" }));
    const c = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(c.state, "unknown", "a malformed body => unknown");
    assert.ok(typeof c.reason === "string" && c.reason.length > 0, "the malformed answer carries its reason");
    await o.cleanup();
  });
});

// --- f3: the credential-free pin (O4) ---------------------------------------
describe("f3: credential-free — NO Authorization header, no FORGEJO_* env read (C13 AC3, O4 RULED)", () => {
  it("the forge fetch attaches no Authorization header (negative pin on the injected call)", async () => {
    const o = await makeEnv();
    const f = forgeFetch(async () => ({ ok: true, status: 404, json: async () => null }));
    o.env.fetch = f;
    await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    for (const c of f.calls()) {
      const headers = (c.init?.headers ?? {}) as Record<string, any>;
      const keys = Object.keys(headers).map((k) => k.toLowerCase());
      assert.ok(!keys.includes("authorization"), `the forge fetch must attach NO Authorization header (O4: no PAT is minted, no writer exists) — found header ${keys}`);
    }
    await o.cleanup();
  });
  it("the module reads no FORGEJO_* env (the scope trap stays a comment for a future writer ticket, not a read)", () => {
    const src = pluginSource();
    assert.ok(!/env[^\n]{0,40}FORGEJO_/.test(src), "no FORGEJO_* env read anywhere in card-runner (O4 credential-free; the scope trap — a wrongly-scoped token fails where no token succeeds — is recorded for a future writer ticket, never read here)");
  });
});

// --- f4: the config flip (O5 canonical default, config-only re-point) ------
describe("f4: the config-defaults arm — the canonical default + a flip changes the target with zero code change (C13 AC4)", () => {
  it("a null forge default answers unknown with no fetch; an explicit config builds the canonical URL and a flip re-points it with zero code change (AD-478 C09)", async () => {
    const o0 = await makeEnv({ config: {} });
    const f0 = forgeFetch(async () => ({ ok: true, status: 404, json: async () => null }));
    o0.env.fetch = f0;
    const nullObs = await seam("lookupForgePr")(o0.env, "cf-140-feat-x", "main");
    assert.equal(nullObs.state, "unknown", "null forge defaults (no config) must answer unknown — the leg ships no guesses");
    assert.equal(f0.calls().length, 0, "no fetch may be attempted without a configured forge host");
    await o0.cleanup();
    const o = await makeEnv({ config: { forge: { baseUrl: "https://git.spencerslab.com", owner: "CuratedForest", repo: "SpencersLab" } } });
    const f = forgeFetch(async () => ({ ok: true, status: 404, json: async () => null }));
    o.env.fetch = f;
    await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.ok(f.prCalls()[0].url.startsWith("https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/pulls/"), "the explicit config is the O5-RULED canonical surface (https://git.spencerslab.com, CuratedForest/SpencersLab)");
    const o2 = await makeEnv({ config: { forge: { baseUrl: "https://forge.example.org", owner: "Other", repo: "Repo" } } });
    const f2 = forgeFetch(async () => ({ ok: true, status: 404, json: async () => null }));
    o2.env.fetch = f2;
    await seam("lookupForgePr")(o2.env, "cf-140-feat-x", "main");
    assert.equal(f2.prCalls()[0].url, "https://forge.example.org/api/v1/repos/Other/Repo/pulls/main/cf-140-feat-x", "a config flip re-points the lookup target with ZERO code change (a future GitHub→Forgejo flip is config-only)");
    await o.cleanup();
    await o2.cleanup();
  });
});

// --- f5: the ONE forge record slot (P7) + the TTL staleness ---------------
describe("f5: the forge record slot — the P7 shape in the store row + the checked_at TTL (C13 AC1, P7)", () => {
  async function tickWithRow(o: Awaited<ReturnType<typeof makeEnv>>, rowForge: any) {
    const rec = {
      cardId: "AD-140", slug: "cf-140-feat-x", sessionID: "ses_1",
      hash: "hash-a", projection: { title: "Title" }, lastHumanChangeAt: null,
      lastForwardedHash: null, forwardedIds: [], agentPublishedHashes: [],
      updatedAt: "2026-11-24T12:00:00Z",
      ...(rowForge !== undefined ? { forge: rowForge } : {}),
    };
    await seam("writeCardStore")(o.env, rec);
    const f = forgeFetch(async () => ({ ok: true, status: 404, json: async () => null }));
    o.env.fetch = f;
    o.env.mcp = cardMcp(card());
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    return { f, c, planDir };
  }
  it("a FRESH checked_at (within the tick window) skips the re-lookup; a stale one re-checks (at most once per tick)", async () => {
    const o = await makeEnv();
    o.setNow(Date.parse("2026-11-24T12:00:00Z"));
    const { f } = await tickWithRow(o, { state: "pending", checked_at: "2026-11-24T12:00:00Z" });
    assert.equal(f.prCalls().length, 0, "a fresh checked_at (this tick) must SKIP the re-lookup — never per-prompt re-reads (the TTL staleness law)");
    const o2 = await makeEnv();
    o2.setNow(Date.parse("2026-11-24T12:00:00Z"));
    const { f: f2 } = await tickWithRow(o2, { state: "pending", checked_at: "2026-11-24T09:00:00Z" });
    assert.equal(f2.prCalls().length, 1, "a stale checked_at (3h old) re-checks — at most once per tick");
    await o.cleanup();
    await o2.cleanup();
  });
  it("the slot lands in the store row with the P7 shape (state + checked_at, the optional pr_number/pr_url/head_sha/merged_sha)", async () => {
    const o = await makeEnv();
    o.setNow(Date.parse("2026-11-24T12:00:00Z"));
    const f = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer() }));
    o.env.fetch = f;
    o.env.mcp = cardMcp(card());
    const rec = {
      cardId: "AD-140", slug: "cf-140-feat-x", sessionID: "ses_1",
      hash: "hash-a", projection: { title: "Title" }, lastHumanChangeAt: null,
      lastForwardedHash: null, forwardedIds: [], agentPublishedHashes: [],
      updatedAt: "2026-11-24T12:00:00Z",
    };
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    const dir = path.join(o.env.runtimeDir, ".pipeline", "cards");
    const raw = JSON.parse(await o.env.fs.readFile(path.join(dir, "AD-140.json"), "utf8"));
    assert.ok(raw.forge, "the tick lands the forge record in the ONE plugin-owned slot (P7 — never STATE.json; two copies recreate drift)");
    assert.ok(FORGE_STATES.includes(raw.forge.state), `the slot's state ${raw.forge.state} is in the vocabulary`);
    assert.ok(typeof raw.forge.checked_at === "string" && Number.isFinite(Date.parse(raw.forge.checked_at)), "the slot carries checked_at (the TTL clock)");
    assert.equal(raw.forge.state, "pending", "an open PR answer lands as pending");
    await o.cleanup();
  });
});

// --- f6: the transition-only forward (≤3 lines, idempotent id, no bodies) --
describe("f6: the transition-only forward — ONCE per transition, ≤3 lines, the idempotent id, no body content (C13 AC5)", () => {
  async function forgeTick(o: Awaited<ReturnType<typeof makeEnv>>, c: ReturnType<typeof fakeTickCtx>, pr: any, planDir: string, hours = 0) {
    const f = forgeFetch(async () => ({ ok: true, status: 200, json: async () => pr }));
    o.env.fetch = f;
    o.env.mcp = cardMcp(card());
    o.setNow(Date.parse("2026-11-24T12:00:00Z") + hours * 3600000); // V1 piece 4: real ticks are hourly; the TTL window is one tick (the review's proof: at a frozen now the same-state tick and the transition tick demand opposite re-lookup behaviour at one instant — unsatisfiable by literal)
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    return f;
  }
  async function seedOnce(o: Awaited<ReturnType<typeof makeEnv>>) {
    // V1 piece 3: seed ONCE with the COMPUTED projection hash — a per-tick
    // reseed with a dummy hash erases the dedup slot, and once the GONE
    // fallback is gone a dummy-hash row fires a human-delta card forward on
    // every tick, swamping the transition counts (the rejected first
    // recipe: pieces 1+2+3-dummy+no-clock measured 13→11).
    const p0 = seam("projectCard")(card());
    const h0 = seam("hashCardProjection")(p0);
    const rec = {
      cardId: "AD-140", slug: "cf-140-feat-x", sessionID: "ses_1",
      hash: h0, projection: p0, lastHumanChangeAt: null,
      lastForwardedHash: null, forwardedIds: [], agentPublishedHashes: [],
      updatedAt: "2026-11-24T12:00:00Z",
    };
    await seam("writeCardStore")(o.env, rec);
  }
  it("none→pending forwards ONCE; the same state again forwards NOTHING (the idempotent id); pending→landed forwards again", async () => {
    const o = await makeEnv();
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    await seedOnce(o);
    await forgeTick(o, c, null, planDir); // none (404)
    assert.equal(c.forwards.length, 0, "the initial none state is the baseline — no forward");
    await forgeTick(o, c, prAnswer(), planDir, 1); // none → pending
    assert.equal(c.forwards.length, 1, "none→pending is a transition — exactly one forward");
    const first = c.forwards[0];
    const lines = first.message.split("\n").filter((l) => l.trim());
    assert.ok(lines.length <= 3, `the forward is ≤3 lines (state + URL + sha — the R5 F4.2 bound), got ${lines.length}`);
    assert.ok(first.message.length < 300, `the forward is <300 chars (inherited from C12), got ${first.message.length}`);
    assert.ok(first.message.includes("pending"), "the line names the state");
    assert.ok(!first.message.includes("PR-BODY-MARKER"), "NEVER PR bodies/timelines/diffs — the body content must not reach the forward");
    assert.equal(first.opts?.delivery, "queue", "via the C12 forward machinery (synthetic + delivery:'queue')");
    assert.ok(typeof first.opts?.id === "string" && first.opts.id.length > 0, "the idempotent inbox id is caller-supplied (derived from (cardId, 'forge', state, head_sha))");
    await forgeTick(o, c, prAnswer(), planDir, 2); // pending → pending (same state)
    assert.equal(c.forwards.length, 1, "the same state twice forwards ONCE — the idempotent id makes a re-tick a no-op (first admission wins)");
    await forgeTick(o, c, prAnswer({ merged_at: "2026-11-24T11:00:00Z", state: "closed" }), planDir, 3); // pending → landed
    assert.equal(c.forwards.length, 2, "pending→landed is a transition — the 'did it land?' forward lands exactly once");
    await o.cleanup();
  });
  it("*→unknown forwards ONCE; a repeated unknown does not re-forward", async () => {
    const o = await makeEnv();
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    await seedOnce(o);
    await forgeTick(o, c, prAnswer(), planDir); // baseline pending → forward
    const fBoom = forgeFetch(async () => {
      throw new Error("boom");
    });
    o.env.fetch = fBoom;
    o.env.mcp = cardMcp(card());
    o.setNow(Date.parse("2026-11-24T13:00:00Z"));
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    assert.equal(c.forwards.length, 2, "*→unknown is a transition — the degraded answer forwards once (the recorded reason, never a stall)");
    o.setNow(Date.parse("2026-11-24T14:00:00Z"));
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    assert.equal(c.forwards.length, 2, "a repeated unknown (no state change) does not re-forward");
    await o.cleanup();
  });
});

// --- f7: the optional since-delta accelerator (bounded, shape-pinned) --------
describe("f7: the repo-wide since-delta accelerator — optional, at most one per tick, the issues?type=pulls shape (C13 task)", () => {
  it("an accelerator call (if present) is at most one per tick and carries the issues?state=all&type=pulls&since=<RFC3339> shape — never a since-less /pulls variant", async () => {
    const o = await makeEnv();
    const f = forgeFetch(async () => ({ ok: true, status: 200, json: async () => null }));
    o.env.fetch = f;
    o.env.mcp = cardMcp(card());
    const rec = {
      cardId: "AD-140", slug: "cf-140-feat-x", sessionID: "ses_1",
      hash: "hash-a", projection: { title: "Title" }, lastHumanChangeAt: null,
      lastForwardedHash: null, forwardedIds: [], agentPublishedHashes: [],
      updatedAt: "2026-11-24T12:00:00Z",
    };
    await seam("writeCardStore")(o.env, rec);
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    const acc = f.accelCalls();
    assert.ok(acc.length <= 1, `the accelerator is OPTIONAL and at most one per tick — saw ${acc.length}`);
    for (const a of acc) {
      assert.ok(a.url.includes("/api/v1/repos/") && a.url.includes("/issues") && a.url.includes("type=pulls"), `the accelerator is the repo-wide issues?type=pulls delta — got ${a.url}`);
      const m = a.url.match(/since=([^&\s]+)/);
      assert.ok(m, "the accelerator carries since= (the /pulls route has NO since — the naive variant is never built)");
      assert.ok(m && Number.isFinite(Date.parse(decodeURIComponent(m[1]))), "the since value is an RFC3339 timestamp");
    }
    await o.cleanup();
  });
});

// --- f8: the delivery-table interop (the C07 table) -------------------------
describe("f8: the delivery table — a no-op ended session is never woken; the forge state persists undelivered (C13 task, C07 table)", () => {
  it("a forge transition arriving while the session is no-op-ended: no wake, the slot persists", async () => {
    const o = await makeEnv({
      getSession: async () => ({ openchamber: { kind: "scheduled" }, pipelineNoop: { reason: "no card" } }),
    });
    const c = fakeTickCtx();
    const planDir = path.join(o.env.runtimeDir, "plan");
    const f = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer() }));
    o.env.fetch = f;
    o.env.mcp = cardMcp(card());
    const rec = {
      cardId: "AD-140", slug: "cf-140-feat-x", sessionID: "ses_1",
      hash: "hash-a", projection: { title: "Title" }, lastHumanChangeAt: null,
      lastForwardedHash: null, forwardedIds: [], agentPublishedHashes: [],
      updatedAt: "2026-11-24T12:00:00Z",
    };
    await seam("writeCardStore")(o.env, rec);
    await seam("applyCardTick")(o.env, c.ctx, { boardId: "board-1", tracked: [{ ...tracked()[0], planDir }] });
    assert.equal(c.forwards.length, 0, "a no-op ended session is NEVER woken (the C07 delivery table) — the forge transition does not wake it");
    const dir = path.join(o.env.runtimeDir, ".pipeline", "cards");
    const raw = JSON.parse(await o.env.fs.readFile(path.join(dir, "AD-140.json"), "utf8"));
    assert.ok(raw.forge, "the forge state PERSISTS undelivered in the store row (never lost, never re-woken)");
    assert.equal(raw.forge.state, "pending", "the persisted slot carries the observed state");
    await o.cleanup();
  });
});

// --- f12: the merge-state verdict (AD-296 C13) ------------------------------------------
// The precompute row's conflict leg: the forge PR read carries the pull
// object's mergeability into the observation. The honest degrade is the arm's
// reason for existing: a null/absent field reads "unknown", NEVER "clean"
// (Forgejo computes mergeability lazily — a fresh PR can answer null, and the
// tick must not prompt a catch-up on "not yet known").
describe("f12: the merge-state verdict on the lookup observation (AD-296 C13 AC3)", () => {
  it("has_conflicts: true => conflict; false + mergeable: true => clean; null or absent fields => unknown (never a fabricated clean)", async () => {
    const o = await makeEnv();
    o.env.fetch = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer({ has_conflicts: true }) }));
    const conflict = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(conflict.merge_state, "conflict", "has_conflicts: true => conflict (the verdict the reconcile conflict watch fires on)");
    o.env.fetch = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer({ has_conflicts: false, mergeable: true }) }));
    const clean = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(clean.merge_state, "clean", "has_conflicts: false + mergeable: true => clean");
    o.env.fetch = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer({ has_conflicts: null, mergeable: null }) }));
    const nullish = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(nullish.merge_state, "unknown", "null fields => unknown — the FAIL this arm exists to catch is a has_conflicts: null object answering clean");
    o.env.fetch = forgeFetch(async () => ({ ok: true, status: 200, json: async () => prAnswer({}) }));
    const absent = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(absent.merge_state, "unknown", "absent fields => unknown (the lazy-compute window is honest, never a stall)");
    await o.cleanup();
  });
  it("a disabled forge leg leaves merge_state null exactly as prUrl is null", async () => {
    const o = await makeEnv();
    await o.env.fs.mkdir(path.join(o.env.runtimeDir, ".pipeline"), { recursive: true });
    await o.env.fs.writeFile(
      path.join(o.env.runtimeDir, ".pipeline", "config.json"),
      JSON.stringify({ forge: { enabled: false, baseUrl: "", owner: "", repo: "" } }),
    );
    let calls = 0;
    o.env.fetch = forgeFetch(async () => { calls += 1; return { ok: true, status: 404, json: async () => null }; });
    const obs = await seam("lookupForgePr")(o.env, "cf-140-feat-x", "main");
    assert.equal(obs.merge_state ?? null, null, "disabled forge leg => merge_state null (the same degrade prUrl carries today)");
    await o.cleanup();
  });
});

// --- f11: the X6 + roster negative greps (AC8) live in the shell home ------
// tests/cf140-forge/surface.sh (f11): no labels= / no FORGEJO_ env in the
// module (staged: the leg lands with C13 dev), no third WeKan custom field
// (the boards skill's roster stays two).
