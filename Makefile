.DEFAULT_GOAL := help
.NOTPARALLEL:
.PHONY: help setup prepare test build check release legacy-test legacy-build
help:
	@echo 'NEC + EGA | make release (unpack), make setup, make test, make build, make check'
	@echo '8088 archive | make legacy-test, make legacy-build'
setup:
	./scripts/setup.sh
release:
	python3 scripts/ega-config.py unpack
prepare:
	bash scripts/ega-prepare.sh
test: prepare
	./scripts/fast-nec-test.sh nec163
	./scripts/fast-nec-cache.sh nec163
build: prepare
	cd build/gw-nec163 && ../../scripts/gowin.sh board.tcl >runlog 2>&1
	$(MAKE) check
check:
	python3 scripts/timing.py nec163
	python3 scripts/ega-config.py check
legacy-test:
	./scripts/test.sh
legacy-build:
	./scripts/build.sh
