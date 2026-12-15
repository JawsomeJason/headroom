.PHONY: lint test helper
SCRIPTS = bin/headroom test/stubs/* test/capture-linux.sh test/capture-macos.sh

lint:
	shellcheck $(SCRIPTS)
	shfmt -d $(SCRIPTS)

helper:
	@if [ "$$(uname -s)" = Darwin ]; then /usr/bin/clang -O2 -Wall -Wextra -o libexec/headroom-footprint libexec/headroom-footprint.c; fi

test: helper
	bats test
