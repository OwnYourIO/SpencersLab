// card-runner commands leg: the lease-era plugin's COMMANDS re-home (cf-140
// C15, the D30 pin migrated): /pipeline-status answers the RUN REGISTRY
// grouping (the lock view is dead — rows by status, the named card's row and
// this session's rows), /pipeline-tick sends the TICK_PROMPT sentence on the
// invocation envelope and audits the tick. /pipeline-reap RETIRES with the
// lease: there are no locks to reap, dead-run handling is the reconciler's
// doctrine (the absence is noted in the C17 boards-skill rewrite), so this
// file registers exactly the two survivors. Commands ride C01 fact 4's
// proven shape: ctx.command.transform + editor.add({name, description,
// execute({sessionID, prompt, delivery})}), answering through
// ctx.session.prompt — the synthetic message is a command's only answer
// channel on the shipping hosts.
//
// The tick is the prompt + the audit and nothing else: with no reap left to
// block on, a degraded board/HA collaborator can never eat the tick (the
// degrade law survives as exactly that).
import { appendAudit, logNote } from "./core.ts";
import { listRunRows, localIso } from "./index.ts";

// The worker prompt this executor sends. This sentence IS the shipped loop-
// file body (.agents/loops/pipeline-worker.md, D30: slash dispatch from loop
// text is unproven on the pinned hosts, so the loop file carries the plain
// text and /pipeline-tick stays the documented swap target) — the commands
// suite's parity arm pins both sides plus the boards skill's iteration
// section, so the three must agree on this exact wording. Byte-identical to
// the lease-era constant (the D30 pin MIGRATES with the constant, never a
// re-wording).
export const TICK_PROMPT = "Load the boards skill and run exactly one Parallel pipeline loops iteration. First call pipeline_status, then follow the skill.";

export function buildCommandSpecs(env: any, ctx: any): any[] {
  const say = async (input: any, text: string): Promise<void> => {
    try {
      // The live envelope carries prompt as an object ({text, files, …});
      // a bare string (offline suites) must not spread into numeric keys on
      // the real prompt call.
      const base = input?.prompt && typeof input.prompt === "object" ? input.prompt : {};
      await ctx?.session?.prompt?.({ ...base, sessionID: input?.sessionID, text, delivery: input?.delivery });
    } catch (err: any) {
      logNote(env, `command reply could not be posted: ${String(err?.message ?? err)}`);
    }
  };
  return [
    {
      name: "pipeline-status",
      description:
        "Answer the run registry: every row grouped by status (live / dead / ended) with card, holder session, run identity and record age — the durable registry is the read surface, the lastReap-era meta is dead. Takes no arguments.",
      execute: async (input: any) => {
        let text: string;
        try {
          const rows = await listRunRows(env);
          const byStatus: Record<string, any[]> = { live: [], dead: [], ended: [] };
          for (const r of rows) (byStatus[String(r?.status ?? "live")] ??= []).push(r);
          // Ages render as stamps, never as a locally-subtracted delta: a
          // displayed age across a moved clock would smuggle the arithmetic
          // the CLOCK LAW bans outside the helper (the reader compares the
          // stamp against its own context).
          const line = (r: any): string =>
            `card=${String(r.cardId ?? "?")} holder=${String(r.sessionID ?? "?")} set=${String(r.setId ?? "?")} seen=${typeof r.lastSeenAt === "number" && Number.isFinite(r.lastSeenAt) ? localIso(r.lastSeenAt) : "unknown"}${r.outcome ? ` outcome=${String(r.outcome)}` : ""}`;
          const sections = ["live", "dead", "ended"]
            .map((s) => `${s}: ${byStatus[s].length === 0 ? "none" : ""}${byStatus[s].map(line).join("; ")}`)
            .join("\n");
          const self = rows.find((r: any) => r.sessionID === input?.sessionID);
          text = [`run registry: ${rows.length} row(s)`, sections, self ? `this session: card=${String(self.cardId ?? "?")} status=${String(self.status ?? "?")}` : "this session: unregistered"].join("\n");
        } catch (err: any) {
          text = `run registry status failed: ${String(err?.message ?? err)}`;
        }
        await say(input, text);
        return text;
      },
    },
    {
      name: "pipeline-tick",
      description:
        "Run one pipeline worker tick: prompt this session with the worker sentence (boards skill, exactly one iteration, pipeline_status first) and audit the tick. No reap — the locks are retired, dead-run handling is the reconciler's doctrine. Takes no arguments.",
      execute: async (input: any) => {
        // Audit first, then the prompt: even a session whose prompt leg
        // degrades leaves the tick recorded (and a degraded collaborator
        // never eats the tick — the prompt leg cannot reject the caller).
        await appendAudit(env, { ev: "tick", sessionID: String(input?.sessionID ?? "") });
        try {
          await say(input, TICK_PROMPT);
        } catch (err: any) {
          logNote(env, `tick prompt degraded: ${String(err?.message ?? err)}`);
        }
        return "card-runner tick: worker prompt dispatched";
      },
    },
  ];
}
