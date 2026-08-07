#!/bin/bash
# Source this file (do not execute it) to use this project's own
# hermit-managed Go toolchain (bin/go) with every cache kept inside the
# project directory instead of $HOME, so it works under filesystem sandboxes
# that only allow writes under the project root.
#
#   source go-env.sh
#   go build ./...

if [ "${BASH_SOURCE-}" = "$0" ]; then
  echo "You must source this script: \$ source $0" >&2
  exit 33
fi

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

export HERMIT_STATE_DIR="${PROJECT_ROOT}/.hermit-cache"
export HERMIT_USER_CONFIG="${PROJECT_ROOT}/.hermit-cache/user.hcl"
export GOCACHE="${PROJECT_ROOT}/.gocache"
export GOPATH="${PROJECT_ROOT}/.gopath"
export GOMODCACHE="${PROJECT_ROOT}/.gopath/pkg/mod"
export PATH="${PROJECT_ROOT}/bin:${PATH}"

mkdir -p "${HERMIT_STATE_DIR}" "${GOCACHE}" "${GOPATH}"

echo "Go env localized under ${PROJECT_ROOT} (bin/go, .gocache, .gopath, .hermit-cache)"
