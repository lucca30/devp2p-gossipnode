.PHONY: build demo stop test clean play smoke

build:
	go build -o ./bin/gossipnode .

demo: build
	@bash scripts/demo.sh

stop:
	@bash scripts/stop.sh

test:
	go test ./... -v

clean:
	@bash scripts/stop.sh 2>/dev/null || true
	rm -rf ./bin

play:
	@INTERACTIVE=1 bash scripts/play.sh all

smoke:
	@for t in test/*.sh; do echo "== $$t =="; bash "$$t" || exit 1; done
