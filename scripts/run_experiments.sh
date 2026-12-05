#!/bin/bash

set -euo pipefail
export LC_ALL=C

cd "$(dirname "$0")/.."

WORKLOADS=("gemm" "cholesky" "mvt")
RUNS=3

mkdir -p results/verification
OUTPUT_DIR=$(mktemp -d \
    "results/verification/$(date +%Y%m%d_%H%M%S)_XXXXXX")

OUTPUT_CSV="$OUTPUT_DIR/raw_data.csv"
ENV_LOG="$OUTPUT_DIR/environment_info.txt"
BUILD_LOG="$OUTPUT_DIR/build.log"

echo "Starting ASan benchmark experiments..."
echo "Output directory: $OUTPUT_DIR"

# Record the experimental environment
{
    echo "=== Experiment Date ==="
    date -Iseconds

    echo "=== Operating System ==="
    cat /etc/os-release

    echo "=== Kernel ==="
    uname -a

    echo "=== CPU ==="
    lscpu

    echo "=== Compiler ==="
    clang --version

    echo "=== Build Tool ==="
    make --version

    echo "=== Measurement Tool ==="
    /usr/bin/time --version

    echo "=== ASan Options ==="
    echo "${ASAN_OPTIONS:-default}"
} > "$ENV_LOG" 2>&1

# Preserve the build configuration
cp Makefile "$OUTPUT_DIR/Makefile.snapshot"

# Compile all benchmarks
echo "Compiling benchmarks..."

if ! make -B > "$BUILD_LOG" 2>&1; then
    echo "Compilation failed. See $BUILD_LOG"
    exit 1
fi

echo "Compilation successful."

# CSV header
echo "Benchmark,Version,Run1_Time(s),Run1_RSS(KB),Run2_Time(s),Run2_RSS(KB),Run3_Time(s),Run3_RSS(KB),AvgTime(s),AvgRSS(KB)" > "$OUTPUT_CSV"

run_and_measure() {
    local workload="$1"
    local mode="$2"
    local version="$3"
    local binary="${workload}_${mode}"

    local -a times=()
    local -a memories=()

    if [[ ! -x "./$binary" ]]; then
        echo "Missing executable: $binary"
        exit 1
    fi

    echo "Running $binary..."

    for ((i=1; i<=RUNS; i++)); do
        local prefix="$OUTPUT_DIR/${binary}_run${i}"
        local measurement="${prefix}.time"

        if ! /usr/bin/time \
            -f "%e,%M" \
            -o "$measurement" \
            "./$binary" \
            > "${prefix}.stdout.log" \
            2> "${prefix}.stderr.log"; then

            echo "Execution failed: $binary, run $i"
            echo "Check ${prefix}.stderr.log"
            exit 1
        fi

        local runtime rss
        IFS=',' read -r runtime rss < "$measurement"

        if [[ ! "$runtime" =~ ^[0-9]+([.][0-9]+)?$ ]] ||
           [[ ! "$rss" =~ ^[0-9]+$ ]]; then
            echo "Invalid measurement: $measurement"
            exit 1
        fi

        times+=("$runtime")
        memories+=("$rss")

        echo "  Run $i: ${runtime}s | RSS: ${rss} KB"
    done

    local avg_t avg_m

    avg_t=$(awk -v a="${times[0]}" \
        -v b="${times[1]}" \
        -v c="${times[2]}" \
        'BEGIN {printf "%.4f", (a+b+c)/3}')

    avg_m=$(awk -v a="${memories[0]}" \
        -v b="${memories[1]}" \
        -v c="${memories[2]}" \
        'BEGIN {printf "%.2f", (a+b+c)/3}')

    echo "$workload,$version,${times[0]},${memories[0]},${times[1]},${memories[1]},${times[2]},${memories[2]},$avg_t,$avg_m" \
        >> "$OUTPUT_CSV"

    echo "Average: ${avg_t}s | RSS: ${avg_m} KB"
    echo "----------------------------------------"
}

for workload in "${WORKLOADS[@]}"; do
    run_and_measure "$workload" normal Normal
    run_and_measure "$workload" asan ASan
done

echo "All experiments completed successfully."
echo "Results saved to: $OUTPUT_CSV"
