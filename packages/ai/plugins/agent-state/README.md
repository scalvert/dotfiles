# agent-state

A Claude Code plugin that gives the agent the live state of the repository it works in, read from git and GitHub, at the points where it tends to lose track of it. A long session gets compacted into a summary, and the agent then treats what the summary says as current. It reports progress without checking for a failure that appeared after it last looked. A rule in the global instructions does not stop either, because the agent has to remember to follow the rule. These hooks run whether or not it remembers.

## What runs when

| Hook         | What it does                                                                                                                                                                                       |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| SessionStart | Prints the report into the agent's context on startup, resume, `/clear` and after compaction, and records every failure in it as seen.                                                            |
| Stop         | Builds the report again before a turn ends. If a failure appeared that the agent has not seen, it blocks the end of the turn once and tells the agent to check each item and tell you about it. |

The report covers the checkout (branch, uncommitted files, and whether HEAD includes the latest commit on the default branch), CI on the default branch, your open pull requests in the repository with their CI, review and merge state, and open issues labeled `needs-human` or `blocked`.

The stop check blocks on failing CI on the default branch, failing CI or a merge conflict on one of your pull requests, and an issue labeled `needs-human` or `blocked`. Each failure blocks once, and a new commit that fails CI again counts as a new failure. The check never blocks twice in a row, and it never blocks when gh fails.

## Install

`packages/ai/skills.json` declares the plugin, so `mise run ai:skills:install` installs it with the others. To install it by hand:

```bash
claude plugin marketplace add https://github.com/scalvert/dotfiles
claude plugin install agent-state@scalvert-dotfiles
```

To try a local change without installing it, start Claude Code with `claude --plugin-dir packages/ai/plugins/agent-state`.

Run the tests with `mise run ai:test:agent-state`. They use a temporary repository, a temporary state directory and a stub gh.

## Costs and limits

Each session start and each turn end makes one GitHub GraphQL call, which takes one to two seconds. The report adds about 20 lines to the context at session start. The stop check adds nothing unless it blocks.

The script picks the gh account from the repository's path, the same way the fish hook sets `GH_CONFIG_DIR`. Repositories without a github.com remote get the git part of the report only.

The hooks put facts in front of the agent and stop it from ending a turn over a failure nobody has looked at. They cannot make it read those facts correctly.

Session state lives in `${AGENT_STATE_DIR:-${XDG_STATE_HOME:-~/.local/state}/agent-state}/sessions/<session id>/`.
