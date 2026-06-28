#!/usr/bin/env bash
set -uo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$DIR" && FORCE_OFFLINE=1 bash scripts/play.sh etapa3 2>&1)"
echo "$out" | grep -qi "precisa de internet" || { echo "FAIL: no offline message"; echo "$out"; exit 1; }
echo "$out" | grep -qi "ainda não implementada" && { echo "FAIL: still stub"; exit 1; }
echo "etapa3_offline_test: OK"
