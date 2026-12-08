#!/bin/sh
# Compiles the app sources (minus the @main App file) with the functional test harness and runs it.
# Usage: sh tests/aptiai-functional/run.sh   (exit 0 = all checks passed)
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd); cd "$ROOT"
mkdir -p tests/aptiai-functional/build
SRCS=$(find NumZPuZZ -name '*.swift' ! -path '*/App/*')
swiftc -parse-as-library -target "$(uname -m)-apple-macos14.0" -o tests/aptiai-functional/build/functests $SRCS tests/aptiai-functional/FunctionalTests.swift
tests/aptiai-functional/build/functests
