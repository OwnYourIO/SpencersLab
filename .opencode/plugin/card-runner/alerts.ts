// card-runner alerts leg: the reaper's SURVIVING legs re-homed (cf-140 C15).
// The dead-run HA push (admin-tier raw-MCP transport, haNotify-gated, fire-
// and-forget, 240-char ceiling), the Timeout board leg (swimlane-echo title
// resolution, O3-gated degrade), the timeouts.jsonl forensics row and the
// awaiting-answers.jsonl transport (C10's stop record joining the jsonl
// family). The trigger is the registry's dead verdict (C14's classification
// leg), never the lease era's 2 h idle-age reap — that detection policy died
// with the pivot, so no window wording survives here; the card comment and
// triage doctrine is the reconciler's (agent side), this leg is transport.
// The transport seams (client/callHA) are injected on the env by the barrel
// setup and resolve their URLs at first use — discovery is runtime, this
// file carries no host literal and no credential (the admin-tier ha-mcp is
// the ruled channel because the readonly tier rejects service calls).
import { join } from "node:path";
import { RUNTIME_DIR, appendAudit, logNote, readConfig, storeFs } from "./core.ts";
import { localIso, nowOf, joinRun, readRowSync, writeRunRow } from "./index.ts";

// The admin-tier server key — the ONE literal, named so the suites' hygiene
// arm can pin its singularity (runtime discovery only; the host is data).
export const HA_SERVER_KEY = "admin-global-homeassistant";
const NOTIFY_DOMAIN = "notify";
const HA_NOTIFY_SERVICE = "mobile_app_pixel_6";
// question-notify's MAX_MESSAGE bound, carried by every outbound dead-run
// text: the phone alert and the card comment carry ONE ceiling.
const MAX_OUTBOUND_MESSAGE = 240;
// The verdict-worded comment (the 2 h lease window wording died with the
// detection policy): the row names what the registry saw, not a timer.
const DEAD_COMMENT = "Dead run: the session record ended while this card was executing";
const TAKEOVER_HINT = "A fresh run may continue this card if the owner approves; it registers the card again under the registry.";
const TIMEOUTS_FILE = "timeouts.jsonl";
const AWAITING_FILE = "awaiting-answers.jsonl";

// The per-card alert claim (grouping law: the legs run ONCE PER CARD).
// globalThis fast path + the durable timeouts.jsonl row as the cross-process
// claim — a re-run tick finds the row and writes nothing again (the clean
// pass is silent, the idempotence rides content, not a flag a restart wipes).
const alertClaims: Set<string> = ((globalThis as Record<string, any>).__cardRunnerDeadAlerted ??= new Set());

function cardKey(env: any, cardId: string, setId: string): string {
  return `${env?.runtimeDir ?? ""}\u0000${cardId}\u0000${setId}`;
}

async function haNotifyGate(env: any): Promise<boolean> {
  // The gate: readConfig's file+defaults surface with env.config layered
  // under the same per-type law the forge leg keeps (a wrong-typed injected
  // value is dropped, never coerced). false => zero calls, silent degrade.
  const cfg = await readConfig(env);
  const inj = env?.config?.haNotify;
  return typeof inj === "boolean" ? inj : cfg.haNotify !== false;
}

export async function sendDeadRunAlert(env: any, info: any): Promise<void> {
  // Fire-and-forget (D11's surviving half): whatever the push costs lands in
  // env.log; a rejecting transport never surfaces to the caller — a dead run
  // must not be delayed by a phone.
  try {
    if (!(await haNotifyGate(env))) return;
    if (typeof env?.callHA !== "function") return; // no transport on this host — the row/comment still landed
    const message = `dead run: card=${String(info?.cardId ?? "")} session=${String(info?.sessionID ?? "")} ${String(info?.reason ?? "dead-run verdict")}`.slice(0, MAX_OUTBOUND_MESSAGE);
    const title = "OpenCode: dead run in the run registry";
    await env.callHA("call_service", {
      domain: NOTIFY_DOMAIN,
      service: HA_NOTIFY_SERVICE,
      data: { title, message },
    });
  } catch (err: any) {
    logNote(env, `dead-run alert failed: ${String(err?.message ?? err)}`);
  }
}

function timeoutCommentBody(info: any): string {
  // One builder for every path that owes the card the dead-run marker, so
  // the sentence, the holder and the takeover note cannot drift between arms.
  return `${DEAD_COMMENT} (session ${String(info?.sessionID ?? "")}, card ${String(info?.cardId ?? "")}) — ${TAKEOVER_HINT}`.slice(0, MAX_OUTBOUND_MESSAGE);
}

async function appendJsonlRow(env: any, file: string, row: Record<string, any>): Promise<boolean> {
  const fsx = storeFs(env);
  const target = join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, file);
  const line = JSON.stringify(row) + "\n";
  try {
    try {
      await fsx.mkdir(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR), { recursive: true });
    } catch {
      // the append below carries its own failure line
    }
    if (typeof fsx.appendFile === "function") await fsx.appendFile(target, line, "utf8");
    else await fsx.writeFile(target, line, { encoding: "utf8", flag: "a" });
    return true;
  } catch (err: any) {
    logNote(env, `${file} append failed: ${String(err?.code ?? err?.message ?? err)}`);
    return false;
  }
}

async function queueTimeoutRow(env: any, info: any, reason: string): Promise<void> {
  // The full card row is the triage mechanism (the D22 interim survives as
  // the degrade shape): reason names WHY the card stayed where it is, the
  // stamp is the contract's localIso shape, the run identity rides the
  // registry join (info first, then the row, then the session join — an
  // honest null beats a fabricated id).
  await appendTimeoutRow(env, info, reason, true);
}

async function appendTimeoutRow(env: any, info: any, reason: string, audited: boolean): Promise<void> {
  const cardId = info?.cardId != null ? String(info.cardId) : "";
  const sessionID = info?.sessionID != null ? String(info.sessionID) : "";
  let setId = info?.setId != null && info.setId !== "" ? String(info.setId) : "";
  if (setId === "") {
    const row = cardId !== "" ? await readRowSync(env, cardId) : null;
    setId = row?.setId != null ? String(row.setId) : "";
    if (setId === "" && sessionID !== "") {
      const run = await joinRun(env, sessionID);
      setId = run?.setId ?? "";
    }
  }
  const row = {
    at: localIso(nowOf(env)),
    cardId: cardId !== null ? cardId : null,
    setId: setId !== "" ? setId : null,
    sessionID: sessionID !== "" ? sessionID : null,
    reason,
    takeover: TAKEOVER_HINT,
  };
  await appendJsonlRow(env, TIMEOUTS_FILE, row);
  if (audited) await appendAudit(env, { ev: "board_move_err", cardId: row.cardId, setId: row.setId, sessionID: row.sessionID, reason });
}

function boardCallTool(env: any): ((name: string, args: any) => Promise<any>) | null {
  // The client seam converges on the same calls from the FLAT ({callTool})
  // and NESTED ({api:{callTool}}) shapes — the convergence law survives the
  // re-home (the R7 fixture arm pins both).
  if (typeof env?.client?.callTool === "function") return (name: string, args: any) => env.client.callTool(name, args);
  if (typeof env?.client?.api?.callTool === "function") return (name: string, args: any) => env.client.api.callTool(name, args);
  return null;
}

export async function moveCardToTimeout(env: any, info: any): Promise<void> {
  // D24's pinned sequence: get_card -> list_lists -> move_card -> add_comment.
  // The Timeout target resolves against the card's OWN swimlane echo (titles
  // repeat across swimlanes; a namesake elsewhere is never the target). The
  // dead-run row lands once per card on every path (the forensics record);
  // any failing leg falls to the same degrade: the row + board_move_err
  // audit are written, the comment is best-effort ONCE (no retry storm),
  // and nothing throws past the leg.
  const cardId = info?.cardId != null ? String(info.cardId) : "";
  try {
    if (cardId === "") throw new Error("dead row carries no cardId");
    const setId = info?.setId != null ? String(info.setId) : "";
    const key = cardKey(env, cardId, setId);
    if (alertClaims.has(key)) return;
    // The durable belt: a prior row for this card+run already claimed it
    // (cross-process, restart-proof — the globalThis set alone would alert
    // again after a reload).
    try {
      const raw = String(await storeFs(env).readFile(join(String(env?.runtimeDir ?? ""), RUNTIME_DIR, TIMEOUTS_FILE), "utf8"));
      if (raw.split("\n").some((line: string) => line.includes(`"cardId":"${cardId}"`) && (setId === "" || line.includes(`"setId":"${setId}"`)))) {
        alertClaims.add(key);
        return;
      }
    } catch {
      // no file yet: nothing claimed
    }
    alertClaims.add(key);
    const callTool = boardCallTool(env);
    let commentAttempted = false;
    try {
      if (!callTool) throw new Error("no board client (URL undiscovered)");
      const card = await callTool("get_card", { board_id: env?.boardId ?? null, card_id: cardId });
      const fromList = String(card?.list_id ?? "");
      const swimlane = String(card?.swimlane_id ?? "");
      if (fromList === "") throw new Error("get_card answered no list_id");
      const cfg = await readConfig(env);
      const boardCfg = env?.config?.board && typeof env.config.board === "object" ? env.config.board : {};
      const wanted = typeof boardCfg.timeoutListTitle === "string" && boardCfg.timeoutListTitle !== "" ? boardCfg.timeoutListTitle : cfg.board.timeoutListTitle;
      const listed = await callTool("list_lists", { board_id: env?.boardId ?? null });
      const lists = Array.isArray(listed) ? listed : Array.isArray(listed?.lists) ? listed.lists : [];
      const target = lists.find((l: any) => String(l?.title ?? "") === wanted && String(l?.swimlane_id ?? "") === swimlane);
      if (target) {
        await callTool("move_card", { board_id: env?.boardId ?? null, card_id: cardId, from_list_id: fromList, to_list_id: target.id ?? target._id ?? "" });
      }
      commentAttempted = true;
      await callTool("add_comment", { board_id: env?.boardId ?? null, card_id: cardId, comment: timeoutCommentBody(info) });
      if (!target) {
        await queueTimeoutRow(env, info, `no ${wanted} list in the card's swimlane`);
        return;
      }
      await appendTimeoutRow(env, info, String(info?.reason ?? "dead-run verdict — Timeout board leg ran"), false);
    } catch (err: any) {
      await queueTimeoutRow(env, info, String(err?.message ?? err?.code ?? "board leg failed"));
      if (!commentAttempted && callTool) {
        // The on-card marker is best-effort once: its failure falls to the
        // row (already written), never to a retry.
        try {
          await callTool("add_comment", { board_id: env?.boardId ?? null, card_id: cardId, comment: timeoutCommentBody(info) });
        } catch {
          // the row is the triage mechanism; the comment supplements it
        }
      }
    }
  } catch (err: any) {
    // The outer catch keeps the never-throw law: even a config/read surprise
    // degrades to the row it can still write.
    logNote(env, `dead-run board leg failed for ${cardId || "?"}: ${String(err?.message ?? err)}`);
    await queueTimeoutRow(env, info, String(err?.message ?? err));
  }
}

export async function recordAwaitingAnswer(env: any, info: any): Promise<void> {
  // The C10 breach procedure's stop record, transport re-homed here (the
  // awaiting-answers.jsonl row shape: {at, cardId, sessionID, questionExcerpt,
  // reason} — the boards skill owns the vocabulary, this leg only appends).
  // A failing append degrades to a log line, never a throw (the breach
  // procedure is one pass).
  await appendJsonlRow(env, AWAITING_FILE, {
    at: localIso(nowOf(env)),
    cardId: info?.cardId ?? null,
    sessionID: info?.sessionID ?? null,
    questionExcerpt: info?.questionExcerpt ?? null,
    reason: info?.reason ?? "question unanswered past the window — recorded on the card",
  });
}

export async function alertDeadRuns(env: any, rows: any[]): Promise<void> {
  // The verdict trigger (C07 row 4's plugin side): rows whose status reads
  // dead get the alert + board legs ONCE per card (the alertedAt stamp keeps
  // a re-run tick silent); live and ended rows fire nothing. Alert after the
  // board leg, the D11 order kept: a dead board still rings, a dead HA never
  // disturbs the forensics.
  for (const row of Array.isArray(rows) ? rows : []) {
    try {
      if (row?.status !== "dead" || row?.alertedAt != null) continue;
      const info = {
        cardId: String(row.cardId ?? ""),
        sessionID: String(row.sessionID ?? ""),
        setId: String(row.setId ?? ""),
        reason: "dead-run verdict (terminal record + stale lastSeen + no successor)",
      };
      await moveCardToTimeout(env, info);
      await sendDeadRunAlert(env, info);
      await storeRowStamp(env, row);
    } catch (err: any) {
      logNote(env, `dead-run alert pass degraded for ${String(row?.cardId ?? "?")}: ${String(err?.message ?? err)}`);
    }
  }
}

async function storeRowStamp(env: any, row: any): Promise<void> {
  // The alertedAt stamp is written through the store's own atomic verb (the
  // tmp+rename discipline); a failed stamp costs a re-alert next pass, and
  // the durable row claim usually catches it first. The row is RE-READ under
  // its identity and stamped only while it is still the same dead run: the
  // MAJOR-C trigger runs passes live alongside claims, and a stale-snapshot
  // write here would lost-update-overwrite a just-healed takeover (dead copy
  // resurrected over the live row). A moved row needs no stamp — the alert
  // already fired for it, and the new run earns its own verdict.
  const fresh = await readRowSync(env, String(row?.cardId ?? ""));
  if (!fresh || fresh.status !== "dead" || String(fresh.setId ?? "") !== String(row?.setId ?? "")) return;
  await writeRunRow(env, { ...fresh, alertedAt: nowOf(env), at: localIso(nowOf(env)) });
}
