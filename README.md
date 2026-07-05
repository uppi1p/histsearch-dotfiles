# histsearch-dotfiles

A small set of Bash helpers for searching shell history with timestamps and duplicate commands removed. It is meant to be sourced from a shell profile and used from a terminal when you need to find an old `dig`, `nslookup`, or `host` command.

## Quick start

```bash
git clone https://github.com/uppi1p/histsearch-dotfiles.git
cd histsearch-dotfiles
cp config/history-search.toml ~/.config/history-search.toml
source bashrc/history-search.bash
hsearch dig
```

Example output:

```text
2024-03-08 14:02  dig alpha.test A
2024-03-08 13:47  dig beta.test MX
2024-03-08 11:19  nslookup alpha.test
```

## How it works

`hsearch` reads the history file in the usual Bash format. A timestamp line such as `#1700000000` applies to the command that follows it. Commands without timestamps are still shown, with `unknown` in the timestamp column.

The search is a fixed-string, case-insensitive match. The helper keeps the newest copy of each command before applying the result limit. This keeps repeated `dig` calls from filling the whole result set.

## Options

| Flag | Default | Purpose |
| --- | --- | --- |
| `-f FILE` | config `file` | History file to read |
| `-n NUM` | config `limit` | Maximum rows to print |
| `-c FILE` | `~/.config/history-search/config.toml` | Config file |
| `--no-dedupe` | off | Show duplicate commands |
| `--no-timestamps` | off | Hide the timestamp column |
| `--format plain` | `table` | Print tab-separated rows |

The config file uses a single `[history]` table:

```toml
[history]
file = '~/.bash_history'
limit = 25
dedupe = true
show_timestamps = true
format = 'table'
```

Environment variables such as `HS_LIMIT` and `HS_HISTORY_FILE` override the config file. Command-line flags override both.

## Project layout

- `bin/hsearch` - command-line entry point
- `lib/history_search.bash` - parsing, deduplication, filtering, formatting
- `bashrc/history-search.bash` - profile snippet
- `config/history-search.toml` - example configuration
- `tests/run_tests.sh` - Bash test runner
- `tests/fixtures/history_sample.txt` - sample history for tests

## Development and tests

Run the test suite with:

```bash
bash tests/run_tests.sh
```

The tests create temporary history files and check timestamp parsing, newest-command deduplication, filtering, and the config reader. No network access is required.

## Limitations and license

The parser handles the timestamp format written by `HISTTIMEFORMAT` and the default Bash history file. Commands containing literal tabs are not supported. The timestamp column uses `date -d`, so very old or non-GNU systems may print `unknown`. Released under the MIT license; see `LICENSE`.
