#!/usr/bin/env bash
# Tests for packages/ai/hooks/agent-state and the ai-stack hook installer.
# Each case uses a temporary git repository, state directory and Claude home,
# and a stub gh that prints a canned GraphQL response, so nothing real is read
# or written and no network call is made.
#
#   packages/ai/hooks/agent-state.test.sh
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$here/../../.." && pwd)"
hook="$here/agent-state"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

failures=0
fail() {
  echo "FAIL: $*" >&2
  failures=$((failures + 1))
}
expect_contains() {
  grep -qF -- "$2" <<<"$1" || fail "$3: expected to find '$2' in: $1"
}
expect_empty() {
  [[ -z "$1" ]] || fail "$2: expected no output, got: $1"
}

# The stub answers every gh call with $GH_RESPONSE, or fails when it is unset.
mkdir -p "$work/bin"
cat >"$work/bin/gh" <<'EOF'
#!/usr/bin/env bash
[[ -n "${GH_RESPONSE:-}" ]] || exit 1
cat "$GH_RESPONSE"
EOF
chmod +x "$work/bin/gh"
export PATH="$work/bin:$PATH"
export AGENT_STATE_DIR="$work/state"

repo="$work/widgets"
git init -q -b main "$repo"
git -C "$repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
git -C "$repo" remote add origin https://github.com/acme/widgets.git
head_sha="$(git -C "$repo" rev-parse HEAD)"

# Writes a canned response: main's CI state, PR #7's CI state and head, and
# whether issue #9 carries needs-human.
respond() {
  local main_ci="$1" pr_ci="$2" pr_sha="$3" blocked="$4"
  jq -n --arg sha "$head_sha" --arg main_ci "$main_ci" --arg pr_ci "$pr_ci" \
    --arg pr_sha "$pr_sha" --argjson blocked "$blocked" '{data: {
      viewer: {login: "me"},
      repository: {
        defaultBranchRef: {name: "main", target: {oid: $sha, statusCheckRollup: {state: $main_ci}}},
        issues: {nodes: (if $blocked then [{number: 9, title: "Stuck task", labels: {nodes: [{name: "needs-human"}]}}] else [] end)}
      },
      search: {nodes: [{number: 7, title: "Add gears", headRefName: "gears", isDraft: false,
        reviewDecision: "APPROVED", mergeable: "MERGEABLE", headRefOid: $pr_sha,
        commits: {nodes: [{commit: {statusCheckRollup: {state: $pr_ci}}}]}}]}
    }}' >"$work/response.json"
  export GH_RESPONSE="$work/response.json"
}

event() {
  local extra="${2:-}"
  [[ -n "$extra" ]] || extra='{}'
  jq -nc --arg cwd "$repo" --arg sid "$1" "{session_id: \$sid, cwd: \$cwd} + $extra"
}

# A directory outside any repository produces no report.
out="$("$hook" report "$work")"
expect_empty "$out" "report outside a repository"

# The report shows the checkout, main, the PR and the blocked issue.
respond SUCCESS FAILURE aaa1111 true
out="$("$hook" report "$repo")"
expect_contains "$out" "Live state of acme/widgets" "report header"
expect_contains "$out" "main at ${head_sha:0:7}: CI success." "report default branch"
expect_contains "$out" "#7 Add gears [gears]: CI FAILING, review approved" "report failing PR"
expect_contains "$out" "#9 Stuck task [needs-human]" "report blocked issue"

# When gh fails, the report says so instead of implying all is well.
unset GH_RESPONSE
out="$("$hook" report "$repo")"
expect_contains "$out" "GitHub state unavailable" "report without gh"

# Session start prints the report and records what the agent has now seen,
# so the stop check stays quiet about it.
respond SUCCESS FAILURE aaa1111 true
out="$(event s1 '{source: "startup"}' | "$hook" session-start)"
expect_contains "$out" "CI FAILING" "session-start prints the report"
out="$(event s1 | "$hook" stop)"
expect_empty "$out" "stop with nothing new"

# A new failing head on the PR blocks the stop once.
respond SUCCESS FAILURE bbb2222 true
out="$(event s1 | "$hook" stop)"
[[ "$(jq -r .decision <<<"$out")" == "block" ]] || fail "stop blocks on a new failing head: $out"
expect_contains "$(jq -r .reason <<<"$out")" "pr-ci-failing #7 bbb2222" "stop names the new fact"
out="$(event s1 | "$hook" stop)"
expect_empty "$out" "stop does not block twice for one fact"

# Failing CI on main blocks, but never while Claude is already continuing
# because of this hook.
respond FAILURE FAILURE bbb2222 true
out="$(event s1 '{stop_hook_active: true}' | "$hook" stop)"
expect_empty "$out" "stop respects stop_hook_active"
out="$(event s1 | "$hook" stop)"
expect_contains "$(jq -r .reason <<<"$out")" "default-ci-failing" "stop on failing main"

# A gh failure at stop time does not block.
unset GH_RESPONSE
out="$(event s2 | "$hook" stop)"
expect_empty "$out" "stop without gh"

# Only background commands are recorded as jobs, and a job that ends blocks
# the next stop.
respond SUCCESS SUCCESS aaa1111 false
event s3 '{tool_name: "Bash", tool_input: {command: "ls"}}' | "$hook" record-job
[[ ! -s "$AGENT_STATE_DIR/sessions/s3/jobs.jsonl" ]] || fail "foreground Bash is not a job"
sleep 437 &
sleeper=$!
event s3 '{tool_name: "mcp__terminal__run_in_terminal", tool_input: {command: "env A=1 sleep -- 437"}, tool_response: [{type: "text", text: "{\"tab_id\":\"c4\"}"}]}' |
  "$hook" record-job
[[ "$(jq -r .pid "$AGENT_STATE_DIR/sessions/s3/jobs.jsonl")" == "$sleeper" ]] || fail "record-job finds the job's pid"
out="$(event s3 '{source: "startup"}' | "$hook" session-start)"
expect_contains "$out" "terminal tab c4: running (pid $sleeper)" "report shows a live job"
kill "$sleeper"
wait "$sleeper" 2>/dev/null || true
out="$(event s3 | "$hook" stop)"
expect_contains "$(jq -r .reason <<<"$out")" "job-ended" "stop on an ended job"

# The installer replaces only its own entries and keeps every other hook.
export CLAUDE_CONFIG_DIR="$work/claude" XDG_STATE_HOME="$work/xdg"
mkdir -p "$CLAUDE_CONFIG_DIR"
echo '{"model": "x", "hooks": {"Stop": [{"hooks": [{"type": "command", "command": "other-hook"}]}]}}' >"$CLAUDE_CONFIG_DIR/settings.json"
"$repo_root/scripts/ai-stack" install-hooks --apply >/dev/null
"$repo_root/scripts/ai-stack" install-hooks --apply >/dev/null
settings="$CLAUDE_CONFIG_DIR/settings.json"
[[ -x "$CLAUDE_CONFIG_DIR/hooks/agent-state" ]] || fail "installer copies the hook"
[[ "$(jq -r .model "$settings")" == "x" ]] || fail "installer keeps other settings"
[[ "$(jq '[.hooks.Stop[].hooks[].command] | length' "$settings")" == 2 ]] || fail "installer is idempotent and keeps other Stop hooks"
jq -e --arg c "$CLAUDE_CONFIG_DIR/hooks/agent-state stop" 'any(.hooks.Stop[].hooks[]; .command == $c)' "$settings" >/dev/null ||
  fail "installer points Stop at the installed hook"
"$repo_root/scripts/ai-stack" diff-hooks --check >/dev/null || fail "diff-hooks --check passes after install"

if ((failures > 0)); then
  echo "$failures failure(s)" >&2
  exit 1
fi
echo "agent-state: all tests passed"
