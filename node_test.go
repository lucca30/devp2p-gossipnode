package main

import "testing"

func TestMarkSeenDedup(t *testing.T) {
	n := newNode("T")
	if !n.markSeen(42) {
		t.Fatal("primeira vez deveria ser nova (true)")
	}
	if n.markSeen(42) {
		t.Fatal("segunda vez deveria ser duplicada (false)")
	}
	if !n.markSeen(43) {
		t.Fatal("id diferente deveria ser novo (true)")
	}
}
