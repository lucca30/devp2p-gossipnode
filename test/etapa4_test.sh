#!/usr/bin/env bash
set -uo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$DIR" && bash scripts/play.sh etapa4 2>&1)"
echo "$out" | grep -q "(hops=2)" || { echo "FAIL: relay did not reach hops=2"; echo "$out"; exit 1; }
# nós devem ter sido encerrados (sem pid files pendentes)
[ -f "$DIR/bin/c.pid" ] && { echo "FAIL: nodes not stopped"; exit 1; }
echo "etapa4_test: OK"
