# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

`rimshot` is a freshly-scaffolded Go CLI project. `main.go` currently only prints a placeholder
string — there is no real application logic yet. Treat this as a from-scratch build: there are no
existing packages, tests, or conventions to follow beyond what's described below.

## Go toolchain (sandboxed environments)

This project uses a hermit-managed Go toolchain with all caches kept inside the project directory
(so it works under sandboxes that only permit writes under the project root). Before running any
`go` command, source the env script:

```bash
source go-env.sh
go build ./...
```

This sets `GOCACHE`, `GOPATH`, `GOMODCACHE`, and `HERMIT_*` vars to paths under the repo root and
prepends `./bin` to `PATH`. Do not run `go` commands without sourcing this first in sandboxed
contexts — the default global caches under `$HOME` will not be writable.

Module name is `rimshot` (module path was renamed from a GitHub path in the "ready to roll out the
barrel" commit — keep it as the bare `rimshot` module name, not a VCS-style path).

## Build commands

The Makefile wraps standard Go tooling and injects version info via ldflags (`main.Version`,
`main.BuildDate`, `main.GitCommit` — these vars don't exist in `main.go` yet, so they'll need to be
added once real version reporting is implemented).

- `make make` — `go mod tidy`, `go generate ./...`, then builds the `rimshot` binary with version
  ldflags and writes a `.rimshot.sha256` checksum file
- `make test` — `go test ./...`
- `make testv` — `go test ./... -v`
- `make format` — `go fmt` on all `.go` files
- `make run` — builds via consistency check then runs `./rimshot $(ARGS)`
- `make clean` — `go clean` and removes the binary + checksum
- `make clobber` — `clean` plus removes `dist/`

To run a single test: `go test ./path/to/pkg -run TestName -v` (source `go-env.sh` first).

### Makefile consistency check

Every target except a few depends on `_consistency_check`, which diffs this repo's `Makefile`
against `../master-Makefile` (a sibling directory one level up from the repo) and **fails the
build if they differ**. This is intentional drift protection across the user's Go projects, not a
bug. If a build fails with "Makefile is out of sync with the master", either the Makefile needs to
be reconciled with `../master-Makefile`, or the check should be bypassed for that one invocation
with `IGNORE_CONSISTENCY_CHECK=Y make <target>` — don't disable the check permanently without
asking the user.

## Releases

`.goreleaser.yaml` builds cross-platform binaries (linux/windows/darwin × amd64/arm64/386) with
CGO disabled, archived as `.tar.gz` (`.zip` on Windows). The Makefile's `_gr_*` targets
(`_gr_snapshot`, `_gr_release`, `_gr_tag`, `bundle`) drive tagging and building releases via
GoReleaser and are not typically needed for day-to-day development — only invoke them if the user
explicitly asks to cut a release.

## Repo hygiene

- `dist/`, the built `rimshot` binary, and `*.sha256` files are gitignored — don't commit them even
  if they show up in `git status` locally.
- `version.txt` holds the current release version (currently `0.1.0`) and is read by both the
  Makefile and GoReleaser tagging targets.
