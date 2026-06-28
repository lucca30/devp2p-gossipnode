#!/usr/bin/env bash
set -uo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$DIR" && bash scripts/play.sh etapa1 2>&1)"
echo "$out" | grep -q "enr:"                  || { echo "FAIL: no enr printed"; echo "$out"; exit 1; }
echo "$out" | grep -q "5 key/value pairs"     || { echo "FAIL: enrdump did not show 5 pairs"; echo "$out"; exit 1; }
echo "etapa1_test: OK"
