#!/bin/sh
# Performance suite for NumZPuZZ.  Usage: sh tests/aptiai-performance/run.sh
# 1) Release (-O) build of the full app sources -> binary size + compile time
# 2) Optimised benchmark harness (latency p50/p95, parallel sessions, render, memory)
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd); cd "$ROOT"
OUT=tests/aptiai-performance/build; mkdir -p "$OUT"
TARGET="$(uname -m)-apple-macos14.0"
ALL=$(find NumZPuZZ -name '*.swift')
NOAPP=$(find NumZPuZZ -name '*.swift' ! -path '*/App/*')

T0=$(date +%s)
swiftc -O -parse-as-library -target "$TARGET" -o "$OUT/NumZPuZZ-release" $ALL
T1=$(date +%s)
strip -x -o "$OUT/NumZPuZZ-release-stripped" "$OUT/NumZPuZZ-release"
SIZE=$(stat -f%z "$OUT/NumZPuZZ-release"); SSIZE=$(stat -f%z "$OUT/NumZPuZZ-release-stripped")
ASSETS=$(du -sk NumZPuZZ/Resources | cut -f1)
printf '{"build_seconds": %s, "binary_bytes": %s, "stripped_bytes": %s, "resources_kb": %s, "arch": "%s"}\n' \
  $((T1-T0)) "$SIZE" "$SSIZE" "$ASSETS" "$(uname -m)" | tee "$OUT/build.json"

swiftc -O -parse-as-library -target "$TARGET" -o "$OUT/perftests" $NOAPP tests/aptiai-performance/PerfTests.swift
/usr/bin/time -l "$OUT/perftests" "$OUT/results.json" 2> "$OUT/time.txt" || STATUS=$?
grep -E "maximum resident|real" "$OUT/time.txt" || true
exit ${STATUS:-0}
