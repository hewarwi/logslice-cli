#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
help_text=$("$ROOT/bin/logslice" --help)
if [[ "$help_text" != *"Usage: logslice"* ]]; then
  printf 'help output missing usage\n' >&2
  exit 1
fi
printf 'ok - help output\n'
