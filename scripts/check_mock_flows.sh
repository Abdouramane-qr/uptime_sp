#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${1:-report}" # report | strict

PATTERN='mock|Mock|TODO|stub|fake|placeholder'
TARGET_DIR="$ROOT_DIR/lib"

if [ ! -d "$TARGET_DIR" ]; then
  echo "[SP-MOCK] ERROR: missing target dir: $TARGET_DIR"
  exit 2
fi

MATCHES="$(
  rg -n -S "$PATTERN" "$TARGET_DIR" || true
)"
MATCHES="$(printf "%s\n" "$MATCHES" | grep -v '/lib/core/config/env.dart:' || true)"
COUNT=0
if [ -n "$MATCHES" ]; then
  COUNT="$(printf "%s\n" "$MATCHES" | wc -l | tr -d ' ')"
fi

echo "[SP-MOCK] mode=$MODE"
echo "[SP-MOCK] matches=$COUNT"

if [ "$COUNT" -gt 0 ]; then
  printf "%s\n" "$MATCHES"
fi

if [ "$MODE" = "strict" ] && [ "$COUNT" -gt 0 ]; then
  echo "[SP-MOCK] FAIL: mock markers detected in strict mode"
  exit 1
fi

echo "[SP-MOCK] PASS"
exit 0
