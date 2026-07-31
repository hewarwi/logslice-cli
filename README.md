# logslice-cli

`logslice` extracts lines from timestamped log files between two ISO-8601
boundaries. It is built for audit work where a full file is too large and
`grep` is too blunt.

## Behavior

- Reads a regular file and compares the leading `YYYY-MM-DDTHH:MM:SS` token.
- `--from` and `--to` are inclusive; either bound can be omitted.
- Lines without a timestamp are skipped unless `--keep-unparsed` is set.
- `--summary` prints total, matched, and unparsed counts.
- Exits `2` for bad arguments, unreadable files, or an inverted window.

## Usage

```sh
bin/logslice --file examples/audit.log \
  --from 2024-05-01T10:01:00 --to 2024-05-01T10:03:59
```

Example output:

```text
2024-05-01T10:01:12Z auth ok user=ana
2024-05-01T10:03:44Z auth fail user=bo
```

Count a window without printing every line:

```sh
bin/logslice --file examples/audit.log \
  --from 2024-05-01T10:00:00 --to 2024-05-01T10:10:00 --summary
```

## Caveats

- Timestamp comparison is lexicographic, so keep one timezone and format.
- The filter does not parse month names, syslog prefixes, or multiline events.
- The script expects Bash 4+ and common POSIX tools (`awk`, `mktemp`).

## Tests

```sh
tests/run_tests.sh
```
