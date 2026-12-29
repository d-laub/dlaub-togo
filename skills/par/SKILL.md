---
name: par
description: Use when the user activates parallel mode (/par, "massively parallel") or when a multi-domain task spans many independent modules, packages, or subsystems that would bottleneck a single agent's context or serial turn latency.
---

# Massively Parallel Mode (`par`)

## Overview

`par` activates a **3-tier hierarchical fan-out** that keeps the main agent thin while multiplying both planning/review throughput and execution throughput:

- **Tier 0 — Root Coordinator (Main Agent):** Discovers models from directives, locks shared contracts, partitions disjoint domains, fans out Tier 1 in parallel, and runs final integration.
- **Tier 1 — Domain Planner/Reviewers (`PLANNER_MODEL`):** Fanned out in parallel (one per domain). Each plans its domain, fans out Tier-2 executors even wider, reviews every executor diff, runs fix loops, and returns a verified summary.
- **Tier 2 — Leaf Executors (`EXECUTOR_MODEL`):** Fanned out in parallel across disjoint sub-tasks/files. Implement, run scoped tests, never spawn subagents.

**Core principle:** Violating the tier split under time pressure is how the main agent becomes the serial bottleneck. Fan out planning and reviewing to `PLANNER_MODEL`; fan out execution even wider to `EXECUTOR_MODEL`.

## When to Use

**Use `par` when:**
- The user invokes `/par` or asks for massively parallel execution.
- Work spans 3+ independent domains, packages, modules, or subsystems where each domain itself has multiple files/sub-tasks to plan, edit, and verify.
- Deep recon, brief authoring, or diff review across all domains would bloat the main agent's context window.

**Do NOT use `par` when:**
- The task touches 1–2 tightly coupled files (use normal inline work or a single subagent).
- Domains share heavy mutable state with no clean interface boundary yet (resolve the boundary first, then fan out).

## Step 1: Discover Models (Provider-Agnostic)

Never hardcode a provider's model names. Discover `PLANNER_MODEL` and `EXECUTOR_MODEL` before dispatching anything:

1. **Identify active runtime options:** Check the exact model identifiers accepted by your active subagent tool schema (e.g., Claude `opus`/`sonnet`/`haiku`, Gemini/Antigravity `Gemini Neon (Medium)`/`Gemini Helium (Medium)`, Codex/OpenAI `o3`/`gpt-5`/`gpt-5-mini`, etc.).
2. **Scan directive files in precedence order** (project-local overrides user-global; also check rules already loaded in your system prompt):
   - Project-local: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.claude/CLAUDE.md`, `.gemini/GEMINI.md`
   - User-global: `~/.agents/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`
3. **Match only the active runtime's models:**
   - Ignore model names belonging to other providers (e.g. ignore `Sonnet`/`Opus` when running in a Gemini runtime; ignore `Gemini ...` when running in Claude Code).
   - Extract the verbatim string assigned to **planner / orchestrator / architect / reviewer** → `PLANNER_MODEL`.
   - Extract the verbatim string assigned to **implementer / builder / executor / worker** → `EXECUTOR_MODEL`.
   - Honor explicit alias warnings in directives (e.g., if a directive says "do not use `flash`, use `Gemini Helium (Medium)`", pass the exact verbatim string).
4. **Apply clean fallbacks if directives omit a role for the active runtime:**
   - Missing `PLANNER_MODEL` → current session model (or strongest reasoning model available).
   - Missing `EXECUTOR_MODEL` → fastest capable mid-tier model available in the active runtime.
   - **Never omit the model parameter or pass `inherit` when dispatching `EXECUTOR_MODEL` from a `PLANNER_MODEL` parent** — that silently runs leaf workers on the expensive planner model.
5. **Announce the resolved pair once at activation:**
   `par models — Planner/Reviewer: <PLANNER_MODEL> | Executor: <EXECUTOR_MODEL> (source: <file or fallback>)`

## Step 2: Select Topology (Nested vs. 3-Wave Flat Fallback)

Choose based on an observable capability of your runtime:

- **If subagents CAN spawn subagents** (e.g., a subagent-enabled agent type like `self` or custom subagent with subagent tools): use **Nested 3-Tier Mode**.
  - Tier 0 spawns N Tier-1 Planner/Reviewers (`PLANNER_MODEL`) in one parallel turn.
  - Each Tier-1 agent plans its domain, spawns M Tier-2 Executors (`EXECUTOR_MODEL`) in one parallel turn, reviews each executor's diff, runs any fix loop, and reports back to Tier 0.
- **If subagents CANNOT spawn subagents** (runtime restricts subagent tools to the root agent): use **3-Wave Flat-Coordinated Mode**. Do NOT collapse planning or reviewing into Tier 0 — preserve the exact same fan-out in 3 parallel waves:
  - **Wave 1 (Plan fan-out):** Tier 0 spawns N read-only Planners (`PLANNER_MODEL`) in parallel. Each inspects its domain and writes a concrete task-list file (`<scratch>/plan-<domain>.md`) containing disjoint Tier-2 sub-tasks (exact files, interfaces, verification commands).
  - **Wave 2 (Execute fan-out):** Tier 0 reads the task-list files and spawns all N×M Executors (`EXECUTOR_MODEL`) in parallel across disjoint files/worktrees.
  - **Wave 3 (Review fan-out):** Tier 0 spawns N Reviewers (`PLANNER_MODEL`) in parallel (one per domain) to review their domain's executor diffs against the domain plan and emit fix specs if needed → targeted fix wave (`EXECUTOR_MODEL`) → re-review (`PLANNER_MODEL`).

## Step 3: Tier Contracts

### Tier 0 — Root Coordinator (Main Agent)

Tier 0 stays thin. Its job is **partitioning, contracts, fan-out, and final integration** — never deep domain recon, per-file planning, or line-by-line diff review.

1. **Discover models** (Step 1).
2. **Handle foundational blockers first (Wave 0, only if needed):** If all domains depend on a new shared interface/helper (e.g., `core/logging.py`), land and review that single contract first before fanning out domains.
3. **Protect shared files:** No two parallel domains may edit the same file. Shared registries, root manifests (`pyproject.toml`, `Cargo.toml`), or index files are owned exclusively by Tier 0 at integration (or frozen in Wave 0).
4. **Isolate workspaces:** Give each domain either strictly disjoint directories (when builds/tests do not collide) or its own isolated workspace/git worktree (e.g. `Workspace="branch"`/`"share"` or `.claude/worktrees/<domain>`). Inside a domain, Tier-2 executors with strictly disjoint files may share Tier 1's workspace (`inherit`); if Tier 1 gives Tier-2 executors isolated sub-workspaces, Tier 1 must integrate/merge their changes into its domain workspace before returning.
5. **Dispatch all Tier-1 Planner/Reviewers in a single parallel turn** using the required brief template below.
6. **Integrate & verify:** After all Tier-1 domains return verified, merge branches/worktrees, apply any Tier-0-owned shared-file wiring, run the full verification suite (tests, typecheck, lint), and optionally dispatch one final whole-branch integration reviewer on `PLANNER_MODEL`.

### Tier 1 — Domain Planner / Reviewer (`Model = PLANNER_MODEL`)

Every Tier-1 dispatch brief MUST include these fields verbatim:

```markdown
Role: Domain Planner & Reviewer for <domain>
Mode: <Nested 3-tier | Wave 1 Planner only (flat fallback)>

1. Resolved Models (MUST pass explicitly — never rely on inherit for executors):
   - Planner/Reviewer: <PLANNER_MODEL>
   - Executor: <EXECUTOR_MODEL>
2. Owned Scope: <exact directories/files and workspace/worktree path>
3. Shared Contract & Forbidden Files:
   - Interfaces to conform to: <exact signatures or contract file path>
   - DO NOT EDIT: <shared files owned by Tier 0, e.g. src/registry.py>
4. Fan-Out Execution (Nested mode):
   - Inspect your domain and decompose it into disjoint, parallelizable sub-tasks.
   - Dispatch Tier-2 Executors in parallel using Model="<EXECUTOR_MODEL>".
   - Enforce depth cap: every Tier-2 Executor MUST be instructed NOT to spawn subagents.
5. Mandatory Review Gate:
   - Review every Tier-2 Executor's diff (spec compliance + code quality + test evidence).
   - Never trust self-reported test results without checking the diff and verification output.
   - Run targeted fix loops on <EXECUTOR_MODEL>; escalate to <PLANNER_MODEL> only if an executor critically fails.
6. Return Contract:
   - Return ONLY: status (DONE/BLOCKED), commit/changed-file list, verified test summary, and any integration notes for Tier 0.
```

### Tier 2 — Leaf Executor (`Model = EXECUTOR_MODEL`)

Every Tier-2 dispatch brief MUST include:
- Exact owned files (disjoint from sibling executors in the same domain).
- Exact task spec + shared contract signatures.
- Exact scoped verification command to run before reporting.
- Explicit **no-subagents rule**: "Do NOT spawn subagents (no helpers, no reviewers). Depth cap is 2."
- Compact return contract: status, changed files/commits, test output summary, blockers.

## Quick Reference

| Tier | Role | Model | Owns | Forbidden |
|---|---|---|---|---|
| **0** | Root Coordinator | Session / `PLANNER_MODEL` | Model discovery, Wave 0 blockers, domain partitioning, shared files, final merge & full verification | Deep multi-domain recon, writing per-file briefs, hand-editing domain code, reviewing every task diff inline |
| **1** | Domain Planner / Reviewer | `PLANNER_MODEL` | Domain recon, sub-task decomposition, Tier-2 parallel fan-out, diff review & fix loops | Editing sibling domains, editing Tier-0 shared files, omitting explicit `EXECUTOR_MODEL`, skipping review |
| **2** | Leaf Executor | `EXECUTOR_MODEL` | Scoped edits + scoped tests on disjoint files | Spawning any subagents (depth cap = 2), editing outside assigned files |

## Common Rationalizations

| Excuse | Reality |
|---|---|
| "Flattening to 1 tier saves overhead under a deadline" | Flattening pushes all recon, brief-writing, and diff review into Tier 0's single context — making Tier 0 the serial bottleneck. Fan out Tier 1 in parallel. |
| "I'll do the recon and write all task briefs myself first" | Tier 0 scanning 50 files across 6 packages burns context and serial latency. Delegate domain recon and sub-task planning to parallel Tier-1 planners. |
| "I'll review all the diffs myself as coordinator" | Reviewing N×M diffs inline stalls Tier 0 and pollutes context. Each Tier-1 planner reviews its own domain's executors in parallel. |
| "Pass `inherit` so subagents pick the right model" | `inherit` copies the parent's model. A `PLANNER_MODEL` Tier-1 agent spawning executors with `inherit` silently wastes `PLANNER_MODEL` on leaf edits. Always pass exact verbatim model strings. |
| "Skip review — the changes are straightforward and we're short on time" | Unreviewed parallel edits compound subtle contract mismatches across domains, costing more time at integration than a parallel Tier-1 review takes. |
| "Let each domain edit `registry.py` / `pyproject.toml`" | Concurrent edits to a shared file cause write races and merge conflicts. Freeze shared interfaces in Wave 0 or wire shared files atomically in Tier 0. |
| "Let executors spawn helpers if their task is big" | Unbounded recursion causes latency, cost, and file-collision explosions. Hard depth cap = 2; if a sub-task is too big, Tier 1 splits it before dispatching. |

## Red Flags — STOP and Re-Align

- Tier 0 is reading dozens of domain files or authoring per-file briefs for every module.
- Tier 0 is dispatching leaf implementers directly across 3+ domains without Tier-1 Planner/Reviewers.
- Any dispatch omits the explicit `Model` argument or passes `inherit` across a tier boundary.
- A model string from another provider's directive file (e.g., Claude model in a Gemini runtime) is used.
- Two parallel agents have overlapping file ownership.
- A Tier-2 executor spawns a subagent.

## Common Mistakes

- **Wrong-provider model string:** Reading `CLAUDE.md` in a Gemini runtime (or vice versa) and passing an invalid model name. Always filter directive hits against the active runtime's valid model list.
- **Forgetting subagent-capable type for Tier 1:** In nested mode, spawning Tier 1 with a read-only or leaf-only subagent type that lacks subagent tools. Verify Tier 1's agent type can spawn subagents; if the runtime forbids nesting, switch to 3-Wave Flat-Coordinated Mode.
- **Skipping Wave 0 for shared dependencies:** Fanning out N domains before a new shared helper/interface exists causes N incompatible guesses. Land the shared contract first, then fan out.
