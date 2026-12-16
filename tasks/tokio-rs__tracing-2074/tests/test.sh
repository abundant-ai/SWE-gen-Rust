#!/bin/bash

cd /app/src

# Copy HEAD test files from /tests (overwrites BASE state)
mkdir -p "tracing/test-log-support/tests"
cp "/tests/tracing/test-log-support/tests/log_no_trace.rs" "tracing/test-log-support/tests/log_no_trace.rs"
mkdir -p "tracing/test-log-support/tests"
cp "/tests/tracing/test-log-support/tests/log_with_trace.rs" "tracing/test-log-support/tests/log_with_trace.rs"
mkdir -p "tracing/test-log-support/tests"
cp "/tests/tracing/test-log-support/tests/span_activity_filtered_separately.rs" "tracing/test-log-support/tests/span_activity_filtered_separately.rs"
mkdir -p "tracing/test-log-support/tests"
cp "/tests/tracing/test-log-support/tests/span_lifecycle_can_be_enabled.rs" "tracing/test-log-support/tests/span_lifecycle_can_be_enabled.rs"
mkdir -p "tracing/tests"
cp "/tests/tracing/tests/future_send.rs" "tracing/tests/future_send.rs"

# Clean all build artifacts to force full rebuild
cargo clean 2>&1

# Build and test tracing package (fully offline; deps pre-fetched in Dockerfile)
cargo build --offline -p tracing --tests 2>&1
build_status=$?
if [ $build_status -ne 0 ]; then
    test_status=1
else
    cargo test --offline -p tracing --tests -- --nocapture 2>&1
    tracing_status=$?

    # Build and test test-log-support package (separate workspace, deps pre-fetched in Dockerfile)
    cd tracing/test-log-support
    cargo clean 2>&1
    cargo build --offline --tests 2>&1
    build_status=$?
    if [ $build_status -ne 0 ]; then
        test_log_status=1
    else
        cargo test --offline --tests -- --nocapture 2>&1
        test_log_status=$?
    fi
    cd /app/src

    if [ $tracing_status -ne 0 ] || [ $test_log_status -ne 0 ]; then
        test_status=1
    else
        test_status=0
    fi
fi

if [ $test_status -eq 0 ]; then
  echo 1 > /logs/verifier/reward.txt
else
  echo 0 > /logs/verifier/reward.txt
fi
exit "$test_status"
