#!/usr/bin/env bash
# Sobe uma linha de 3 nós (A→B→C) em localhost e injeta uma mensagem em A.
# A disca B; B disca C. Mensagem originada em A → relay → B → relay → C.
set -euo pipefail
cd "$(dirname "$0")/.."

# Chaves de teste FIXAS (dev-only, não usar em produção) → enodes determinísticos.
KEYA=0101010101010101010101010101010101010101010101010101010101010101
KEYB=0202020202020202020202020202020202020202020202020202020202020202
KEYC=0303030303030303030303030303030303030303030303030303030303030303

mkdir -p ./bin

echo "→ build"
go build -o ./bin/gossipnode .

EB=$(./bin/gossipnode -key "$KEYB" -port 30302 -print-enode)
EC=$(./bin/gossipnode -key "$KEYC" -port 30303 -print-enode)
echo "→ subindo C (fim da linha)"
./bin/gossipnode -name C -key "$KEYC" -port 30303 &        echo $! > ./bin/c.pid
echo "→ subindo B (disca C)"
./bin/gossipnode -name B -key "$KEYB" -port 30302 -peers "$EC" & echo $! > ./bin/b.pid
sleep 1
echo "→ subindo A (disca B) e originando a mensagem"
./bin/gossipnode -name A -key "$KEYA" -port 30301 -peers "$EB" -say "olá, devp2p!" & echo $! > ./bin/a.pid

echo
echo "Observe: [A] origina → relay → [B] recv → relay → [C] recv."
echo "Ctrl-C ou 'make stop' para encerrar."
wait
