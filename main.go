package main

import (
	"crypto/ecdsa"
	"flag"
	"fmt"
	"net"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/ethereum/go-ethereum/crypto"
	"github.com/ethereum/go-ethereum/p2p"
	"github.com/ethereum/go-ethereum/p2p/enode"
)

func main() {
	var (
		name       = flag.String("name", "node", "rótulo do nó nos logs")
		port       = flag.Int("port", 30301, "porta TCP de escuta (localhost)")
		keyHex     = flag.String("key", "", "chave do nó em hex (aleatória se vazia)")
		peersFlag  = flag.String("peers", "", "enodes estáticos separados por vírgula")
		say        = flag.String("say", "", "se setado, origina esta mensagem ~2s após subir")
		printEnode = flag.Bool("print-enode", false, "imprime o enode e sai")
	)
	flag.Parse()

	key := loadKey(*keyHex)

	if *printEnode {
		fmt.Println(enodeURL(key, *port))
		return
	}

	n := newNode(*name)
	srv := &p2p.Server{Config: p2p.Config{
		PrivateKey:  key,
		MaxPeers:    50,
		Name:        *name,
		NoDiscovery: true, // topologia manual (static peers) — 100% offline
		ListenAddr:  fmt.Sprintf("127.0.0.1:%d", *port),
		StaticNodes: parsePeers(*peersFlag),
		Protocols:   []p2p.Protocol{n.protocol()},
	}}

	if err := srv.Start(); err != nil {
		fmt.Fprintln(os.Stderr, "erro ao iniciar server:", err)
		os.Exit(1)
	}
	defer srv.Stop()
	n.logf("no ar — %s", srv.Self().URLv4())

	if *say != "" {
		go func() {
			time.Sleep(2 * time.Second) // espera os static dials completarem
			n.originate(*say)
		}()
	}

	sig := make(chan os.Signal, 1)
	signal.Notify(sig, syscall.SIGINT, syscall.SIGTERM)
	<-sig
	n.logf("encerrando")
}

func loadKey(hex string) *ecdsa.PrivateKey {
	if hex == "" {
		k, err := crypto.GenerateKey()
		if err != nil {
			panic(err)
		}
		return k
	}
	k, err := crypto.HexToECDSA(strings.TrimPrefix(hex, "0x"))
	if err != nil {
		panic(fmt.Errorf("chave inválida: %w", err))
	}
	return k
}

func enodeURL(key *ecdsa.PrivateKey, port int) string {
	return enode.NewV4(&key.PublicKey, net.ParseIP("127.0.0.1"), port, port).URLv4()
}

func parsePeers(csv string) []*enode.Node {
	var out []*enode.Node
	for _, s := range strings.Split(csv, ",") {
		s = strings.TrimSpace(s)
		if s == "" {
			continue
		}
		nd, err := enode.ParseV4(s)
		if err != nil {
			panic(fmt.Errorf("enode inválido %q: %w", s, err))
		}
		out = append(out, nd)
	}
	return out
}
