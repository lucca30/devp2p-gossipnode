#!/usr/bin/env bash
# Unit tests for scripts/play.sh helpers (sourced, not executed).
set -uo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$DIR/scripts/play.sh"

fail() { echo "FAIL: $1"; exit 1; }

# run_step in non-interactive mode prints the command and executes it
out="$(INTERACTIVE=0 run_step "diz olá" "echo HELLO_FROM_STEP" 2>&1)"
echo "$out" | grep -q "diz olá"          || fail "desc not printed"
echo "$out" | grep -q "echo HELLO_FROM_STEP" || fail "command not printed"
echo "$out" | grep -q "HELLO_FROM_STEP"  || fail "command not executed"

# need_internet honors FORCE_OFFLINE
if FORCE_OFFLINE=1 need_internet; then fail "need_internet should be false when FORCE_OFFLINE=1"; fi

echo "play_test: OK"
