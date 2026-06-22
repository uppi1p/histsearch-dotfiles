#!/usr/bin/env bash
# shellcheck shell=bash

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=../lib/history_search.bash
. "$ROOT_DIR/lib/history_search.bash"

failures=0

assert_eq() {
  local expected="$1"
  local actual="$2"
  local label="$3"
  if [ "$expected" = "$actual" ]; then
    printf 'ok - %s\n' "$label"
  else
    printf 'not ok - %s\n  expected: %s\n  actual: %s\n' "$label" "$expected" "$actual" >&2
    failures=$((failures + 1))
  fi
}

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
history_file="$tmp_dir/history.txt"
cat > "$history_file" <<'HISTORY'
#1700000000
dig alpha.test A
#1700000010
dig alpha.test A
#1700000020
nslookup beta.test
#1700000030
host alpha.test
HISTORY

parsed="$(hs_parse_history "$history_file")"
assert_eq "4" "$(printf '%s\n' "$parsed" | wc -l | tr -d ' ')" "parse all commands"

deduped="$(printf '%s\n' "$parsed" | hs_dedupe)"
assert_eq "3" "$(printf '%s\n' "$deduped" | wc -l | tr -d ' ')" "dedupe duplicate commands"
alpha_ts="$(printf '%s\n' "$deduped" | awk -F '\t' '$2 == "dig alpha.test A" {print $1}')"
assert_eq "1700000010" "$alpha_ts" "dedupe keeps newest timestamp"

filtered="$(printf '%s\n' "$parsed" | hs_filter "beta")"
assert_eq "1" "$(printf '%s\n' "$filtered" | wc -l | tr -d ' ')" "filter matches one command"

config_file="$tmp_dir/config.toml"
cat > "$config_file" <<'TOML'
[history]
file = '~/.bash_history'
limit = 7
dedupe = false
show_timestamps = false
format = 'plain'
TOML
HS_CONFIG="$config_file"
HS_HISTORY_FILE=""
HS_LIMIT=""
HS_DEDUPE=""
HS_SHOW_TIMESTAMPS=""
HS_FORMAT=""
hs_load_config "$config_file"
assert_eq "7" "$HS_LIMIT" "config limit"
assert_eq "false" "$HS_DEDUPE" "config dedupe"
assert_eq "plain" "$HS_FORMAT" "config format"

formatted="$(printf '%s\n' "$deduped" | hs_sort | hs_format 1 false plain)"
assert_eq "host alpha.test" "$formatted" "plain format limit"

if [ "$failures" -eq 0 ]; then
  printf 'all tests passed\n'
else
  printf '%s test(s) failed\n' "$failures" >&2
  exit 1
fi
