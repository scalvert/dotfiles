# Personal AI Stack

This package is the source of truth for Steve's personal AI development environment.

It owns durable, reviewable configuration:

- skill and prompt inventory
- MCP server catalog
- agent definitions and ownership notes
- feedback-loop policy
- archive decisions

It does not own app state, auth tokens, chat history, generated caches, or machine-local trust decisions.

`registry.yaml` is the canonical inventory and lifecycle decision file. See
`REGISTRY.md` for the required structure.

## Layout

```text
packages/ai/
  registry.yaml       # Canonical inventory and lifecycle decisions
  skills.json         # Every agent skill and plugin to install (scripts/skills)
  commands/           # Canonical command specs for generated client shims
  generated/          # Generated per-client artifacts, reviewed before install
  plugins/            # Personal Claude Code plugins, listed in /.claude-plugin/marketplace.json
  instructions/       # Global agent instructions (one source for every client)
  mcp/servers.json    # Public-safe shared stdio MCP catalog
  prompts/            # Reusable prompt source material
  skills/             # Skill source-of-truth notes and manifests
  agents/             # Agent definitions and ownership notes
  feedback/           # Usage and improvement feedback loop
  archive/            # Retired decisions before deletion
```

## Rules

1. Add new reusable AI behavior here first.
2. Tool-specific folders are generated or synchronized consumers whenever practical.
3. Archive before deleting.
4. Secrets stay in local files, keychains, or app-owned auth stores.
5. Project-specific behavior belongs in the project unless it is broadly reusable.

Prompt files under `prompts/` must include frontmatter with `id`, `status`,
`source`, and `clients`. The `id` must match the filename.

Command specs under `commands/` must include a numeric `version` and a non-empty
`commands` array with unique kebab-case ids and all fields needed by the
generator.

MCP servers under `mcp/servers.json` must be public-safe portable stdio servers.
Private HTTP URLs, headers, environment variables, auth, and project-specific
servers stay local.

Agent manifests under `agents/` must define explicit, task-scoped agents with
narrow purposes. Avoid implicit always-on orchestration.

## Global Instructions

`instructions/global.md` is the single source for global agent instructions. It
holds personal preferences only. Rules a repo needs belong in that repo's
`AGENTS.md`, and safety defaults ship inside the skills that need them.

```bash
mise run ai:generate:instructions       # write generated/instructions/<client>/
mise run ai:install:instructions:dry-run
mise run ai:install:instructions        # ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md
mise run ai:check:instructions          # exit 1 on drift
```

Installs back up the files they replace under
`${XDG_STATE_HOME:-~/.local/state}/ai-stack/backups/instructions/`.

Language defaults live in `instructions/languages/`, one file per language. The
global instructions tell an agent to read the file for a language before it
writes code in it. See `instructions/languages/README.md` to add one.

## Plugins

`plugins/` holds personal Claude Code plugins. The marketplace at `.claude-plugin/marketplace.json` in the repository root lists them, and `skills.json` installs them. `plugins/agent-state` gives Claude Code the live state of the repository it works in at session start and after compaction, and blocks the end of a turn once for each new failure. See its README.

## Completion Audit

Run the ongoing goal audit:

```bash
mise run ai:completion:audit
```

Run strict mode only when the full consolidation goal should be complete:

```bash
mise run ai:completion:audit:strict
```

Fresh-machine bootstrap verification records live in
`bootstrap-verifications/`. After a real test run, generate a sanitized record:

```bash
mise run ai:bootstrap:verification:plan
AI_BOOTSTRAP_VERIFY_ENVIRONMENT=fresh-machine mise run ai:bootstrap:verify:preflight
AI_BOOTSTRAP_VERIFY_ENVIRONMENT=fresh-machine mise run ai:bootstrap:verify
```

The plan command prints an operator handoff for the current commit. The audit
does not count the plan or the template itself as proof.

## MCP

`mcp/servers.json` contains only public-safe stdio servers. Private HTTP MCP servers, auth headers, and company-specific URLs belong in local client config.

Generate client profiles:

```bash
mise run ai:generate:mcp
mise run ai:diff:mcp
```
