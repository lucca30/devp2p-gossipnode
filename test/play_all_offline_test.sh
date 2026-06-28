#!/usr/bin/env bash
# Non-interactive, offline: etapa1+etapa4 run; etapa2/3 skip; nodes stopped.
set -uo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$DIR" && FORCE_OFFLINE=1 INTERACTIVE=0 bash scripts/play.sh all 2>&1)"
echo "$out" | grep -q "5 key/value pairs" || { echo "FAIL: etapa1 didn't run"; echo "$out"; exit 1; }
echo "$out" | grep -q "(hops=2)"          || { echo "FAIL: etapa4 didn't relay"; echo "$out"; exit 1; }
echo "$out" | grep -qi "precisa de internet" || { echo "FAIL: etapa2/3 didn't skip offline"; exit 1; }
[ -f "$DIR/bin/c.pid" ] && { echo "FAIL: nodes not stopped"; exit 1; }
echo "play_all_offline_test: OK"
