# Stack

My portable personal stack: a set of repos cloned and wired onto every machine by this dotfiles repo. **Composed, not merged** — each repo keeps its own visibility, identity, and lifecycle. dotfiles is the orchestrator, not a container.

## Repos

| Repo | Visibility | Role |
|---|---|---|
| `scalvert/dotfiles` | public | This repo. Orchestrator + machine config + managed AI config (`packages/ai`). |
| `scalvert/wiki` | private | Personal LLM wiki — knowledge, journal, decisions. Driven by the `wiki` command. |
| `scalvert/skills` | public | Authored Agent Skills (agentskills.io-compatible). |

The composition manifest is `scripts/stack` (`STACK_REPOS`). To add a repo to the stack, add one line there.

## Fresh machine

1. **Bootstrap dotfiles:**
   ```sh
   curl -fsSL https://raw.githubusercontent.com/scalvert/dotfiles/main/install | bash
   ```
   Installs Homebrew + mise, clones this repo, runs `mise run install`.

2. **Authenticate the personal identity** (required to clone the personal/private stack repos):
   ```sh
   gh-personal; gh auth login
   ```

3. **Pull the stack:**
   ```sh
   mise run stack:install
   ```
   Clones `wiki` + `skills` into `~/workspace/personal/`. The main `install` runs this too — it skips gracefully if step 2 hasn't happened yet, so just re-run it once authenticated.

## Identity model

Identities are data in `packages/identity/identities`: a name, a directory root, a git config and a gh config directory for each. `mise run identity:install` applies them by directory. Git gets an `includeIf` per root in `~/.gitconfig-identities`, and gh gets `GH_CONFIG_DIR` from a `mise.toml` at each root, which `mise activate` reads in a shell and `mise exec` reads in a service or script, so any process started under a root has that identity. Everything under `~/workspace/personal/` uses the **personal** identity, and the **work** identity is the default everywhere else. A machine changes a root or a config directory in the untracked `packages/identity/identities.local`. This split is why the stack is composed rather than merged — one repo can't hold two visibility classes or two identities cleanly.
