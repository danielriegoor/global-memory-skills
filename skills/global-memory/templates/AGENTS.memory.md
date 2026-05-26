# Global Memory Instructions

Use this block only when a project explicitly adopts the global memory architecture.

## Source of Truth

- The current repository, its AGENTS.md, and its versioned docs are authoritative.
- Global memory is an orientation layer only. Verify current facts in the repository before implementation.
- Do not copy secrets, credentials, tokens, `.env` contents, private URLs, cookies, database URLs, service-role keys, webhook tokens, or private keys into memory.

## Context Layers

- Project docs: use the local docs folder or equivalent as the durable project brain.
- Graphify: when `graphify-out/` or a Graphify MCP is available, use it to orient architecture, relationships, and affected areas before broad file searches.
- Obsidian: when an Obsidian vault exists, treat it as navigable markdown context; versioned docs still win over private drafts.
- Global memory: use user-level preferences, project cards, previous session summaries, automatic commit metadata, and promoted decisions for recall.

## Adoption Pattern

1. Map the project without mutating it.
2. Run global-memory onboarding in dry-run mode first.
3. Create or update the global project memory card and local brain after review.
4. Add Graphify, Obsidian, and safe hooks when requested.
5. Keep project-specific stacks, endpoints, UI, APIs, schemas, and business rules inside that project's own context.
