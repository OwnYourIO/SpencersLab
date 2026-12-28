// OpenCode V2 hand-written plugin: deterministic DELIVERY of the
// review-dependency lane's approve-only posture (AD-309 C04b; re-pointed
// to `agent-review` by AD-504 C05, superseding the deleted `agent-dep-mgr`).
// Registers ONLY the `context` hook seam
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
//   approve-only / no-commit / no-push halves stay host-enforced by the
//   agent's own permission block; this plugin only makes the positive
//   duty unavoidable to read.
// - The injected text is a CONDENSED pointer to the review-dependency
//   contract (`agents-role-dependency`) — one home for the doctrine,
//   cite-not-restate.
// - Every seam is capability-gated and the whole surface never throws: a
//   missing injection must not break the host's dispatch loop (the shipped
//   plugins' pattern, per the aislop-gate unverified-notes lesson).
// - The agent key is the exact `agent-review` id; an exact match means
//   other agents receive nothing. The hook cannot distinguish the
//   review-dependency duty from chunk/full reviews, so the injected
//   text is duty-scoped: it binds only when running as review-dependency.

const AGENT_KEY = "agent-review";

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
  "review-dependency posture (delivered to agent-review on every model call; binds only when running as review-dependency):",
  "You approve only — never merge, push, or commit. The coord merges the",
  "dep lane only, after your approval and agent-deploy verification read good.",
  "Your verification is the PR's CI state, read through readonly-forgejo:",
  "1. Read CI through agents-push-pr's Verify-after-push three-read shape:",
  "   list_workflow_runs scoped to the head sha, get_workflow_run,",
  "   list_action_run_jobs between run and log, get_action_job_logs on",
  "   the job that failed.",
  "2. Assess deployment risk per agents-role-dependency's changelog ladder",
  "   and POST the findings on the PR, leading with the merge recommendation.",
  "3. On a LOW-or-SAFE verdict with GREEN CI and release notes present,",
  "   flip a draft PR ready and approve it — your last forge write.",
  "   Never close, never rebase.",
  "Full doctrine: agents-role-dependency (cite, never restate).",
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