package main

import "hash/fnv"

const (
	protoName    = "demo"
	protoVersion = uint(1)
	protoLength  = uint64(1) // 1 message code: msgGossip
)

const msgGossip uint64 = 0x00

// gossipMsg é a única mensagem trafegada e relayada pela malha.
// RLP-encodável (campos exportados) — p2p.Send/Msg.Decode cuidam da serialização.
type gossipMsg struct {
	ID   uint64 // id único atribuído na origem, usado para dedup (seen-cache)
	Hops uint32 // número de relays até aqui
	Text string
}

// idFor deriva um id determinístico do texto (FNV-1a 64-bit).
func idFor(text string) uint64 {
	h := fnv.New64a()
	_, _ = h.Write([]byte(text))
	return h.Sum64()
}
