.PHONY: setup prepare test build check
setup:
	./scripts/setup.sh
prepare:
	./scripts/build.sh --prepare
test:
	./scripts/test.sh
build:
	./scripts/build.sh
check:
	python3 scripts/timing.py safevga
	python3 scripts/check.py
