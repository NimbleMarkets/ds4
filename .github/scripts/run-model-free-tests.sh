#!/usr/bin/env bash
# Build and run every step of `make test` that needs no model file. The steps
# are read from the Makefile, so tests that upstream adds are picked up. Only
# ds4_test needs a model; its groups that don't are listed below.
set -euo pipefail

jobs=$(sysctl -n hw.ncpu 2>/dev/null || nproc)
targets=$(make -pn test 2>/dev/null | sed -n 's/^test: //p')
# shellcheck disable=SC2086 # a list of targets
make -j"$jobs" $targets

steps=$(make -n test | grep -E '^(\./|python3 )' | grep -vE '^\./ds4_test( |$)')
steps+='
./ds4_test --abort-handler
./ds4_test --server
./ds4_test --think-tool-recovery'

count=0 failed=0
while IFS= read -r step; do
  count=$((count + 1))
  echo "::group::$step"
  rc=0
  bash -c "$step" </dev/null || rc=$?
  echo "::endgroup::"
  if [ "$rc" -ne 0 ]; then
    echo "::error::exit $rc from $step"
    failed=$((failed + 1))
  fi
done <<< "$steps"

echo "$count steps, $failed failed"
# Fewer steps than this means the Makefile changed and the filter above broke.
[ "$count" -ge 15 ] && [ "$failed" -eq 0 ]
