import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import crypto from "node:crypto";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const PLAN_APPROVED_CHANNEL = "plannotator:plan-approved";
const THINKING_LEVELS = ["off", "minimal", "low", "medium", "high", "xhigh", "max"];

type RouteChoice = { role: string; model: string; thinking: string };
type PolicyRole = {
  model: string;
  thinking: string;
  tools: string[];
  writer: boolean;
};
type Policy = {
  version: number;
  implementationModels: string[];
  roles: Record<string, PolicyRole>;
};
type Approval = {
  cwd?: string;
  planFilePath?: string;
  planContent?: string;
  feedback?: string;
};

function sha256Text(text: string): string {
  return crypto.createHash("sha256").update(text, "utf8").digest("hex");
}

function splitModel(model: string): { provider: string; id: string; base: string } {
  const colon = model.indexOf(":");
  const base = colon >= 0 ? model.slice(0, colon) : model;
  const slash = base.indexOf("/");
  if (slash <= 0 || slash === base.length - 1) throw new Error(`invalid model route '${model}'`);
  return { provider: base.slice(0, slash), id: base.slice(slash + 1), base };
}

function modelBase(model: string): string {
  return splitModel(model).base;
}

function excludedModel(model: string): boolean {
  let parsed: { provider: string; id: string };
  try {
    parsed = splitModel(model);
  } catch {
    return true;
  }
  return parsed.provider === "opencode-go" && /luna/i.test(parsed.id);
}

function isModelAvailable(ctx: ExtensionContext, model: string): boolean {
  let parsed: { provider: string; id: string };
  try {
    parsed = splitModel(model);
  } catch {
    return false;
  }
  const available = ctx.modelRegistry.getAvailable();
  return available.some((entry) => entry.provider === parsed.provider && entry.id === parsed.id);
}

function readPolicy(): Policy {
  const agentDir = process.env.PI_CODING_AGENT_DIR || path.join(os.homedir(), ".pi", "agent");
  const file = path.join(agentDir, "pi-routing.json");
  const policy = JSON.parse(fs.readFileSync(file, "utf8"));
  if (!policy || policy.version !== 1 || !policy.roles || typeof policy.roles !== "object" || !Array.isArray(policy.implementationModels)) {
    throw new Error(`invalid Pi routing policy at ${file}`);
  }
  return policy as Policy;
}

function resolveRoleRoute(policy: Policy, ctx: ExtensionContext, roleName: string, selected?: { model: string; thinking?: string }): RouteChoice {
  const role = policy.roles[roleName];
  if (!role) throw new Error(`unknown role '${roleName}'`);
  if (!Array.isArray(role.tools) || role.tools.length === 0) throw new Error(`role '${roleName}' has no tool policy`);
  const model = selected?.model ? modelBase(selected.model) : modelBase(role.model);
  const thinking = selected?.thinking ?? role.thinking;
  if (!THINKING_LEVELS.includes(thinking)) throw new Error(`unsupported thinking level '${thinking}'`);
  if (excludedModel(model)) throw new Error(`model '${model}' is not approved for implementation`);
  if (selected?.model && model !== modelBase(role.model) && !policy.implementationModels.includes(model)) {
    throw new Error(`model '${model}' is not an approved implementation model`);
  }
  if (!selected?.model && model !== modelBase(role.model)) throw new Error(`role '${roleName}' is not configured for model '${model}'`);
  if (!isModelAvailable(ctx, model)) throw new Error(`model '${model}' is unavailable in the current model registry`);
  return { role: roleName, model, thinking };
}

function inside(root: string, target: string): boolean {
  return target === root || target.startsWith(root + path.sep);
}

function writeRealPath(target: string): string {
  const absolute = path.resolve(target);
  let current = absolute;
  for (;;) {
    try {
      const real = fs.realpathSync.native(current);
      const tail = path.relative(current, absolute);
      return tail ? path.join(real, tail) : real;
    } catch (error: any) {
      try {
        const stat = fs.lstatSync(current);
        if (stat.isSymbolicLink()) throw new Error("symlink target cannot be resolved");
      } catch (lstatError: any) {
        if (lstatError?.code !== "ENOENT") throw lstatError;
      }
      const parent = path.dirname(current);
      if (parent === current) throw error;
      current = parent;
    }
  }
}

function projectPath(cwd: string): string {
  return fs.realpathSync.native(path.resolve(cwd));
}

function resolvePlanFile(cwd: string, filePath: string): { lexical: string; real: string; rel: string } {
  if (typeof filePath !== "string" || !filePath.trim()) throw new Error("plan file path is missing");
  const project = projectPath(cwd);
  const lexical = path.resolve(project, filePath);
  if (!inside(project, lexical)) throw new Error("plan file is outside the project");
  const rel = path.relative(project, lexical);
  if (rel.split(path.sep).includes(".git")) throw new Error("plan file cannot be inside .git");
  if (!/\.(md|mdx)$/i.test(lexical)) throw new Error("plan file must be a Markdown file");
  const real = writeRealPath(lexical);
  if (!inside(project, real)) throw new Error("plan file resolves outside the project");
  const realRel = path.relative(project, real);
  if (realRel.split(path.sep).includes(".git")) throw new Error("plan file cannot resolve inside .git");
  return { lexical: path.join(project, rel), real, rel: rel.split(path.sep).join("/") };
}

function buildPlanContinuation(item: {
  planRel: string;
  cwd: string;
  planContent: string;
  feedback?: string;
  route: RouteChoice;
}): string {
  return [
    `Plannotator approved plan ${item.planRel} for ${item.cwd}.`,
    item.feedback ? `User feedback: ${item.feedback}` : "",
    `Selected implementation route: ${item.route.role} — ${item.route.model} (${item.route.thinking}).`,
    "Continue in this same session without creating a new session or switching the Lead model. Read the approved plan file and carry out its unchecked steps and verification, delegating implementation to the selected role as appropriate.",
    "--- approved plan content ---",
    item.planContent,
    "--- end approved plan content ---",
  ]
    .filter(Boolean)
    .join("\n");
}

export default function plannotatorHandoffExtension(pi: ExtensionAPI) {
  let ctxRef: ExtensionContext | undefined;
  let activeSessionId: string | undefined;
  let generation = 0;
  const queue: Approval[] = [];
  const seen = new Set<string>();
  let processing = false;

  function notify(ctx: ExtensionContext, message: string, type: "info" | "warning" | "error" = "info") {
    try {
      if (ctx.hasUI) ctx.ui.notify(message, type);
    } catch {
      // Notifications do not affect handoff correctness.
    }
  }

  function writeRoles(policy: Policy): [string, PolicyRole][] {
    const entries = Object.entries(policy.roles).filter(([, role]) => role?.writer);
    return entries.sort((a, b) => {
      const left = a[0] === "worker" ? 0 : 1;
      const right = b[0] === "worker" ? 0 : 1;
      return left - right;
    });
  }

  function approvedModels(policy: Policy, ctx: ExtensionContext): string[] {
    const models: string[] = [];
    for (const raw of policy.implementationModels) {
      let base: string;
      try {
        base = modelBase(String(raw));
      } catch {
        continue;
      }
      if (models.includes(base) || excludedModel(base)) continue;
      if (!isModelAvailable(ctx, base)) continue;
      models.push(base);
    }
    return models;
  }

  function defaultRouteFor(ctx: ExtensionContext, policy: Policy, roleName: string): RouteChoice | undefined {
    try {
      const route = resolveRoleRoute(policy, ctx, roleName);
      if (!policy.implementationModels.includes(route.model)) return undefined;
      return route;
    } catch {
      return undefined;
    }
  }

  async function chooseRoute(ctx: ExtensionContext, policy: Policy): Promise<RouteChoice | undefined> {
    const roles = writeRoles(policy);
    const defaults: { label: string; choice: RouteChoice }[] = [];
    for (const [roleName] of roles) {
      const choice = defaultRouteFor(ctx, policy, roleName);
      if (choice) defaults.push({ label: `Default ${roleName} — ${choice.model} (${choice.thinking})`, choice });
    }
    const models = approvedModels(policy, ctx);
    if (defaults.length === 0 && models.length === 0) {
      throw new Error("no approved implementation model is available; refusing any automatic fallback");
    }
    if (!ctx.hasUI) {
      if (defaults.length === 0) throw new Error("no writer role default is available; refusing any automatic fallback");
      return defaults[0].choice;
    }
    const customLabel = "Custom model and thinking…";
    const cancelLabel = "Cancel — do not start this plan";
    const options = [...defaults.map((entry) => entry.label), ...(models.length > 0 ? [customLabel] : []), cancelLabel];
    let selected: string | undefined;
    try {
      selected = await ctx.ui.select("Plannotator approved a plan. Choose the execution route for this same session:", options);
    } catch (error) {
      throw new Error(`route selection failed: ${String(error)}`);
    }
    if (!selected || selected === cancelLabel) return undefined;
    const preset = defaults.find((entry) => entry.label === selected);
    if (preset) {
      const verified = resolveRoleRoute(policy, ctx, preset.choice.role, { model: preset.choice.model, thinking: preset.choice.thinking });
      if (verified.model !== preset.choice.model || verified.thinking !== preset.choice.thinking) throw new Error("selected route changed during validation");
      return verified;
    }
    if (selected !== customLabel) throw new Error("unrecognized route selection");
    let modelChoice: string | undefined;
    try {
      modelChoice = await ctx.ui.select("Choose an approved implementation model:", models);
    } catch (error) {
      throw new Error(`model selection failed: ${String(error)}`);
    }
    if (!modelChoice) return undefined;
    if (!models.includes(modelChoice)) throw new Error("selected model is not an approved, available implementation model");
    let thinkingChoice: string | undefined;
    try {
      thinkingChoice = await ctx.ui.select(`Choose thinking level for ${modelChoice}:`, THINKING_LEVELS);
    } catch (error) {
      throw new Error(`thinking selection failed: ${String(error)}`);
    }
    if (!thinkingChoice) return undefined;
    if (!THINKING_LEVELS.includes(thinkingChoice)) throw new Error("selected thinking level is not valid");
    const roleName = roles.find(([, role]) => modelBase(role.model) === modelChoice)?.[0] ?? defaults[0]?.choice.role ?? roles[0]?.[0];
    if (!roleName) throw new Error("no writer role is configured for the selected model");
    return resolveRoleRoute(policy, ctx, roleName, { model: modelChoice, thinking: thinkingChoice });
  }

  async function processApproval(approval: Approval, ctx: ExtensionContext, myGeneration: number, mySessionId: string): Promise<"ok" | "stop"> {
    const stillActive = () => myGeneration === generation && activeSessionId === mySessionId && ctxRef === ctx && ctx.sessionManager.getSessionId() === mySessionId;
    if (!stillActive()) return "stop";
    const policy = readPolicy();
    const project = projectPath(ctx.cwd);
    if (approval.cwd && path.resolve(approval.cwd) !== project) throw new Error("approval belongs to a different working directory");
    const resolved = resolvePlanFile(project, String(approval.planFilePath ?? ""));
    let stat: fs.Stats;
    try {
      stat = fs.statSync(resolved.real);
    } catch {
      throw new Error("approved plan file does not exist");
    }
    if (!stat.isFile()) throw new Error("approved plan path is not a regular file");
    const planContent = fs.readFileSync(resolved.real, "utf8");
    if (typeof approval.planContent === "string" && sha256Text(planContent) !== sha256Text(approval.planContent)) {
      throw new Error("approved plan content does not match the plan file on disk");
    }
    const route = await chooseRoute(ctx, policy);
    if (!stillActive()) return "stop";
    if (!route) {
      notify(ctx, "Plan handoff cancelled; the current session and model were not changed.", "info");
      return "stop";
    }
    const verified = resolveRoleRoute(policy, ctx, route.role, { model: route.model, thinking: route.thinking });
    const message = buildPlanContinuation({
      planRel: resolved.rel,
      cwd: project,
      planContent,
      feedback: typeof approval.feedback === "string" ? approval.feedback : undefined,
      route: verified,
    });
    try {
      if (ctx.isIdle()) pi.sendUserMessage(message);
      else pi.sendUserMessage(message, { deliverAs: "followUp" });
    } catch (error) {
      throw new Error(`could not start the approved plan in this session: ${String(error)}`);
    }
    notify(ctx, `Plan approved; continuing in the current session with route ${verified.role} (${verified.model}, ${verified.thinking}). The Lead session and model were not changed.`, "info");
    return "ok";
  }

  async function processQueue() {
    if (processing) return;
    processing = true;
    try {
      while (queue.length > 0) {
        const approval = queue.shift()!;
        const ctx = ctxRef;
        const mySession = activeSessionId;
        if (!ctx || !mySession) break;
        const myGeneration = generation;
        try {
          const outcome = await processApproval(approval, ctx, myGeneration, mySession);
          if (outcome === "stop" && generation === myGeneration) queue.length = 0;
        } catch (error) {
          if (generation === myGeneration) {
            const message = error instanceof Error ? error.message : String(error);
            if (ctxRef && activeSessionId) {
              notify(ctxRef, `Plannotator plan handoff stopped: ${message}`, "error");
              if (queue.length > 0) notify(ctxRef, `${queue.length} queued plan approval(s) were discarded after an error.`, "warning");
            }
            queue.length = 0;
          }
        }
      }
    } finally {
      processing = false;
      if (queue.length > 0) void processQueue();
    }
  }

  pi.on("session_start", (_event, ctx) => {
    generation += 1;
    queue.length = 0;
    ctxRef = ctx;
    activeSessionId = ctx.sessionManager.getSessionId();
  });

  pi.on("session_shutdown", (_event, ctx) => {
    if (ctx.sessionManager.getSessionId() !== activeSessionId) return;
    generation += 1;
    queue.length = 0;
    ctxRef = undefined;
    activeSessionId = undefined;
  });

  pi.events.on(PLAN_APPROVED_CHANNEL, (approval: Approval) => {
    const ctx = ctxRef;
    if (!ctx || !activeSessionId) return;
    let planPath = "";
    try {
      planPath = resolvePlanFile(projectPath(ctx.cwd), String(approval?.planFilePath ?? "")).lexical;
    } catch {
      planPath = String(approval?.planFilePath ?? "");
    }
    const key = sha256Text(`${planPath}\0${sha256Text(String(approval?.planContent ?? ""))}\0${String(approval?.feedback ?? "")}`);
    if (seen.has(key)) return;
    seen.add(key);
    if (seen.size > 500) {
      const first = seen.values().next().value;
      if (first !== undefined) seen.delete(first);
    }
    queue.push(approval);
    void processQueue();
  });
}
