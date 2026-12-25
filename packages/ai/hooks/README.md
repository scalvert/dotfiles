# Agent hooks

`agent-state` gives Claude Code the live state of the repository it works in, read from git and GitHub, at the points where an agent tends to lose track of it. A long session gets compacted into a summary, and the agent then treats what the summary says as current. It starts a background job and assumes the job is still working. It reports progress without checking for a failure that appeared after it last looked. A rule in the global instructions does not stop any of this, because the agent has to remember to follow the rule. These hooks run whether or not it remembers.

## What runs when

| Hook         | Command                    | What it does                                                                                                                                                                                                                                     |
| ------------ | -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| SessionStart | `agent-state session-start` | Prints the report into the agent's context on startup, resume, `/clear` and after compaction, and records every failure in it as seen.                                                                                                          |
| Stop         | `agent-state stop`          | Builds the report again before a turn ends. If a failure appeared that the agent has not seen, it blocks the end of the turn once and tells the agent to check each item and tell you about it.                                               |
| PostToolUse  | `agent-state record-job`    | Records each background command the agent starts (a `Bash` call with `run_in_background`, or a command it runs in a terminal tab) and the PID that runs it, so the report can say whether the job is still running. |

The report covers the checkout (branch, uncommitted files, and whether HEAD includes the latest commit on the default branch), CI on the default branch, your open pull requests in the repository with their CI, review and merge state, open issues labeled `needs-human` or `blocked`, and the background jobs from this session.

The stop check blocks on these failures: failing CI on the default branch, failing CI or a merge conflict on one of your pull requests, an issue labeled `needs-human` or `blocked`, and a background job that is no longer running. Each failure blocks once, and a new commit that fails CI again counts as a new failure. The check never blocks twice in a row, and it never blocks when gh fails.

## Install

```bash
mise run ai:install:hooks:dry-run   # show the changes to ~/.claude/settings.json
mise run ai:install:hooks           # copy the hook to ~/.claude/hooks, add the entries
mise run ai:check:hooks             # exit 1 when the installed hook drifts
mise run ai:test:hooks              # run the tests with a stub gh
```

The installer replaces only the entries that run `agent-state` and keeps every other hook. It backs up the files it replaces under `${XDG_STATE_HOME:-~/.local/state}/ai-stack/backups/hooks/`.

## Costs and limits

Each session start and each turn end makes one GitHub GraphQL call, which takes one to two seconds. The script picks the gh account from the repository's path, the same way the fish hook sets `GH_CONFIG_DIR`. Repositories without a github.com remote get the git part of the report only.

The job check matches a job to its process by command line when the job starts. A job that runs under a different name, or exits before the hook looks, shows as not running, and the agent then has to read its output.

The hooks put facts in front of the agent and stop it from ending a turn over a failure nobody has looked at. They cannot make it read those facts correctly.

Session state lives in `${AGENT_STATE_DIR:-${XDG_STATE_HOME:-~/.local/state}/agent-state}/sessions/<session id>/`.
