package main

import (
	"fmt"
	"net"

	"github.com/ethereum/go-ethereum/crypto"
	"github.com/ethereum/go-ethereum/p2p"
	"github.com/ethereum/go-ethereum/p2p/enode"
)

func main() {
	key, _ := crypto.GenerateKey()
	url := enode.NewV4(&key.PublicKey, net.ParseIP("127.0.0.1"), 30301, 30301).URLv4()
	fmt.Println("enode:", url)

	srv := &p2p.Server{Config: p2p.Config{
		PrivateKey:  key,
		MaxPeers:    10,
		NoDiscovery: true,
		ListenAddr:  ":30301",
	}}
	if err := srv.Start(); err != nil {
		panic(err)
	}
	fmt.Println("self:", srv.Self().URLv4())
	srv.Stop()
}
