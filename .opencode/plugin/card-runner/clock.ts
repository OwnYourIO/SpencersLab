// card-runner clock leg: the ONE jump-checked elapsed helper (cf-140
// C15, the owner-ruled CLOCK LAW composition — DECISIONS 2026-11-26T14:26:37Z).
// Every staleness/expiry/window comparison in the plugin measures through
// elapsedJumpChecked: question-family dedupe rungs, the forge TTL, and the
// registry staleness verdict. Star shape: this leg imports the core leg
// (config, audit, log) only; the sites reach it through the barrel.
// Zero module-scope side effects: the per-env clock state is a WeakMap entry
// captured on the helper's first call, process-lifetime-scoped by design
// (that scope IS the restart-gap the law accounts for).
import { DEFAULT_CLOCK_JUMP_TOLERANCE_MS, appendAudit, logNote, readConfig } from "./core.ts";

// ── CLOCK LAW (owner ruling 2026-11-26T14:26:37Z — the composition, not a
// single option) ────────────────────────────────────────────────────────────
// ONE jump-checked elapsed helper behind EVERY staleness/expiry/window
// comparison in the plugin. Elapsed is measured on the wall read AND a
// monotonic read; divergence beyond tolerance = the clock moved = the
// expiry-driven action is WITHHELD + a clock_jump_detected audit row + an
// owner-visible report — never a silent fallback to the other clock (that
// silent choice is how a mass false-zombie stays invisible).
// Asymmetry (ruled): a FORWARD jump fails safe toward "alive, do not act";
// a BACKWARD jump withholds the arithmetic AND escalates loudly. Evidence-
// backed verdicts (non-timestamp corroborators — a terminal record
// conjunction, board membership, registry row state) PROCEED under a dirty
// clock: the withhold binds arithmetic, never evidence.
// RESTART GAP: the monotonic baseline is process-lifetime-scoped, so a stamp
// older than this process's life cannot be corroborated from inside it —
// the first decision over such a stamp demands a corroborator or withholds.
// Synthetic seam clocks (an injected env.now diverging from the process wall
// beyond tolerance) measure the harness's own timeline; the process
// monotonic is a DIFFERENT clock there and cannot falsify it — the helper
// trusts the seam, SAYS SO (a once-per-env clock_seam_trusted audit row +
// a log line, and `mode` on every verdict), and production never reaches
// the mode because the setup env mounts now as Date.now. The law's promise
// is "never pick a clock silently": the pick stays, the silence does not.
type ClockVerdict = {
  elapsedMs: number;
  direction: "clean" | "forward" | "backward" | "restart-gap";
  jumped: boolean;
  needsCorroboration: boolean;
  withHeld: boolean;
  mode: "seam-pair" | "live" | "synthetic";
};

type ClockState = {
  mode: "seam-pair" | "live" | "synthetic";
  wallBaseline: number;
  monoBaseline: number;
  toleranceMs: number;
  reported: Set<string>;
};

const clockStates = new WeakMap<object, ClockState>();

function monoMs(): number {
  const [sec, nsec] = process.hrtime();
  return sec * 1000 + Math.round(nsec / 1e6);
}

async function clockState(env: any): Promise<ClockState> {
  // WeakMap keys must be objects; a primitive env gets an uncached live-mode
  // state (unreachable from every call site today — the guard keeps the
  // leg's never-throw posture true for any future one).
  const cacheable = env !== null && (typeof env === "object" || typeof env === "function");
  const existing = cacheable ? clockStates.get(env) : undefined;
  if (existing) return existing;
  let toleranceMs = DEFAULT_CLOCK_JUMP_TOLERANCE_MS;
  try {
    const value = (await readConfig(env)).clockJumpToleranceMs;
    if (typeof value === "number" && Number.isFinite(value) && value > 0) toleranceMs = value;
  } catch {
    // defaults stand (the loader's own degrade contract)
  }
  // env.wallNow / env.monotonicMs are the ONE spelling; the barrel setup
  // mounts exactly these names from the host ctx (index.ts, sessionForms'
  // pattern). A mount under any other key disconnects this seam silently —
  // every jump stays invisible and no arm notices, the formPending blocker
  // class (C15 review). The pair gate is all-or-nothing: a lone seam cannot
  // cross-check anything, so one seam alone keeps the env in live mode.
  const hasSeamPair = typeof env?.wallNow === "function" && typeof env?.monotonicMs === "function";
  const wall = hasSeamPair ? Number(env.wallNow()) : typeof env?.now === "function" ? Number(env.now()) : Date.now();
  const mono = hasSeamPair ? Number(env.monotonicMs()) : monoMs();
  let mode: ClockState["mode"] = hasSeamPair ? "seam-pair" : "live";
  const seamNow = wall;
  const realNow = Date.now();
  if (!hasSeamPair && typeof env?.now === "function") {
    // Mode probe: the seam clock vs the process wall. A harness seam far off
    // the process wall is the suite's own injected timeline.
    if (Math.abs(seamNow - realNow) > toleranceMs) mode = "synthetic";
  }
  const state: ClockState = { mode, wallBaseline: wall, monoBaseline: mono, toleranceMs, reported: new Set() };
  if (cacheable) clockStates.set(env, state);
  if (mode === "synthetic") {
    // The clock pick is never silent: one audit row per env, at the moment
    // the mode freezes. This is a declared harness accommodation, not a
    // host-jump report — its own ev keeps the clock_jump_detected family
    // meaning "the wall moved against the monotonic" exactly.
    await appendAudit(env, {
      ev: "clock_seam_trusted",
      handling: "seam-trusted",
      mode: "synthetic",
      seamNowMs: seamNow,
      wallNowMs: realNow,
      divergenceMs: seamNow - realNow,
      toleranceMs,
      detail: "the injected env.now sits beyond tolerance from the process wall — this env runs a synthetic timeline; the process monotonic cannot falsify it and the jump-withhold does not bind here (a production env mounts now as the process wall and never reaches this mode)",
    });
    logNote(env, `clock mode synthetic: seam clock trusted for this env (divergence ${Math.round(seamNow - realNow)} ms) — recorded, never a silent clock pick`);
  }
  return state;
}

export async function elapsedJumpChecked(env: any, sinceWallMs: number, ctx?: any): Promise<ClockVerdict> {
  // The ONE measured-elapsed seam. ctx: { sessionID?, corroborated? } —
  // corroborated is a boolean or a (throw-safe) provider for the ≥1
  // non-timestamp signal the floor demands before any expiry-driven action.
  // The returned elapsedMs is advisory: sites must read withHeld BEFORE
  // acting on it. Never throws; a failing corroborator provider reads as
  // "not corroborated" (the withhold is the fail-safe direction).
  const since = typeof sinceWallMs === "number" && Number.isFinite(sinceWallMs) ? sinceWallMs : NaN;
  const state = await clockState(env);
  const wall = state.mode === "seam-pair" ? Number(env.wallNow()) : typeof env?.now === "function" ? Number(env.now()) : Date.now();
  const mono = state.mode === "seam-pair" ? Number(env.monotonicMs()) : monoMs();
  let corroborated = false;
  if (typeof ctx?.corroborated === "function") {
    try {
      corroborated = Boolean(await ctx.corroborated());
    } catch {
      corroborated = false;
    }
  } else if (typeof ctx?.corroborated === "boolean") {
    corroborated = ctx.corroborated;
  } else if (typeof env?.getSession === "function") {
    try {
      corroborated = (await env.getSession(String(ctx?.sessionID ?? ""))) != null;
    } catch {
      corroborated = false;
    }
  }
  const unusable = !Number.isFinite(since) || !Number.isFinite(wall) || !Number.isFinite(mono);
  const monoLife = mono - state.monoBaseline;
  const wallDelta = wall - since; // the elapsed the caller asked about (may be negative: future stamp)
  const anchored = Number.isFinite(state.wallBaseline) ? state.wallBaseline - since + monoLife : NaN;
  const report = async (key: string, direction: string, handling: string, detail: string): Promise<void> => {
    if (state.reported.has(key)) return;
    state.reported.add(key);
    // Awaited: the withhold is not a withhold until the report has landed —
    // a fire-and-forget row could resolve after the caller already acted.
    await appendAudit(env, {
      ev: "clock_jump_detected",
      direction,
      handling,
      wallElapsedMs: Number.isFinite(wallDelta) ? wallDelta : null,
      monoElapsedMs: Number.isFinite(anchored) ? anchored : null,
      toleranceMs: state.toleranceMs,
      detail,
    });
    logNote(env, `clock_jump (${direction}) ${handling}: ${detail}`);
  };
  if (unusable) {
    // A NaN stamp can never satisfy a staleness claim (C14 residual, kept).
    return { elapsedMs: 0, direction: "clean", jumped: false, needsCorroboration: true, withHeld: true, mode: state.mode };
  }
  if (state.mode === "synthetic") {
    return { elapsedMs: wallDelta, direction: "clean", jumped: false, needsCorroboration: !corroborated, withHeld: false, mode: state.mode };
  }
  const divergence = (wall - state.wallBaseline) - monoLife;
  const jumped = Math.abs(divergence) > state.toleranceMs;
  if (jumped) {
    const direction = divergence > 0 ? "forward" : "backward";
    const handling = direction === "forward" ? "withheld — failing safe toward alive, do not act" : "WITHHELD AND ESCALATED LOUD — never a silent wait";
    await report(`jump:${direction}`, direction, handling, "the wall moved beyond tolerance against the monotonic baseline — the clock moved, the arithmetic is withheld");
    return { elapsedMs: anchored, direction, jumped: true, needsCorroboration: !corroborated, withHeld: true, mode: state.mode };
  }
  const gap = wallDelta - monoLife > state.toleranceMs; // the stamp predates this process's view of the clock
  if (gap && !corroborated) {
    await report("gap:unconfirmed", "restart-gap", "WITHHELD AND ESCALATED LOUD — the first post-restart decision cannot corroborate its own baseline", "durable stamp predates the process baseline — a jump across downtime is undetectable at the first post-restart decision");
    return { elapsedMs: wallDelta, direction: "restart-gap", jumped: false, needsCorroboration: true, withHeld: true, mode: state.mode };
  }
  if (gap && corroborated) {
    // The evidence carries the ACTION; the gap itself still gets the loud
    // report — the direction across downtime is unknowable, and a silent
    // gap is exactly how a backward jump hides.
    await report("gap:corroborated", "restart-gap", "evidence-backed verdict PROCEEDS; the gap itself is ESCALATED LOUD — a silent gap is how a backward jump hides", "durable stamp predates the process baseline but a non-timestamp corroborator stands");
  }
  if (!corroborated) {
    // The floor bites on a clean clock too: arithmetic never acts alone.
    await report("floor:uncorroborated", "clean", "WITHHELD — the corroboration floor is the law, not an option", "expiry arithmetic with no non-timestamp corroborating signal");
  }
  return { elapsedMs: Number.isFinite(anchored) ? anchored : wallDelta, direction: "clean", jumped: false, needsCorroboration: !corroborated, withHeld: !corroborated, mode: state.mode };
}
