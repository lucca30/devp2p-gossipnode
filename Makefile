.PHONY: build demo stop test clean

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
