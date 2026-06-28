# devp2p-gossipnode

Um nó P2P mínimo construído sobre a biblioteca `p2p` do [go-ethereum](https://github.com/ethereum/go-ethereum) — a mesma stack DevP2P que o Geth e o Bor usam. Ele expõe um subprotocolo próprio (`demo/1`) e faz **relay (gossip)** de uma mensagem por uma malha de nós em `localhost`.

Material de apoio do workshop "DevP2P na prática". A apresentação é o centro; este repo é para você rodar em casa, com calma.

## Playground guiado

```bash
make play       # passo a passo: mostra cada comando, você dá Enter, vê o resultado
make etapa1     # só identidade (chave → enode → ENR)
make etapa2     # só discovery (crawl da DHT — precisa de internet)
make etapa3     # só conexão (rlpx ping — precisa de internet)
make etapa4     # só gossip (relay A→B→C, local)
```
`make play` percorre as 4 etapas; cada `make etapaN` roda uma só, pra repetir à vontade.

## Rode em casa em 2 comandos

```bash
git clone https://github.com/lucca30/devp2p-gossipnode && cd devp2p-gossipnode
make demo
```

`make demo` builda, sobe 3 nós em linha **A → B → C** (static peers, sem discovery, 100% local), origina uma mensagem em A e você vê o relay propagar até C. `make stop` encerra.

## O que olhar

- `proto.go` — o subprotocolo `demo/1` e a mensagem (`gossipMsg`).
- `node.go` — `protocol()` (o `p2p.Protocol`), o handler `run` (roda após o handshake RLPx + negociação de capability), o **seen-cache** que corta loops, e o `relay`.
- `main.go` — o `p2p.Server`, static peers e a originação.

## Explorando além

```bash
go run . -name X -port 30311 -peers <enode>   # sobe um nó avulso e conecta a outro
go run . -key <hex> -port 30311 -print-enode  # imprime o enode (chave fixa = enode estável)
```

Requer Go 1.25+. Offline-friendly: rode `go mod download` uma vez com internet.
