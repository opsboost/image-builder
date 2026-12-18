test:
	./tests/install_bash_unit.sh
	./tests/bash_unit tests/test_composition.sh
	./tests/bash_unit tests/test_image-builder.sh

test-boot:
	./tests/bash_unit tests/test_boot_9front.sh

CFG_PROVISION ?= ../machines-config
CFG_SERVICES ?= ../cfg-services
PROVISIONER_BIN ?=
PODMAN ?= podman
ROUTER_IMPLS ?= $(or $(ROUTER_IMPL),lighttpd go)

test-provision:
	@[ -n "$(PROVISIONER_BIN)" ] || { echo "test-provision: set PROVISIONER_BIN to a directory with a linux provisioner"; exit 1; }
	./tests/install_bash_unit.sh
	failed=""; for impl in $(ROUTER_IMPLS); do \
		echo "== router $${impl}"; \
		$(PODMAN) run --rm --security-opt label=disable -v $(CURDIR):/ib:ro -v $(abspath $(CFG_PROVISION)):/cfg-provision:ro \
			-v $(abspath $(CFG_SERVICES)):/cfg-services:ro -e CFG_SERVICES=/cfg-services \
			-v $(abspath $(PROVISIONER_BIN)):/provisioner-bin:ro -e PROVISIONER_BIN=/provisioner-bin \
			-e ROUTER_IMPL=$${impl} \
			-e CFG_PROVISION=/cfg-provision docker.io/library/ubuntu:24.04 bash -c \
			'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
				lighttpd lighttpd-mod-wolfssl curl openssl python3 ca-certificates git >/dev/null && \
			cd /ib && ./tests/bash_unit tests/test_provision_lighttpd.sh' || failed="$${failed} $${impl}"; \
	done; \
	[ -z "$${failed}" ] || { echo "test-provision failed for:$${failed}"; exit 1; }
