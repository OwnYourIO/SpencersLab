// OpenCode V2 hand-written plugin: deterministic DELIVERY of the dep-mgr
// lane's PR-CI posture (AD-309 C04b). Registers ONLY the `context` hook seam
// — the per-model-call system-instruction surface the docs describe as
// running before every dispatch of the agent loop — so the posture is
// re-asserted on every call, survives compaction, and stays invisible to
// card-runner's prompt-hook law (a different surface, unowned today; adding
// a second prompt-hook registrant would violate that law).
// Hand-written — rulesync must never generate or delete this file (rulesync's
// hooks feature is OFF in rulesync.jsonc; no other writer exists).
//
// Design notes:
// - Plain default export (not Plugin.define) so there is no runtime
//   @opencode/plugin resolution dependency, matching the shipped plugins.
// - Delivery only: no permission rows change, nothing is blocked. The
//   "never writes tests" half stays host-enforced by the agent's own deny
//   rows; this plugin only makes the positive duty unavoidable to read.
// - The injected text is a CONDENSED pointer to the C04 contract sections
//   (pipeline-role-test's dep-mgr lane posture, pipeline-role-dependency's
//   PR-CI verification duty) — one home for the doctrine, cite-not-restate.
// - Every seam is capability-gated and the whole surface never throws: a
//   missing injection must not break the host's dispatch loop (the shipped
//   plugins' pattern, per the aislop-gate unverified-notes lesson).
// - The agent key is the exact post-C01-rename id `agent-dep-mgr`; an exact
//   match means other agents (including agent-test on a coord-launched
//   dep-mgr ticket) receive nothing — that lane's posture rides the
//   contract text, not this hook.

const AGENT_KEY = "agent-dep-mgr";

interface SystemPart {
  type: string;
  text: string;
}

interface ContextEvent {
  agent?: string;
  system?: SystemPart[];
}

interface SessionSurface {
  hook?: (name: string, handler: (event: ContextEvent) => void) => void;
}

interface PluginCtx {
  session?: SessionSurface;
  log?: (...args: unknown[]) => void;
}

const POSTURE = [
  "dep-mgr lane posture (delivered to agent-dep-mgr on every model call):",
  "you write NO tests on this lane. The deny rows on the three test-path",
  "subtrees are host-enforced and deliberate — never treat that asymmetry as",
  "a bug or re-add a test grant.",
  "Your verification is the PR's CI state, never authored tests:",
  "1. Create-or-check the PR per pipeline-push-pr — the deciding read lists",
  "   the branch's open PRs and filters by head ref client-side (the",
  "   PR-listing tool has no head filter; no such parameter exists).",
  "2. Read CI through pipeline-push-pr's Verify-after-push three-read shape",
  "   over readonly-forgejo: list_workflow_runs scoped to the head sha,",
  "   get_workflow_run, list_action_run_jobs between run and log,",
  "   get_action_job_logs on the job that failed.",
  "3. Adjudicate: the PR's CI state IS the verification. Red or missing runs",
  "   route back through the coordinator as fix rounds — never as test edits.",
  "Full doctrine: pipeline-role-test's dep-mgr lane posture and",
  "pipeline-role-dependency's PR-CI verification duty (cite, never restate).",
].join("\n");

export default {
  id: "local.dep-mgr-posture",
  async setup(ctx: PluginCtx): Promise<void> {
    const session = ctx?.session;
    if (!session || typeof session.hook !== "function") {
      const message =
        "[dep-mgr-posture] session.hook seam absent — posture injection degraded, no enforcement lost";
      if (typeof ctx?.log === "function") ctx.log(message);
      else console.error(message);
      return;
    }
    session.hook("context", (event: ContextEvent): void => {
      if (event?.agent !== AGENT_KEY) return;
      // A malformed event without a system list is skipped, never thrown
      // into the host's dispatch loop.
      if (!Array.isArray(event.system)) return;
      event.system.push({ type: "text", text: POSTURE });
    });
  },
};