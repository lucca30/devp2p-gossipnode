#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
for p in a b c; do
  if [ -f "./bin/$p.pid" ]; then
    kill "$(cat ./bin/$p.pid)" 2>/dev/null || true
    rm -f "./bin/$p.pid"
  fi
done
echo "nós encerrados."
