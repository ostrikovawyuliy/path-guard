#!/usr/bin/env bash
set -uo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
guard="$repo_root/bin/path-guard.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/alpha" "$tmp/beta"

pass=0
fail=0

assert_eq() {
  local desc=$1
  local expected=$2
  local actual=$3
  if [ "$expected" = "$actual" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'not ok: %s\n  expected: %s\n  actual:   %s\n' "$desc" "$expected" "$actual"
  fi
}

out=$("$guard" --path "$tmp/alpha:$tmp/beta:$tmp/alpha" --format json)
assert_eq "dedupe first occurrence" \
  "{\"duplicates\":[\"$tmp/alpha\"],\"missing\":[],\"clean\":false,\"suggested\":\"$tmp/alpha:$tmp/beta\"}" \
  "$out"

out=$("$guard" --path "$tmp/alpha:$tmp/gone" --format json)
assert_eq "missing directory" \
  "{\"duplicates\":[],\"missing\":[\"$tmp/gone\"],\"clean\":false,\"suggested\":\"$tmp/alpha:$tmp/gone\"}" \
  "$out"

"$guard" --path "$tmp/alpha:$tmp/beta" --quiet
assert_eq "clean exit code" 0 "$?"

"$guard" --path "$tmp/alpha:$tmp/alpha" --quiet
assert_eq "problem exit code" 1 "$?"

out=$("$guard" --path "$tmp/alpha:$tmp/alpha" --fix --quiet)
assert_eq "fix export line" "export PATH='$tmp/alpha'" "$out"

printf 'warn_missing = false\n' > "$tmp/quiet.toml"
out=$("$guard" --path "$tmp/alpha:$tmp/gone" --config "$tmp/quiet.toml" --format json)
assert_eq "config suppresses missing" \
  "{\"duplicates\":[],\"missing\":[],\"clean\":true,\"suggested\":\"$tmp/alpha:$tmp/gone\"}" \
  "$out"

printf 'keep_empty = true\n' > "$tmp/keep.toml"
out=$("$guard" --path "$tmp/alpha::$tmp/alpha" --config "$tmp/keep.toml" --format json)
assert_eq "keep empty segment" \
  "{\"duplicates\":[\"$tmp/alpha\"],\"missing\":[],\"clean\":false,\"suggested\":\"$tmp/alpha:\"}" \
  "$out"

"$guard" --path "$tmp/alpha" --format bogus >/dev/null 2>&1
assert_eq "bad format exit code" 2 "$?"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
if [ "$fail" -gt 0 ]; then
  exit 1
fi
exit 0
