#
# ========================
# Makefile for Go projects
# ========================
#

MAKEFILE := $$(realpath Makefile)
MASTER   := $$(realpath ../master-Makefile)
SHELL    = /bin/bash
CP       = /bin/cp
CPF      = /bin/cp -f
MD       = /bin/mkdir
MP       = /bin/mkdir -p
MV       = /bin/mv
MVF      = /bin/mv -f
RM       = /bin/rm
RMF      = /bin/rm -f

INSTALL := $(HOME)/bingo
PUBLISH := $(HOME)/Public/software/golang
PKG_PATH := main
BINARY_NAME := $$(cat go.mod | egrep ^module | cut -d ' ' -f2)

# --- Version Information (captured dynamically) ---
VERSION := $(shell cat version.txt 2>/dev/null || echo "0.1.0")
BUILD_DATE := $(shell date +'%Y.%m.%d-%H.%M.%S')
GIT_COMMIT := $(shell git rev-parse HEAD 2>/dev/null || echo "N/A")

# Define the linker flags using all our variables
LDFLAGS := -X $(PKG_PATH).Version=$(VERSION) \
	-X $(PKG_PATH).BuildDate=$(BUILD_DATE) \
	-X $(PKG_PATH).GitCommit=$(GIT_COMMIT)

.PHONY: all run clean targets make test testv format install

targets:
	@\
	echo; \
	echo Valid targets are: `egrep '^[^ :]+:' $(MAKEFILE) | cut -d: -f1 | grep -v '\<targets\>' | grep -v '^[._]' | sort | uniq`; \
	echo

make: _consistency_check
	@go mod tidy
	@go generate ./...
	@go build -ldflags "$(LDFLAGS)" -o $(BINARY_NAME) $(MAKE_ARGS) .
	@sha256sum $(BINARY_NAME)        >.$(BINARY_NAME).sha256

clean: _consistency_check
	@go clean
	@$(RMF) $(BINARY_NAME) .$(BINARY_NAME).sha256

clobber: _consistency_check clean
	@if [[ -d dist ]]; then $(RM) -fr dist; fi

install: _consistency_check
	@install -v -d $(INSTALL)
	@install -v -m 0755 $(BINARY_NAME) $(INSTALL)/$(BINARY_NAME)

_do_not_use_publish: _consistency_check
	@if [[ ! -e $(PUBLISH)/$(BINARY_NAME) ]] \
	then \
		$(MP) $(PUBLISH)/$(BINARY_NAME); \
	elif [[ ! -d $(PUBLISH)/$(BINARY_NAME) ]]; then \
		echo "target exists but is a file not a directory - restructuring..."; \
		if [[ -e $(PUBLISH)/.tmp ]]; \
		then \
			$(RM) -fr $(PUBLISH)/.tmp; \
		fi; \
		$(MP) $(PUBLISH)/.tmp; \
		$(MV) $(PUBLISH)/$(BINARY_NAME)        $(PUBLISH)/.tmp; \
		$(MV) $(PUBLISH)/$(BINARY_NAME).sha245 $(PUBLISH)/.tmp 2>/tmp/e; \
		$(MV) $(PUBLISH)/.tmp $(PUBLISH)/$(BINARY_NAME); \
	fi
	@if [[ ! -d $(PUBLISH)/$(BINARY_NAME) ]]; then $(MP) $(PUBLISH)/$(BINARY_NAME); fi
	@rsink -v   $(BINARY_NAME)        $(PUBLISH)/$(BINARY_NAME)/$(BINARY_NAME)
	@rsink -v  .$(BINARY_NAME).sha256 $(PUBLISH)/$(BINARY_NAME)/.$(BINARY_NAME).sha256

run: _consistency_check
	@./$(BINARY_NAME) $(ARGS)

test: _consistency_check
	@go test ./... $(ARGS)

testv: _consistency_check
	@go test ./... -v $(ARGS)

format: _consistency_check
	@find . -name \*.go -exec go fmt {} \;

_consistency_check:
	@if [[ "$(IGNORE_CONSISTENCY_CHECK)" == "y" || "$(IGNORE_CONSISTENCY_CHECK)" == "Y" ]]; then \
		: ; \
	else \
		if diff $(MAKEFILE) $(MASTER) >/dev/null; \
		then \
			debug "Makefile is up to date"; \
		else \
			echo >&2 "ERROR: The makefile «$(MAKEFILE)» is out of sync with the master «$(MASTER)». You cannot continue until this is resolved."; \
			echo >&2 " NOTE: You can bypass this check by defining the environment variable «IGNORE_CONSISTENCY_CHECK» to be «Y» or «y»."; \
			exit 2; \
		fi; \
	fi

sync:
	@rsink -v $(HOME)/src/go/go-dev/projects/master-Makefile Makefile

_push_down:
	@for d in *; do \
	if [[ -d $$d && -f $$d/Makefile ]]; \
	then \
		if ! diff $$d/Makefile master-Makefile >/dev/null; \
		then \
			$(CP) master-Makefile $$d/Makefile; \
			echo $$d/Makefile was updated; \
		else \
			debug $$d/Makefile is up to date; \
		fi; \
	fi; \
	done

_gr_init:
	@debug "GITHUB_TOKEN = «$(GITHUB_TOKEN)»"
	@debug "GITABB_TOKEN = «$(GITLAB_TOKEN)»"
	@if [[ "$(GITHUB_TOKEN)" == "" && "$(GITLAB_TOKEN)" == "" ]]; then \
		echo >&2 "ERROR: you need to define either GITHUB_TOKEN or GITLAB_TOKEN but not both"; \
		exit 2; \
	fi
	@if [[ "$(GITHUB_TOKEN)" != "" && "$(GITLAB_TOKEN)" != "" ]]; then \
		echo >&2 "ERROR: you can define either GITHUB_TOKEN or GITLAB_TOKEN but not both"; \
		exit 2; \
	fi
	@if [[ ! -f .goreleaser.yaml ]]; then goreleaser init; fi
	@if [[ -f .goreleaser.yaml && ! -s .goreleaser.yaml ]]; then goreleaser init; fi

_gr_snapshot: _gr_init
	@goreleaser release --snapshot --clean

_gr_check: _gr_init
	@goreleaser check

_gr_tag: _gr_init
	@tag="$$(cat version.txt)"; \
	echo "Tag = «$${tag}»"; \
	git tag -f -a "$${tag}" -m "First release"; \
	git push origin :"$${tag}"; \
	git push origin "$${tag}"

_gr_release: _gr_init _gr_all_committed _gr_tag
	@goreleaser build --clean
	@echo 'Built release files into «dist» subdir. Not published yet'

_gr_all_committed: _gr_init
	@status=$$(git status --porcelain); \
	rc=$$?; \
	if [[ $${rc} != 0 ]]; then \
		echo >&2 "ERROR: git status failed (rc $${rc})" \
		exit 2; \
	fi; \
	if [[ "$${status}" != "" ]]; then \
		echo >&2 "ERROR: There are still uncommitted items - you cannot make a release yet:"; \
		echo >&2 "$${status}"; \
		exit 2; \
	fi;

bundle: _gr_init _gr_release _gr_bundle

_gr_bundle:
	version="$$(cat version.txt)"; \
	debug "Version = «$${version}»"; \
	date="$$(today)"; \
	time="$$(date +%H%M%S)"; \
	debug "Date    = «$${date}»"; \
	debug "Time    = «$${time}»"; \
	tarball="$(BINARY_NAME)-$${version}-$${date}.tgz"; \
	debug "tarball = «$${tarball}»"; \
	tar cvzf $(HOME)/tmp/$${tarball} dist/*; \
	dest="$(BINARY_NAME)/$${version}/$${date}/$${time}"; \
	mkdir -pv "$(HOME)/Public/software/golang/$${dest}"; \
	rsink -rv "$(HOME)/tmp/$${tarball}" "$(HOME)/Public/software/golang/$${dest}"; \
	make DEST="$${dest}" BUNDLE_DIR="$(HOME)/Public/software/golang/$${dest}" TARBALL="$${tarball}" _gr_crypto; \
	echo Done

_gr_crypto:
	@echo "you are executing the «_gr_crypto» target"
	@echo "BUNDLE_DIR = «$(BUNDLE_DIR)»"
	@echo "TARBALL    = «$(TARBALL)»"
	@cd $(BUNDLE_DIR); \
	md5sum    "$(TARBALL)" > "$(TARBALL).md5"; \
	sha256sum "$(TARBALL)" > "$(TARBALL).sha256"; \
	gpg -b -a "$(TARBALL)"; \
	exit 0
