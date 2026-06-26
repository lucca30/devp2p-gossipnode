package main

import "testing"

func TestIdForIsDeterministic(t *testing.T) {
	a := idFor("olá devp2p")
	b := idFor("olá devp2p")
	if a != b {
		t.Fatalf("idFor não determinístico: %d != %d", a, b)
	}
	if a == idFor("outra msg") {
		t.Fatalf("idFor colidiu para textos diferentes")
	}
}
