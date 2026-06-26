package main

import (
	"fmt"
	"sync"

	"github.com/ethereum/go-ethereum/p2p"
	"github.com/ethereum/go-ethereum/p2p/enode"
)

// peerConn guarda o canal de escrita para um peer conectado.
type peerConn struct {
	peer *p2p.Peer
	rw   p2p.MsgReadWriter
}

// node mantém os peers conectados e o seen-cache para dedup do gossip.
type node struct {
	name  string
	color string

	mu    sync.Mutex
	peers map[enode.ID]*peerConn
	seen  map[uint64]bool
}

var palette = map[byte]string{
	'A': "\x1b[35m", 'B': "\x1b[36m", 'C': "\x1b[32m",
}

func newNode(name string) *node {
	c := "\x1b[33m"
	if len(name) > 0 {
		if p, ok := palette[name[0]]; ok {
			c = p
		}
	}
	return &node{
		name:  name,
		color: c,
		peers: make(map[enode.ID]*peerConn),
		seen:  make(map[uint64]bool),
	}
}

func (n *node) logf(format string, a ...interface{}) {
	fmt.Printf("%s[%s]\x1b[0m %s\n", n.color, n.name, fmt.Sprintf(format, a...))
}

// markSeen registra o id; retorna true se for a primeira vez (mensagem nova).
func (n *node) markSeen(id uint64) bool {
	n.mu.Lock()
	defer n.mu.Unlock()
	if n.seen[id] {
		return false
	}
	n.seen[id] = true
	return true
}

// protocol devolve o p2p.Protocol que o Server roda por peer conectado.
func (n *node) protocol() p2p.Protocol {
	return p2p.Protocol{
		Name:    protoName,
		Version: protoVersion,
		Length:  protoLength,
		Run:     n.run,
	}
}

// run roda uma vez por peer, DEPOIS do handshake RLPx + negociação de capability.
func (n *node) run(peer *p2p.Peer, rw p2p.MsgReadWriter) error {
	id := peer.ID()
	n.mu.Lock()
	n.peers[id] = &peerConn{peer: peer, rw: rw}
	n.mu.Unlock()
	n.logf("peer conectado: %s (handshake demo/1 ok)", id.String()[:8])

	defer func() {
		n.mu.Lock()
		delete(n.peers, id)
		n.mu.Unlock()
		n.logf("peer saiu: %s", id.String()[:8])
	}()

	for {
		msg, err := rw.ReadMsg()
		if err != nil {
			return err
		}
		if msg.Code != msgGossip {
			_ = msg.Discard()
			continue
		}
		var gm gossipMsg
		if err := msg.Decode(&gm); err != nil {
			return err
		}
		n.onGossip(peer, gm)
	}
}

// onGossip processa uma mensagem recebida: dedup + relay para os demais peers.
func (n *node) onGossip(from *p2p.Peer, gm gossipMsg) {
	if !n.markSeen(gm.ID) {
		return // já vista → não relaya (corta loops)
	}
	n.logf("recv %q (hops=%d) de %s", gm.Text, gm.Hops, from.ID().String()[:8])
	n.relay(gm, from.ID())
}

// relay reenvia a mensagem para todos os peers exceto a origem imediata.
func (n *node) relay(gm gossipMsg, exclude enode.ID) {
	gm.Hops++
	n.mu.Lock()
	targets := make([]*peerConn, 0, len(n.peers))
	for id, pc := range n.peers {
		if id != exclude {
			targets = append(targets, pc)
		}
	}
	n.mu.Unlock()
	for _, pc := range targets {
		if err := p2p.Send(pc.rw, msgGossip, gm); err != nil {
			n.logf("falha ao enviar para %s: %v", pc.peer.ID().String()[:8], err)
			continue
		}
		n.logf("relay → %s (hops=%d)", pc.peer.ID().String()[:8], gm.Hops)
	}
}

// originate cria uma mensagem nova nesta origem e a propaga.
func (n *node) originate(text string) {
	gm := gossipMsg{ID: idFor(text), Hops: 0, Text: text}
	n.markSeen(gm.ID)
	n.logf("origina %q", text)
	n.relay(gm, enode.ID{}) // exclude vazio: não corresponde a nenhum peer
}
