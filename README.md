# Global Memory Skills

Reusable Codex skill for global, user-level project memory.

## Install

Install the `global-memory` skill for Codex:

```bash
npx skills add https://github.com/danielriegoor/global-memory-skills --skill global-memory -a codex -g
```

List available skills in this repo:

```bash
npx skills add https://github.com/danielriegoor/global-memory-skills --list
```

## What It Does

`global-memory` helps Codex manage a neutral cross-project memory architecture:

- project cards under the user's Codex memory folder;
- session summaries captured manually;
- durable decisions promoted explicitly;
- Graphify and Obsidian as optional project context layers;
- repository-local docs and instructions as the source of truth.

It is intentionally manual in v1. It does not install hooks or capture secrets automatically.

## Safety

Do not store secrets, tokens, credentials, `.env` contents, private URLs, cookies, database URLs, private keys, service-role keys, or webhook tokens in memory.

## License

MIT
