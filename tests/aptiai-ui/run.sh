#!/bin/sh
# Builds the UI harness against the app sources (minus the @main App file) and runs it.
# Usage (from anywhere): sh tests/aptiai-ui/run.sh
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd); cd "$ROOT"
mkdir -p tests/aptiai-ui/build tests/aptiai-ui/screenshots
SRCS=$(find NumZPuZZ -name '*.swift' ! -path '*/App/*')
swiftc -parse-as-library -target "$(uname -m)-apple-macos14.0" -o tests/aptiai-ui/build/uiharness $SRCS tests/aptiai-ui/UISnapshotHarness.swift
tests/aptiai-ui/build/uiharness tests/aptiai-ui/screenshots
