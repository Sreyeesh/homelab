#!/usr/bin/env bash
set -euo pipefail

trap 'echo "Error on line $LINENO" >&2' ERR

if [[ "${1:-}" == "--dry-run" ]]; then
  echo "Dry run: would triage ${2:-<missing-file>}"
  exit 0
fi

file="${1:-}"
if [[ -z "$file" || ! -s "$file" ]]; then
  echo "Usage: $0 [--dry-run] <logfile>" >&2
  exit 1
fi

total=$(wc -l <"$file")
errors=$(grep -cE 'ERROR|5[0-9]{2}' "$file" || true)

echo "Lines: $total | Errors/5xx: $errors"
grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$file" | sort | uniq -c | sort -nr | head -n 3 || true
