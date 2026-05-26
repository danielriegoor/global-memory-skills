---
name: global-memory
description: Use when the user asks for persistent memory, project onboarding, cross-project context, Graphify, Obsidian, Mem-style recall, session capture, decision promotion, or standardizing agent context for current or future Codex projects.
---

# Global Memory

Use this skill to manage user-level project memory for Codex without coupling the memory to any single repository. The goal is reusable context architecture: local project truth stays local, while global memory stores preferences, project indexes, durable decisions, and compact session summaries.

## Core Rules

- Keep memory global and neutral. Do not copy project-specific UI, endpoints, schemas, credentials, or business rules into this skill.
- Treat the current repository, local AGENTS.md, and versioned docs as higher priority than global memory.
- Use global memory as an orientation layer, not as proof. Verify current facts in the active project before implementing.
- Do not capture secrets: `.env`, tokens, API keys, cookies, private URLs, service-role keys, database URLs, wallet IDs, webhook secrets, private keys, or raw credentials.
- Do not install hooks or automatic capture unless the user explicitly asks for that future version.
- Do not write into a project repository unless the user explicitly asks. Project adoption starts by writing only under `C:\Users\danyb\.codex\memories\global-memory`.

## Paths

- Skill: `C:\Users\danyb\.codex\skills\global-memory`
- Memory root: `C:\Users\danyb\.codex\memories\global-memory`
- Project cards: `C:\Users\danyb\.codex\memories\global-memory\projects`
- Decisions: `C:\Users\danyb\.codex\memories\global-memory\decisions`
- Sessions: `C:\Users\danyb\.codex\memories\global-memory\sessions`

## Precedence

1. Active user request and explicit instructions.
2. Current repository instructions, especially AGENTS.md or equivalent.
3. Versioned project docs and source code.
4. Project Graphify graph or Obsidian vault, when present.
5. Global memory files.

If any layer conflicts, use the higher-priority layer and mention the conflict when it matters.

## Project Onboarding

When the user brings a new project into this architecture:

1. Inspect the project without mutating it: stack, package manifests, entrypoints, docs, commands, AGENTS.md, graphify-out, `.obsidian`, tests, and likely sources of truth.
2. Create or update only the global project card by default:
   `scripts/init-project-memory.ps1 -ProjectPath "<path>" -Slug "<slug>"`
3. Propose optional local adoption layers only after global memory exists:
   - local project docs such as `docs/ai_context.md`;
   - Graphify graph for architecture and relationship queries;
   - Obsidian vault or docs-compatible markdown structure;
   - local AGENTS.md memory block from `templates/AGENTS.memory.md`.
4. Keep every project-specific rule in that project's files or project card, never in this skill.

## Common Tasks

### Search memory

Use `scripts/search-memory.ps1 -Query "<text>"` before asking the user to repeat known preferences or previous decisions.

### Initialize project memory

Use `scripts/init-project-memory.ps1 -ProjectPath "<path>" -Slug "<slug>" -DryRun` first when checking what would be created. Run without `-DryRun` only when the user asked to create the global card.

### Capture a session

Use `scripts/capture-session.ps1` only for manual summaries. Include objective, outcome, durable decisions, changed files, verification, and next steps. Keep it compact.

### Promote a decision

Use `scripts/promote-decision.ps1` when a session note contains a durable decision that should survive outside the session timeline.

## Templates

- `templates/AGENTS.memory.md`: generic local agent instructions for projects adopting this architecture.
- `templates/docs-ai-context.md`: starter AI context document for a project.
- `templates/project-memory.md`: global project card.
- `templates/session-summary.md`: manual session summary.
- `templates/decision.md`: durable decision record.

## Safety Checklist

Before writing memory:

- Confirm the target path is under `C:\Users\danyb\.codex\memories\global-memory`.
- Remove secrets and raw credentials.
- Mark assumptions as assumptions.
- Prefer links or paths to source-of-truth docs over copying large content.
- Keep temporary drafts out of durable decisions unless the user explicitly promotes them.
