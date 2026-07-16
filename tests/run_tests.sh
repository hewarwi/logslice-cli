#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
BIN="$ROOT/bin/logslice"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  local label="$3"
  [[ "$actual" == "$expected" ]] || fail "$label: expected [$expected], got [$actual]"
}

cat > "$TMP/app.log" <<'EOF'
2024-05-01T10:00:05Z boot ok
2024-05-01T10:01:12Z auth ok user=ana
2024-05-01T10:03:44Z auth fail user=bo
2024-05-01T10:05:00Z audit start
2024-05-01T10:07:30Z audit done
2024-05-01T10:09:59Z auth ok user=cy
2024-05-01T10:12:00Z shutdown
no timestamp line
EOF

test_inclusive_window() {
  local out
  out=$("$BIN" --file "$TMP/app.log" --from 2024-05-01T10:01:00 --to 2024-05-01T10:03:59)
  assert_eq "$out" $'2024-05-01T10:01:12Z auth ok user=ana\n2024-05-01T10:03:44Z auth fail user=bo' "inclusive window"
}

test_open_start() {
  local out
  out=$("$BIN" --file "$TMP/app.log" --to 2024-05-01T10:00:05)
  assert_eq "$out" "2024-05-01T10:00:05Z boot ok" "open start"
}

test_keep_unparsed() {
  local out
  out=$("$BIN" --file "$TMP/app.log" --from 2024-05-01T10:12:00 --keep-unparsed)
  assert_eq "$out" $'2024-05-01T10:12:00Z shutdown\nno timestamp line' "keep unparsed"
}

test_summary() {
  local out
  out=$("$BIN" --file "$TMP/app.log" --from 2024-05-01T10:01:00 --to 2024-05-01T10:03:59 --summary)
  assert_eq "$out" "total=8 matched=2 unparsed=1" "summary"
}

test_rejects_inverted_window() {
  if "$BIN" --file "$TMP/app.log" --from 2024-05-01T10:05:00 --to 2024-05-01T10:00:00 >/dev/null 2>&1; then
    fail "inverted window should exit non-zero"
  fi
}

test_requires_bound() {
  if "$BIN" --file "$TMP/app.log" >/dev/null 2>&1; then
    fail "missing window should exit non-zero"
  fi
}

test_rejects_missing_file() {
  if "$BIN" --file "$TMP/missing.log" --from 2024-05-01T10:00:00 >/dev/null 2>&1; then
    fail "missing file should exit non-zero"
  fi
}

test_inclusive_window
test_open_start
test_keep_unparsed
test_summary
test_rejects_inverted_window
test_requires_bound
test_rejects_missing_file

printf 'ok - 7 tests\n'
