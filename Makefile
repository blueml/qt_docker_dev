QT_VERSION = 6.12.1
QT_SKIP    = qtwebengine qtwebview
BUILD_TYPE = Release
JOBS       = 4
IMAGE      = qt-dev
DOCKER     = docker

ROOT   := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
OUTDIR ?= $(ROOT)qt6

BUILD_ARGS = \
	--build-arg QT_VERSION=$(QT_VERSION) \
	--build-arg QT_PREFIX=$(OUTDIR) \
	--build-arg QT_SKIP="$(QT_SKIP)" \
	--build-arg BUILD_TYPE=$(BUILD_TYPE) \
	--build-arg JOBS=$(JOBS)

QTC_VERSION ?= 21.0.1
QTC_OUTDIR  ?= $(ROOT)qtcreator

.PHONY: all build image shell clean help creator

all: build

help:
	@echo "make build   - build Qt $(QT_VERSION) and export it to $(OUTDIR)"
	@echo "make image   - build dev image '$(IMAGE):$(QT_VERSION)' (toolchain + Qt)"
	@echo "make shell   - run a shell in the dev image with the cwd mounted"
	@echo "make clean   - remove $(OUTDIR)"
	@echo "Vars: QT_VERSION QT_SKIP BUILD_TYPE JOBS OUTDIR IMAGE"

build:
	mkdir -p $(OUTDIR)
	DOCKER_BUILDKIT=1 $(DOCKER) build $(BUILD_ARGS) \
		--target artifacts --output type=local,dest=$(OUTDIR) $(ROOT)

creator:
	@test -x $(OUTDIR)/bin/qmake || { echo "Qt not found in $(OUTDIR); run 'make build' first"; exit 1; }
	mkdir -p $(QTC_OUTDIR)
	DOCKER_BUILDKIT=1 $(DOCKER) build -f $(ROOT)Dockerfile.creator \
		--build-arg QTC_VERSION=$(QTC_VERSION) \
		--build-arg QT_PREFIX=$(OUTDIR) \
		--build-arg QTC_PREFIX=$(QTC_OUTDIR) \
		--build-arg BUILD_TYPE=$(BUILD_TYPE) \
		--build-arg JOBS=$(JOBS) \
		--build-context qt=$(OUTDIR) \
		--target artifacts --output type=local,dest=$(QTC_OUTDIR) $(ROOT)

image:
	DOCKER_BUILDKIT=1 $(DOCKER) build $(BUILD_ARGS) \
		--target dev -t $(IMAGE):$(QT_VERSION) $(ROOT)

shell:
	$(DOCKER) run --rm -it -v $(CURDIR):/workspace $(IMAGE):$(QT_VERSION) bash

clean:
	rm -rf $(OUTDIR)
