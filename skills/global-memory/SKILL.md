---
name: global-memory
description: Use when the user asks for persistent memory, project onboarding, cross-project context, Graphify, Obsidian, automatic project brain setup, safe Git hook capture, Mem-style recall, session capture, decision promotion, or standardizing agent context for current or future Codex projects.
---

# Global Memory

Use this skill to manage user-level project memory for Codex without coupling the memory to any single repository. v2 automates project onboarding: it detects or installs Graphify and Obsidian, creates a local project brain, creates global memory cards, builds Graphify when requested, and installs safe Git-based capture hooks.

## Core Rules

- Keep memory global and neutral. Project-specific UI, endpoints, schemas, credentials, and business rules belong in that project's docs or memory card.
- Treat the current repository, local AGENTS.md, and versioned docs as higher priority than global memory.
- Use global memory as orientation, not proof. Verify active project facts before implementing.
- Auto capture stores metadata only: branch, commit, message after redaction, safe file paths, and verification notes.
- Never capture secrets: `.env`, tokens, API keys, cookies, private URLs, service-role keys, database URLs, wallet IDs, webhook secrets, private keys, dumps, or sensitive logs.
- Start project onboarding with `-DryRun`; apply only after the plan is visible.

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

If layers conflict, use the higher-priority layer and mention the conflict when it matters.

## v2 Onboarding Flow

1. Preview:
   `scripts/init-project-brain.ps1 -ProjectPath "<path>" -Slug "<slug>" -DryRun`
2. Apply with automation:
   `scripts/init-project-brain.ps1 -ProjectPath "<path>" -Slug "<slug>" -InstallMissingTools -BuildGraph -InstallAutomation`
3. For lighter setup, omit `-BuildGraph` or `-InstallAutomation`.

The apply step:

- checks Graphify and Obsidian, installing them only with `-InstallMissingTools`;
- writes or updates the global project card;
- creates `docs/ai_context.md` if missing;
- creates a minimal Obsidian vault under `docs/.obsidian`;
- creates `graphify-out`;
- optionally runs `graphify extract <project> --out <project> --global --as <slug>`;
- optionally installs Graphify hooks and a safe global-memory post-commit hook.

## Common Tasks

### Check tools

Use `scripts/ensure-tools.ps1 -CheckOnly` to report Graphify and Obsidian availability. Use `-InstallMissingTools` only when the user wants installation.

### Initialize project memory only

Use `scripts/init-project-memory.ps1 -ProjectPath "<path>" -Slug "<slug>"` when the user wants only the global project card and no local project brain.

### Install automation only

Use `scripts/install-automation.ps1 -ProjectPath "<path>" -Slug "<slug>"` to add hooks after a project brain already exists.

### Search memory

Use `scripts/search-memory.ps1 -Query "<text>"` before asking the user to repeat known preferences or previous decisions. Sensitive-looking queries are refused.

### Capture or promote manually

Use `scripts/capture-session.ps1` for explicit summaries and `scripts/promote-decision.ps1` for durable decisions. The automatic Git hook uses `capture-session.ps1 -FromGitCommit`.

## Templates

- `templates/AGENTS.memory.md`: generic local agent instructions for projects adopting this architecture.
- `templates/docs-ai-context.md`: starter AI context document for a project.
- `templates/project-memory.md`: global project card.
- `templates/session-summary.md`: session summary for manual or automatic capture.
- `templates/decision.md`: durable decision record.

## Safety Checklist

Before writing memory or installing hooks:

- Confirm dry-run output when onboarding a project.
- Confirm writes target either the active project brain or `C:\Users\danyb\.codex\memories\global-memory`.
- Remove secrets and raw credentials.
- Mark assumptions as assumptions.
- Prefer links or paths to source-of-truth docs over copying large content.
- Keep temporary drafts out of durable decisions unless explicitly promoted.
