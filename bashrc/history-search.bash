# shellcheck shell=bash

# Source this file from ~/.bashrc after installing the helper.
HS_HISTORY_SEARCH_HOME="${HS_HISTORY_SEARCH_HOME:-$HOME/.local/share/history-search}"

if [ -r "$HS_HISTORY_SEARCH_HOME/lib/history_search.bash" ]; then
  # shellcheck source=../lib/history_search.bash
  . "$HS_HISTORY_SEARCH_HOME/lib/history_search.bash"
fi

if [ -x "$HS_HISTORY_SEARCH_HOME/bin/hsearch" ]; then
  hs() {
    "$HS_HISTORY_SEARCH_HOME/bin/hsearch" "$@"
  }
fi

if [ -z "${HS_HISTORY_SEARCH_QUIET:-}" ]; then
  printf '%s\n' "history search: run hs TERM to search saved commands"
fi
