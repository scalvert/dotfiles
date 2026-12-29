#!/usr/bin/env bash
# Tests for scripts/identity. Each case runs with a temporary HOME, so nothing
# under the real home is read or written. It checks the files the script
# writes, then checks what git and mise exec resolve under each root with a
# bare environment, as a service started by launchd would have.
#
#   scripts/identity.test.sh
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$repo_root/scripts/identity"
work="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "$work"' EXIT

# Resolve mise before the bare environment drops PATH.
mise_bin="$(command -v mise || true)"
[[ -x "$mise_bin" ]] || { echo "identity.test: mise not found" >&2; exit 1; }

failures=0
check() {
  if [[ "$2" == "$3" ]]; then
    echo "ok   $1"
  else
    echo "FAIL $1: want '$2', got '$3'" >&2
    failures=$((failures + 1))
  fi
}

# A fresh home with a gitconfig that includes the generated file, like
# packages/git/gitconfig does, and a list with a default and one root.
setup() {
  home="$work/$1"
  mkdir -p "$home/ws/personal/repo" "$home/other/repo"
  printf '[user]\n\temail = default@example.com\n[include]\n\tpath = ~/.gitconfig-identities\n' >"$home/.gitconfig"
  printf '[user]\n\temail = personal@example.com\n' >"$home/.gitconfig-personal"
  git -C "$home/ws/personal/repo" init -q
  git -C "$home/other/repo" init -q
  list="$home/identities"
  printf 'work|*|-|~/gh-work\npersonal|~/ws/personal|~/.gitconfig-personal|~/gh-personal\n' >"$list"
}

identity() {
  HOME="$home" IDENTITY_LIST="$list" IDENTITY_LOCAL_LIST="$home/identities.local" "$script" "$@"
}

bare() {
  env -i HOME="$home" PATH=/usr/bin:/bin "$@"
}

setup dry-run
identity install >/dev/null
check "a dry run writes nothing" "" "$(ls -A "$home" | grep -v -e '^ws$' -e '^other$' -e '^identities$' -e '^\.gitconfig' || true)"
check "a dry run leaves the root alone" "no" "$([[ -e "$home/ws/personal/mise.toml" ]] && echo yes || echo no)"

setup apply
identity install --apply >/dev/null
check "git uses the root's identity under it" "personal@example.com" "$(bare git -C "$home/ws/personal/repo" config user.email)"
check "git keeps the default elsewhere" "default@example.com" "$(bare git -C "$home/other/repo" config user.email)"
check "mise exec gives gh the root's config under it" "$home/gh-personal" \
  "$(bare "$mise_bin" exec -C "$home/ws/personal/repo" -- printenv GH_CONFIG_DIR)"
check "mise exec gives gh the default config elsewhere" "$home/gh-work" \
  "$(bare "$mise_bin" exec -C "$home/other/repo" -- printenv GH_CONFIG_DIR)"
check "a second run changes nothing" "0" "$(identity install --apply | grep -c '^wrote' || true)"

setup local-override
printf 'personal|~/ws/personal|~/.gitconfig-personal|~/gh-elsewhere\n' >"$home/identities.local"
check "a local entry replaces the tracked one" "$home/gh-elsewhere" "$(identity gh-dir personal)"
check "a local entry keeps its place in the list" "work personal" "$(identity list | cut -d'|' -f1 | xargs)"

setup foreign-file
printf '[tools]\nnode = "22"\n' >"$home/ws/personal/mise.toml"
if identity install --apply >/dev/null 2>"$work/err"; then status=0; else status=$?; fi
check "it refuses to replace a mise.toml it did not write" "1" "$status"
check "the refusal names the file" "1" "$(grep -c "ws/personal/mise.toml exists and was not written" "$work/err")"
check "the foreign file is unchanged" "node = \"22\"" "$(tail -n 1 "$home/ws/personal/mise.toml")"

setup two-defaults
printf 'other|*|-|~/gh-other\n' >>"$list"
if identity list >/dev/null 2>"$work/err"; then status=0; else status=$?; fi
check "two default identities fail" "1" "$status"

setup bad-line
printf 'broken|~/x\n' >>"$list"
if identity list >/dev/null 2>"$work/err"; then status=0; else status=$?; fi
check "a malformed line fails with a reason" "1" "$(grep -c 'expected name|root|git config|gh config dir' "$work/err")"

if [[ $failures -gt 0 ]]; then
  echo "$failures failed" >&2
  exit 1
fi
echo "all passed"
