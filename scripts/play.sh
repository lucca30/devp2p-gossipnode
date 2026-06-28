#!/usr/bin/env bash
# Playground runner para o workshop DevP2P.
# Fonte da verdade dos comandos. `make etapaN` roda direto; `make play` confirma cada comando.
set -uo pipefail

DEVP2P="github.com/ethereum/go-ethereum/cmd/devp2p@v1.17.4"

# chaves de dev FIXAS (não usar em produção) → enodes determinísticos
KEYA=0101010101010101010101010101010101010101010101010101010101010101
KEYB=0202020202020202020202020202020202020202020202020202020202020202
KEYC=0303030303030303030303030303030303030303030303030303030303030303

# bootnodes mainnet (Ethereum L1) para o rlpx ping da etapa3
BOOTNODES=(
  "enode://4aeb4ab6c14b23e2c4cfdce879c04b0748a20d8e9b59e25ded2a08143e265c6c25936e74cbc8e641e3312ca288673d91f2f93f8e277de3cfa444ecdaaf982052@157.90.35.166:30303"
  "enode://2b252ab6a1d0f971d9722cb839a42cb81db019ba44c08754628ab4a823487071b5695317c8ccd085219c3a03af063495b2f1da8d18218da2d6a82981b45e6ffc@65.108.70.101:30303"
  "enode://d860a01f9722d78051619d1e2351aba3f43f943f6f00718d1b9baa4101932a1f5011f16bb2b1bb35db20d6fe28fa0bf09636d26a87d31de9ec6203eeedb1f666@18.138.108.67:30303"
)

c_dim="\033[2m"; c_cmd="\033[36m"; c_off="\033[0m"; c_hd="\033[35m"

prompt_continue() {            # Enter=segue · r=repete · q=sai
  printf '  %b[Enter] próximo · [r] repetir · [q] sair%b ' "$c_dim" "$c_off"
  local k; IFS= read -r k </dev/tty || k=q
  case "$k" in
    q|Q) echo; echo "saindo."; exit 130 ;;
    r|R) return 1 ;;            # sinaliza "repetir"
    *)   return 0 ;;
  esac
}

run_step() {                   # $1=descrição  $2=comando
  while :; do
    printf '\n  %b# %s%b\n  %b$ %s%b\n' "$c_dim" "$1" "$c_off" "$c_cmd" "$2" "$c_off"
    if [ "${INTERACTIVE:-0}" = 1 ]; then
      prompt_continue || continue   # 'r' → reimprime e re-pergunta
    fi
    eval "$2"
    break
  done
}

banner() { printf '\n%b━━ %s %b\n' "$c_hd" "$1" "$c_off"; }

need_internet() {              # 0 = online
  [ "${FORCE_OFFLINE:-0}" = 1 ] && return 1
  curl -sI --max-time 3 https://github.com >/dev/null 2>&1 && return 0
  command -v nc >/dev/null 2>&1 && nc -z -w3 1.1.1.1 443 >/dev/null 2>&1
}

wait_for() {                   # $1=arquivo  $2=padrão (espera ~8s)
  local i; for i in $(seq 1 40); do grep -q "$2" "$1" 2>/dev/null && return 0; sleep 0.2; done
  return 1
}

start_node() {                 # $1=nome $2=key $3=porta $4=peers $5=say
  mkdir -p ./bin
  local args=(-name "$1" -key "$2" -port "$3")
  [ -n "$4" ] && args+=(-peers "$4")
  [ -n "$5" ] && args+=(-say "$5")
  ./bin/gossipnode "${args[@]}" > "./bin/$1.log" 2>&1 &
  echo $! > "./bin/${1,,}.pid"
}

# etapas são preenchidas em tasks seguintes
etapa1() {
  banner "Etapa 1 · Identidade"
  rm -f demo.key demo.enr
  run_step "gera a node key secp256k1" \
    "go run $DEVP2P key generate demo.key"
  run_step "empacota a chave num enode://" \
    "go run $DEVP2P key to-enode -ip 127.0.0.1 -tcp 30303 demo.key"
  run_step "monta o ENR assinado (EIP-778)" \
    "go run $DEVP2P key to-enr -ip 127.0.0.1 -tcp 30303 -udp 30303 demo.key | tee demo.enr"
  run_step "abre o ENR: Node ID + 5 pares" \
    "go run $DEVP2P enrdump \"\$(cat demo.enr)\""
}
etapa2() {
  banner "Etapa 2 · Discovery (crawl da DHT)"
  if ! need_internet; then
    echo "  precisa de internet — pulando. Veja a saída real no slide 9."
    return 0
  fi
  run_step "varre a DHT a partir dos bootnodes (~30s)" \
    "go run $DEVP2P discv4 crawl --timeout 30s nodes.json"
  run_step "conta os ENRs achados" \
    "go run $DEVP2P nodeset info nodes.json"
}
etapa3() {
  banner "Etapa 3 · Conexão (rlpx ping)"
  if ! need_internet; then
    echo "  precisa de internet — pulando. Veja o Hello real no slide 10."
    return 0
  fi
  local b
  for b in "${BOOTNODES[@]}"; do
    local cmd="go run $DEVP2P rlpx ping '$b'"
    printf '\n  %b# handshake RLPx + Hello (capabilities)%b\n  %b$ %s%b\n' "$c_dim" "$c_off" "$c_cmd" "$cmd" "$c_off"
    [ "${INTERACTIVE:-0}" = 1 ] && { prompt_continue || continue; }
    local res; res="$(eval "$cmd" 2>&1)"
    printf '%s\n' "$res"
    if printf '%s\n' "$res" | grep -q "Caps:"; then return 0; fi
    echo "  (esse bootnode recusou/indisponível — tentando o próximo)"
  done
  echo "  nenhum bootnode respondeu agora — tente de novo (a rede pública varia)."
}
etapa4() {
  banner "Etapa 4 · Gossip (A→B→C, local)"
  bash scripts/stop.sh >/dev/null 2>&1 || true
  run_step "compila o nó" "go build -o ./bin/gossipnode ."
  local EC EB
  EC=$(./bin/gossipnode -key "$KEYC" -port 30303 -print-enode)
  EB=$(./bin/gossipnode -key "$KEYB" -port 30302 -print-enode)
  run_step "sobe C (fim da linha)" "start_node C $KEYC 30303 '' '' && wait_for ./bin/C.log 'no ar' && cat ./bin/C.log"
  run_step "sobe B e disca C"      "start_node B $KEYB 30302 '$EC' '' && wait_for ./bin/B.log 'peer conectado' && cat ./bin/B.log"
  run_step "A origina → relay A→B→C" "start_node A $KEYA 30301 '$EB' 'olá, devp2p!' && wait_for ./bin/C.log 'recv' && sleep 0.5 && cat ./bin/A.log ./bin/B.log ./bin/C.log"
  run_step "encerra os nós" "bash scripts/stop.sh"
}

all() { etapa1; etapa2; etapa3; etapa4; }

main() {
  trap 'bash scripts/stop.sh >/dev/null 2>&1 || true' EXIT
  case "${1:-all}" in
    etapa1) etapa1 ;;
    etapa2) etapa2 ;;
    etapa3) etapa3 ;;
    etapa4) etapa4 ;;
    all)    all ;;
    *) echo "uso: play.sh [etapa1|etapa2|etapa3|etapa4|all]" >&2; exit 2 ;;
  esac
}

if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
  cd "$(dirname "$0")/.."
  main "$@"
fi
