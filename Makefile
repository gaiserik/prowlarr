.PHONY: build run test scan lint check update
build:
	docker build -t prowlarr:dev .
run:
	docker run --rm -it --name prowlarr-dev -p 127.0.0.1:9696:9696 --read-only --tmpfs /tmp \
	  --cap-drop ALL --security-opt no-new-privileges:true prowlarr:dev
test:
	scripts/test.sh
scan:
	scripts/scan.sh
lint:
	scripts/lint.sh
check: lint build test scan
# make update            latest stable version / dernière version stable
# make update VERSION=x  exact version / version précise
update:
	scripts/update.sh $(VERSION)
