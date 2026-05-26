# Global Memory Skills

Reusable Codex skill for global, user-level project memory with automated project brain setup.

## Install

Install the `global-memory` skill for Codex:

```bash
npx skills add https://github.com/danielriegoor/global-memory-skills --skill global-memory -a codex -g
```

Install the v2.0.0 tag explicitly:

```bash
npx skills add https://github.com/danielriegoor/global-memory-skills/tree/v2.0.0/skills/global-memory -a codex -g
```

List available skills in this repo:

```bash
npx skills add https://github.com/danielriegoor/global-memory-skills --list
```

## What It Does

`global-memory` helps Codex manage a neutral cross-project memory architecture:

- project cards under the user's Codex memory folder;
- automatic project brain creation under `docs/`;
- Graphify detection, graph build, global graph merge, and hooks;
- Obsidian detection and minimal vault creation;
- safe Git post-commit session summaries;
- durable decisions promoted explicitly;
- repository-local docs and instructions as the source of truth.

Recommended onboarding:

```powershell
.\skills\global-memory\scripts\init-project-brain.ps1 -ProjectPath "<path>" -Slug "<slug>" -DryRun
.\skills\global-memory\scripts\init-project-brain.ps1 -ProjectPath "<path>" -Slug "<slug>" -InstallMissingTools -BuildGraph -InstallAutomation
```

Auto capture stores metadata only. It does not store patches, diffs, secrets, or raw credentials.

## Safety

Do not store secrets, tokens, credentials, `.env` contents, private URLs, cookies, database URLs, private keys, service-role keys, or webhook tokens in memory.

## License

MIT
