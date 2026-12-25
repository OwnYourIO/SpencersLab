// card-runner detect leg — the RENDERING family (cf-140 C12 CARD.yaml dump
// refresh, split out of detect.ts at C22 as a zero-behaviour move: every body
// below is byte-identical to the pre-split leg). The schema-home shape: the
// 17-key get_card_details payload rendered in stored order under the provenance
// header block; the contract's single home is the wekan-mcp skill's Card
// details block section — cited here, never restated.
//
// Star shape (C21): imports the core leg + the barrel's rowStamp seam, never a
// sibling detection leg. No module-scope side effects: every cross-module read
// defers to call time.
//
// CLOCK LAW: the collected stamp flows through rowStamp (the barrel's seam) —
// a recorded value, never subtracted here; no Date.now() appears in this module.
import { dirname, join } from "node:path";
import { logNote, storeFs } from "./core.ts";
import { rowStamp } from "./index.ts";

export async function rewriteCardYaml(env: any, cardId: string, planDir: string, dumpFile: string, doc: any): Promise<void> {
  // The card dump REFRESH (the C05 refresh rule; the contract's single
  // home is the wekan-mcp skill's Card details block section — cited,
  // never restated): the schema-home shape — the 17-key get_card_details
  // payload in stored order under the provenance header block — rendered
  // from the read payload the leg had in hand. The earlier second format
  // (a projection-key dump into the single-home file) was the M4 finding:
  // a run woken by the forward line found its kickoff dump re-shaped, and
  // the target was CARD.yaml regardless of row kind, clobbering the
  // claimed card's dump on a grouped sibling. The tracked row carries the
  // dump file (the C05 home rule: the claimed card is CARD.yaml, each
  // grouped sibling is CARD-AD-<cardNumber>.yaml in the same folder) — a
  // sibling refresh rewrites only its own file (the refresh rule: never
  // reorder or drop a group's other dumps). The one-line forward NAMES
  // the file, the payload stays server-side — M6's never-paste law binds
  // the PROMPT line, not this file. Degrade-safe: a missing plan folder
  // costs a line, never a throw — the join that resolves it lives in the
  // run-registry leg (C14: ONE join module, the tick's enrich pass fills
  // planDir/dumpFile from the run row).
  if (typeof planDir !== "string" || planDir === "") {
    logNote(env, `CARD.yaml rewrite skipped for ${cardId}: no plan folder on the tracked row (the C05 resolution interim — C14 re-points the join)`);
    return;
  }
  const file = dumpFile !== "" ? dumpFile : "CARD.yaml";
  const isSibling = file !== "CARD.yaml";
  const fsx = storeFs(env);
  const target = join(planDir, file);
  try {
    await fsx.mkdir(dirname(target), { recursive: true });
    const writer = "card-runner (the C12 detection leg)";
    const lines: string[] = [
      "# CARD.yaml — the board card this run holds, rendered from get_card_details",
      "# Schema home: skills/wekan/wekan-mcp/SKILL.md (CARD.yaml schema section).",
      "# Snapshot, never a freeze: the card can change while the run continues, and no",
      "# mid-session refresh can close that gap. Read this for the request text; re-read",
      "# the live card before any board write.",
      `# collected: ${rowStamp(env)}, from get_card_details via ${writer}`,
      `# writer: ${writer}   role: ${isSibling ? "grouped sibling (inbound related-to to CARD.yaml)" : "claimed card of this run"}`,
    ];
    if (isSibling) lines.push("# sibling: one dump per card of the group (C05 home rule) - this card rides CARD.yaml's run");
    lines.push(...renderCardPayload(doc));
    await fsx.writeFile(target, lines.join("\n") + "\n");
  } catch (err: any) {
    logNote(env, `CARD.yaml rewrite degraded for ${cardId}: ${String(err?.message ?? err)}`);
  }
}

function renderRawValue(v: any): string {
  // The custom-field raw value: raw means raw (the schema's field
  // semantics — no re-derivation); null is the unset shape, a string is
  // quoted (the combined slug line quotes as any other string), a number
  // rides bare.
  if (v == null) return "null";
  if (typeof v === "boolean") return v ? "true" : "false";
  if (typeof v === "number") return String(v);
  return JSON.stringify(String(v));
}

function renderCardPayload(doc: any): string[] {
  // The 17-key get_card_details payload, rendered in stored order under
  // the header block (the schema-home shape — the contract is the skill
  // section, cited in rewriteCardYaml). The tolerant read is the house
  // decode law: the seam may hand the tool's snake_case payload or the
  // v12.99 REST card document (the projection law's fixture vocabulary),
  // and the render carries the schema shape either way — an absent key
  // degrades to its unset shape, never a re-derivation from another field
  // (the field semantics: no other field's value is re-derived here) and
  // never a throw.
  const d = doc && typeof doc === "object" ? doc : {};
  const bareOrNull = (v: any): string => (v == null ? "null" : String(v));
  const quotedOrNull = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  const listIds = Array.isArray(d.label_ids) ? d.label_ids : Array.isArray(d.labelIds) ? d.labelIds : [];
  const labels = d.labels && typeof d.labels === "object" && !Array.isArray(d.labels) ? d.labels : {};
  const customFields: Record<string, any> = {};
  if (d.custom_fields && typeof d.custom_fields === "object" && !Array.isArray(d.custom_fields)) {
    for (const [k, v] of Object.entries(d.custom_fields)) customFields[k] = v;
  } else if (Array.isArray(d.customFields)) {
    for (const e of d.customFields) if (e && typeof e === "object" && e.name != null) customFields[String(e.name)] = e.value;
  }
  const stack = Array.isArray(d.slug_stack) ? d.slug_stack : [];
  const checklists = Array.isArray(d.checklists) ? d.checklists : [];
  const deps = Array.isArray(d.dependencies) ? d.dependencies : [];
  const lines: string[] = [
    `id: ${bareOrNull(d.id ?? d._id)}`,
    `card_number: ${bareOrNull(d.card_number ?? d.cardNumber)}`,
    `title: ${quotedOrNull(d.title)}`,
  ];
  const description = d.description == null ? "" : String(d.description);
  lines.push("description: |");
  if (description !== "") {
    for (const dl of description.split("\n")) lines.push(`  ${dl}`);
  }
  lines.push(
    `list_id: ${bareOrNull(d.list_id ?? d.listId)}`,
    `swimlane_id: ${bareOrNull(d.swimlane_id ?? d.swimlaneId)}`,
    `archived: ${d.archived === true ? "true" : "false"}`,
    `sort: ${bareOrNull(d.sort)}`,
    `parent_id: ${bareOrNull(d.parent_id ?? d.parentId)}`,
    `label_ids: [${listIds.map((v: any) => String(v)).join(", ")}]`,
  );
  const labelEntries = Object.entries(labels);
  if (labelEntries.length === 0) {
    lines.push("labels: {}");
  } else {
    lines.push("labels:");
    for (const [lid, lname] of labelEntries) lines.push(`  ${String(lid)}: ${JSON.stringify(String(lname))}`);
  }
  const cfEntries = Object.entries(customFields);
  if (cfEntries.length === 0) {
    lines.push("custom_fields: {}");
  } else {
    lines.push("custom_fields:");
    for (const [name, value] of cfEntries) lines.push(`  ${JSON.stringify(String(name))}: ${renderRawValue(value)}`);
  }
  lines.push(
    `slug_stack: [${stack.map((v: any) => JSON.stringify(String(v))).join(", ")}]`,
    `current_slug: ${quotedOrNull(d.current_slug)}`,
    ...renderChecklists(checklists),
    ...renderDependencies(deps),
    ...renderComments(d.comments),
  );
  return lines;
}

function renderChecklists(checklists: any[]): string[] {
  // EVERY checklist, items in stored order with tick state — a genuinely
  // empty items list renders as `items: []` (the fail-the-call ruling
  // upstream means an empty list can only mean no items).
  const bare = (v: any): string => (v == null ? "null" : String(v));
  const quoted = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  if (checklists.length === 0) return ["checklists: []"];
  const out: string[] = ["checklists:"];
  for (const cl of checklists) {
    const c = cl && typeof cl === "object" ? cl : {};
    out.push(`  - id: ${bare(c.id ?? c._id)}`);
    out.push(`    title: ${quoted(c.title)}`);
    const items = Array.isArray(c.items) ? c.items : [];
    if (items.length === 0) {
      out.push("    items: []");
      continue;
    }
    out.push("    items:");
    for (const it of items) {
      const i = it && typeof it === "object" ? it : {};
      out.push(`      - title: ${quoted(i.title)}`);
      out.push(`        finished: ${i.finished === true || i.isFinished === true ? "true" : "false"}`);
    }
  }
  return out;
}

function renderDependencies(deps: any[]): string[] {
  // The card's own stored edges, exactly {to_id, type, color} (the
  // schema's dependency sub-shape; the REST document's targetId rides the
  // tolerant union).
  const bare = (v: any): string => (v == null ? "null" : String(v));
  const quoted = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  if (deps.length === 0) return ["dependencies: []"];
  const out: string[] = ["dependencies:"];
  for (const dp of deps) {
    const e = dp && typeof dp === "object" ? dp : {};
    out.push(`  - to_id: ${bare(e.to_id ?? e.targetId)}`);
    out.push(`    type: ${bare(e.type)}`);
    out.push(`    color: ${quoted(e.color)}`);
  }
  return out;
}

function renderComments(comments: any): string[] {
  // The 17th key (cf-169 D2/D4/D5b), nested after the dependencies lines:
  // stored order = the payload's key order, so a refresh never re-shapes the
  // dump below the schema home. A value that is absent or not an object (the
  // malformed read) renders NO lines at all — the unset shape — so a pre-cf-169
  // (`:v162`-era) read never gains a fabricated block and its tracked dump
  // stays byte-identical across refreshes. The camel REST document's flat
  // comment array rides the same leg with null metadata (that read carries no
  // cap report), rather than dropping the ids it does carry. The quoting
  // follows the renderChecklists idiom: the shape is the schema home's, never
  // this renderer's choice, and the spelling twins stay tolerant.
  if (comments == null || typeof comments !== "object") return [];
  const bare = (v: any): string => (v == null ? "null" : String(v));
  const quoted = (v: any): string => (v == null ? "null" : JSON.stringify(String(v)));
  const items: any[] = Array.isArray(comments) ? comments : Array.isArray(comments.items) ? comments.items : [];
  const out: string[] = ["comments:"];
  if (items.length === 0) {
    out.push("  items: []");
  } else {
    out.push("  items:");
    for (const cm of items) {
      const c = cm && typeof cm === "object" ? cm : {};
      out.push(`    - id: ${bare(c.id ?? c._id)}`);
      out.push(`      comment: ${quoted(c.comment ?? c.text)}`);
      out.push(`      author_id: ${bare(c.author_id ?? c.userId ?? c.authorId)}`);
      out.push(`      author_name: ${quoted(c.author_name ?? c.authorName)}`);
      out.push(`      created_at: ${quoted(c.created_at ?? c.createdAt)}`);
      out.push(`      modified_at: ${quoted(c.modified_at ?? c.modifiedAt)}`);
    }
  }
  out.push(`  total: ${bare(comments.total)}`, `  overflow: ${bare(comments.overflow)}`, `  timestamps: ${quoted(comments.timestamps)}`);
  return out;
}
