# shellcheck shell=bash

HS_DEFAULT_CONFIG="${HOME}/.config/history-search/config.toml"

_hs_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

_hs_expand_tilde() {
  case "$1" in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${1#\~/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

hs_load_config() {
  local config_file="${1:-${HS_CONFIG:-$HS_DEFAULT_CONFIG}}"
  HS_HISTORY_FILE="${HS_HISTORY_FILE:-$HOME/.bash_history}"
  HS_LIMIT="${HS_LIMIT:-25}"
  HS_DEDUPE="${HS_DEDUPE:-true}"
  HS_SHOW_TIMESTAMPS="${HS_SHOW_TIMESTAMPS:-true}"
  HS_FORMAT="${HS_FORMAT:-table}"
  [ -r "$config_file" ] || return 0
  local section="" line key value
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(_hs_trim "$line")"
    [ -n "$line" ] || continue
    case "$line" in
      \[*\])
        section="${line:1:${#line}-2}"
        continue
        ;;
    esac
    [ "$section" = "history" ] || continue
    key="$(_hs_trim "${line%%=*}")"
    value="$(_hs_trim "${line#*=}")"
    value="${value%\"}"
    value="${value#\"}"
    case "$key" in
      file) HS_HISTORY_FILE="$(_hs_expand_tilde "$value")" ;;
      limit) HS_LIMIT="$value" ;;
      dedupe) HS_DEDUPE="$value" ;;
      show_timestamps) HS_SHOW_TIMESTAMPS="$value" ;;
      format) HS_FORMAT="$value" ;;
    esac
  done < "$config_file"
  HS_HISTORY_FILE="$(_hs_expand_tilde "$HS_HISTORY_FILE")"
}

hs_parse_history() {
  local file="$1"
  local timestamp=0 line command
  [ -r "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ ^#[0-9]+$ ]]; then
      timestamp="${line#\#}"
      continue
    fi
    command="$(_hs_trim "$line")"
    [ -n "$command" ] || continue
    printf '%s\t%s\n' "$timestamp" "$command"
  done < "$file"
}

hs_dedupe() {
  local line ts cmd key
  declare -A newest=()
  while IFS=$'\t' read -r ts cmd; do
    [ -n "$cmd" ] || continue
    if [ -z "${newest[$cmd]+x}" ] || [ "$ts" -gt "${newest[$cmd]}" ]; then
      newest[$cmd]="$ts"
    fi
  done
  for key in "${!newest[@]}"; do
    printf '%s\t%s\n' "${newest[$key]}" "$key"
  done
}

hs_filter() {
  local term="$1" line ts cmd lower_term lower_cmd
  lower_term="${term,,}"
  while IFS=$'\t' read -r ts cmd; do
    lower_cmd="${cmd,,}"
    [[ "$lower_cmd" == *"$lower_term"* ]] || continue
    printf '%s\t%s\n' "$ts" "$cmd"
  done
}

hs_sort() {
  sort -t $'\t' -k1,1nr -k2,2
}

hs_format() {
  local limit="${1:-25}" show_timestamps="${2:-true}" format="${3:-table}"
  local count=0 ts cmd stamp
  while IFS=$'\t' read -r ts cmd; do
    [ "$count" -lt "$limit" ] || break
    if [ "$show_timestamps" = "true" ]; then
      if [ "$ts" -gt 0 ] 2>/dev/null; then
        stamp="$(date -d "@$ts" "+%Y-%m-%d %H:%M" 2>/dev/null || printf 'unknown')"
      else
        stamp="unknown"
      fi
    fi
    if [ "$format" = "plain" ]; then
      if [ "$show_timestamps" = "true" ]; then
        printf '%s\t%s\n' "$stamp" "$cmd"
      else
        printf '%s\n' "$cmd"
      fi
    else
      if [ "$show_timestamps" = "true" ]; then
        printf '%s  %s\n' "$stamp" "$cmd"
      else
        printf '%s\n' "$cmd"
      fi
    fi
    count=$((count + 1))
  done
}

hs_search() {
  local term="$1"
  local file="${2:-$HS_HISTORY_FILE}"
  local limit="${3:-$HS_LIMIT}"
  local dedupe="${4:-$HS_DEDUPE}"
  local show_ts="${5:-$HS_SHOW_TIMESTAMPS}"
  local format="${6:-$HS_FORMAT}"
  local rows
  rows="$(hs_parse_history "$file")" || return 1
  rows="$(printf '%s\n' "$rows" | hs_filter "$term")"
  if [ "$dedupe" = "true" ]; then
    rows="$(printf '%s\n' "$rows" | hs_dedupe)"
  fi
  printf '%s\n' "$rows" | hs_sort | hs_format "$limit" "$show_ts" "$format"
}
