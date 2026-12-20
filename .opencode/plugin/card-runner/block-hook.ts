// card-runner board-block hook leg: the prompt-hook builder, the budget
// race and the reload command — the setup-wired surface over injected
// seams. Star shape: this leg imports the core leg only, never a
// sibling leg.
import { CANONICAL_HEADER, DEFAULT_ENABLED, FETCH_TIMEOUT_MS, MCP_SERVER_KEY, isBoardCoordAgent, isEveryMessageBoardAgent } from "./core.ts";

// Owner ruling 2026-12-20 (scoped fix over AD-381 C06's every-message law):
// the injection policy SPLITS by agent — agent-card-reconcile keeps the
// every-message block (the reconciler decides on every tick), the rest of
// the roster goes back to first-prompt-only via the once-mark's
// suppression leg. The mark's other duties are unchanged for BOTH classes:
// the header-scan belt (mark-without-inject, below) and the
// write-before-fetch record. The last-good cache is the degrade-to-last-
// good carrier: a failed or over-budget fetch injects the last successfully
// fetched block, never an empty or blocking prompt (a throwing prompt hook
// blocks admission outright). The cache is process-local (module scope) and
// capped.
const LAST_GOOD_CAP = 64;
const lastGoodBlocks = new Map<string, string>();

function rememberLastGood(sessionID: string, block: string): void {
  lastGoodBlocks.set(sessionID, block);
  while (lastGoodBlocks.size > LAST_GOOD_CAP) {
    const oldest = lastGoodBlocks.keys().next().value;
    if (oldest === undefined) break;
    lastGoodBlocks.delete(oldest);
  }
}

// The claim-time card-details leg is RETIRED here, not migrated: the claim
// belong out of tool answers (RV §4.1), so the tool-hook on the claim tool,
// its 12 s budget, its field-shape tolerance and its block formatter all die
// with the retired plugin. The contract is live: the coord calls
// get_card_details itself ONCE for the claimed card, and that read feeds the
// CARD.yaml dump C05 landed.

// Multi-line and padded values would break the line-per-field format the doc
// home and the parity pin read, so every value lands on one line.
function oneLine(value: any): string {
  if (value === null || value === undefined) return "";
  return String(value).replace(/\s+/g, " ").trim();
}

// The prompt hook's deps ride injected seams (suite shape): getAgent resolves
// the agent name for a session, resolve runs the six-leg fetch for a server
// id, log is the degrade line, fetchTimeoutMs overrides the admission budget
// (tests), once is the C03 filesystem mark adapter { write, read } — NO
// in-memory fallback: a missing once degrades with one line and does not
// inject (the mark is the wiring gate + the first-prompt class's suppression
// state; the every-message class skips the read, per the 2026-12-20 ruling).
export function createPromptHandler(deps: any, opts: any = {}) {
  const enabled = opts?.enabled ?? DEFAULT_ENABLED;
  const safeLog = (message: string): void => {
    try {
      deps.log(message);
    } catch {
      // a broken logger cannot break the degrade law — the throw cannot
      // escape the hook
    }
  };

  return async (event: any): Promise<void> => {
    if (!enabled) return;
    try {
      const sessionID: string | undefined = event?.sessionID;
      const text = event?.prompt?.text;
      if (!sessionID || typeof text !== "string") return;

      // The agent filter is checked BEFORE any board work: a non-board-coord
      // prompt costs nothing (no resolve, no mark, no log). Dual read,
      // question-notify's tolerant shape: the prompt event carries no agent
      // field on the checked types, but a present string is free.
      const agent =
        typeof event?.agent === "string" ? event.agent : await deps.getAgent(sessionID);
      if (!isBoardCoordAgent(agent)) return;
      // Owner ruling 2026-12-20: every-message is the reconciler's alone.
      const everyMessage = isEveryMessageBoardAgent(agent);

      const once = deps.once;
      if (!once || typeof once.write !== "function" || typeof once.read !== "function") {
        // No in-memory fallback: a process-local guess is exactly the
        // symptom-(a) class (the mark the other process never saw). One
        // line, no injection — the mark is the ONLY suppression state.
        safeLog("once-mark surface absent — not injecting (the mark is the only suppression state)");
        return;
      }

      // The canonical-header scan is the second belt: a prompt already
      // carrying a pasted block (the collector-command paste path) or the
      // refresh command's own reply is marked WITHOUT injecting — brief-
      // carried spawns never double-inject.
      if (text.includes(CANONICAL_HEADER)) {
        await once.write(sessionID);
        return;
      }

      // First-prompt-only class: a marked session suppresses (the mark is
      // the ONLY suppression state; the every-message class skips the read).
      if (!everyMessage) {
        const seen = await once.read(sessionID);
        if (seen !== null) return;
      }

      // Write BEFORE fetch: a failed or hanging attempt still consumes the
      // mark's record duty (header-scan belt, first-prompt suppression for
      // the non-every-message class).
      await once.write(sessionID);
      let block: string | null = null;
      try {
        const fetched = await withinBudget(
          Promise.resolve(deps.resolve(MCP_SERVER_KEY)),
          deps.fetchTimeoutMs ?? FETCH_TIMEOUT_MS,
          "prompt board context",
        );
        if (typeof fetched === "string" && fetched.startsWith(CANONICAL_HEADER)) block = fetched;
      } catch {
        // the fetch leg failed or overran its budget — degrade below, never
        // throw (a throwing prompt hook blocks admission outright).
      }
      if (block === null) {
        const lastGood = lastGoodBlocks.get(sessionID);
        if (typeof lastGood === "string") {
          event.prompt.text = `${text}\n\n${lastGood}`;
          return;
        }
        safeLog("board context unresolved — prompt left untouched");
        return;
      }
      rememberLastGood(sessionID, block);
      // Append-only: rewriting the text would stale the attachment and
      // mention offsets the expanded command text may carry.
      event.prompt.text = `${text}\n\n${block}`;
    } catch (err: any) {
      safeLog(`prompt hook degraded: ${err?.message ?? err}`);
    }
  };
}

// The race never rejects with an unhandled rejection: the work promise is
// wrapped into a settled-marker so a late board-fetch failure cannot crash the
// server process after the budget already fired. `leg` names the caller's own
// leg in the breach text: each leg has its own budget constant and its own
// consumer, so one label naming both would blame the wrong leg in the line.
async function withinBudget<T>(work: Promise<T>, ms: number, leg = "board fetch"): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const settled = work.then(
    (value) => ({ state: "done" as const, value }),
    (error) => ({ state: "failed" as const, error }),
  );
  try {
    const outcome: any = await Promise.race([
      settled,
      new Promise((resolve) => {
        timer = setTimeout(() => resolve({ state: "timeout" as const }), ms);
      }),
    ]);
    if (outcome.state === "done") return outcome.value;
    if (outcome.state === "failed") throw outcome.error;
    throw new Error(`${leg} exceeded its ${ms} ms budget`);
  } finally {
    clearTimeout(timer);
  }
}

// The board-block reload command: a manual refresh of the once-per-session
// block. The executor itself NEVER marks — a failed fetch must leave the
// session's first-prompt attempt intact, and a successful reply is marked by
// the hook's header scan when the host dispatches it.
export const RELOAD_CMD_NAME = "reload-board-context";

export function buildReloadCommand(ctx: any, resolveBlock: (serverId: string) => Promise<string>, log: (line: string) => void) {
  const say = async (envelope: any, text: string): Promise<void> => {
    try {
      // The post rides the invocation envelope (the live host's
      // SessionPromptInput carries the text at the top level); the same
      // object second keeps two-arg seams honest — a bare string envelope
      // must not spread into numeric junk keys on the prompt call.
      const base = envelope?.prompt && typeof envelope.prompt === "object" ? envelope.prompt : {};
      const payload = {
        ...base,
        sessionID: envelope?.sessionID,
        text,
        delivery: envelope?.delivery,
      };
      await ctx?.session?.prompt?.(payload, payload);
    } catch (err: any) {
      log(`refresh reply could not be posted: ${err?.message ?? err}`);
    }
  };
  return {
    name: RELOAD_CMD_NAME,
    description:
      "Fetch a fresh AI-Dev board context block and post it into this session as a reply — the manual refresh of the once-per-session board block. Takes no arguments.",
    execute: async (input: any, _arg: any): Promise<string> => {
      let reply: string;
      let summary: string;
      try {
        const block = await withinBudget(
          Promise.resolve(resolveBlock(MCP_SERVER_KEY)),
          FETCH_TIMEOUT_MS,
          "reload board context",
        );
        if (typeof block !== "string" || !block.startsWith(CANONICAL_HEADER)) {
          reply = "board context refresh failed: the fetch returned no board context block";
          summary = reply;
        } else {
          reply = block;
          summary = "board context refreshed";
        }
      } catch (err: any) {
        reply = `board context refresh failed: ${oneLine(err?.message ?? err)}`;
        summary = reply;
      }
      await say(input, reply);
      return summary;
    },
  };
}
