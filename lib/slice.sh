#!/usr/bin/env bash
# shellcheck shell=bash

logslice_usage() {
  cat <<'EOF'
Usage: logslice --file PATH (--from TS | --to TS) [options]

Slice a timestamped log file by an inclusive ISO-8601 window.

Options:
  -f, --file PATH       log file to read
      --from TS         lower bound, YYYY-MM-DDTHH:MM:SS
      --to TS           upper bound, YYYY-MM-DDTHH:MM:SS
      --keep-unparsed   keep lines without a leading timestamp
      --summary         print total, matched, and unparsed counts
  -h, --help            show this help
EOF
}

logslice_die() {
  printf 'logslice: %s\n' "$*" >&2
  exit 2
}

logslice_validate_timestamp() {
  local value="$1"
  local label="$2"
  if [[ ! "$value" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$ ]]; then
    logslice_die "$label must use YYYY-MM-DDTHH:MM:SS"
  fi
}

logslice_validate_file() {
  local file="$1"
  [[ -n "$file" ]] || logslice_die "--file is required"
  [[ -f "$file" ]] || logslice_die "not a regular file: $file"
  [[ -r "$file" ]] || logslice_die "not readable: $file"
}

logslice_filter() {
  local file="$1"
  local from="$2"
  local to="$3"
  local keep_unparsed="$4"

  awk -v from="$from" -v to="$to" -v keep="$keep_unparsed" '
    BEGIN {
      if (from != "" && to != "" && from > to) {
        print "logslice: --from must not be after --to" > "/dev/stderr"
        exit 2
      }
    }
    {
      line = $0
      if (match(line, /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/)) {
        ts = substr(line, RSTART, RLENGTH)
        if ((from == "" || ts >= from) && (to == "" || ts <= to)) {
          print line
        }
      } else if (keep == "1") {
        print line
      }
    }
  ' "$file"
}

logslice_count() {
  local file="$1"
  awk 'END { print NR + 0 }' "$file"
}

logslice_unparsed_count() {
  local file="$1"
  awk '
    {
      if (!match($0, /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/)) {
        count++
      }
    }
    END { print count + 0 }
  ' "$file"
}

logslice_matched_count() {
  local file="$1"
  local from="$2"
  local to="$3"
  local keep_unparsed="$4"
  logslice_filter "$file" "$from" "$to" "$keep_unparsed" | awk 'END { print NR + 0 }'
}

logslice_summary() {
  local file="$1"
  local from="$2"
  local to="$3"
  local keep_unparsed="$4"
  local total
  local matched
  local unparsed
  total=$(logslice_count "$file")
  matched=$(logslice_matched_count "$file" "$from" "$to" "$keep_unparsed")
  unparsed=$(logslice_unparsed_count "$file")
  printf 'total=%s matched=%s unparsed=%s\n' "$total" "$matched" "$unparsed"
}
