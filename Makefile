.PHONY: build demo etapa4 stop test clean play smoke etapa1 etapa2 etapa3

build:
	go build -o ./bin/gossipnode .

demo: build
	@bash scripts/play.sh etapa4

etapa4:
	@bash scripts/play.sh etapa4

stop:
	@bash scripts/stop.sh

test:
	go test ./... -v

clean:
	@bash scripts/stop.sh 2>/dev/null || true
	rm -rf ./bin

play:
	@INTERACTIVE=1 bash scripts/play.sh all

etapa1:
	@bash scripts/play.sh etapa1

etapa2:
	@bash scripts/play.sh etapa2

etapa3:
	@bash scripts/play.sh etapa3

smoke:
	@for t in test/*.sh; do echo "== $$t =="; bash "$$t" || exit 1; done
