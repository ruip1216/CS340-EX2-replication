# Final Reproducibility Verification

## Contributor

Member B: pengrui (1240020556)

Date: December 5, 2026

## 1. Engineering Improvements

The final verification focuses on improving the
reproducibility of the ASan experimental framework.

The following improvements were implemented:

- Extended the Makefile to support GEMM, Cholesky,
  and MVT in both Normal and ASan configurations.
- Automated three independent runs for each
  benchmark and build configuration.
- Added compilation and execution failure checks.
- Separated timing measurements from program logs.
- Preserved historical experimental data through
  independent output directories.
- Improved Docker dependencies and download retries.
- Pinned the PolyBench/C source commit.
- Added .dockerignore to prevent existing benchmark
  sources and binaries from entering the build context.

## 2. Verification Environments

| Item | WSL2 | Docker |
|---|---|---|
| OS | Ubuntu 26.04 LTS | Ubuntu 24.04.5 LTS |
| CPU | Intel i7-12800HX | Same host |
| Kernel | 6.18.33.2-microsoft-standard-WSL2 | 6.18.33.2-microsoft-standard-WSL2 |
| Compiler | Clang 21.1.8 | Clang 18.1.3 |
| Optimization | -O2 | -O2 |
| ASan flags | -fsanitize=address -g | -fsanitize=address -g |

Docker Engine version: 29.10.1.

Pinned PolyBench/C commit used in Docker:

3e872547cef7e5c9909422ef1e6af03cf4e56072

The original local benchmark source was preserved.
Its exact upstream commit has not been confirmed.

## 3. Experimental Procedure

Each environment executed three benchmarks under
two build configurations, with three runs per
configuration.

Total runs: 36.

Execution time and Peak RSS were measured using:

    /usr/bin/time -f "%e,%M"

All 36 benchmark executions completed successfully.

## 4. Runtime Results

| Environment | Benchmark | Normal (s) | ASan (s) | Slowdown |
|---|---|---:|---:|---:|
| WSL2 | GEMM | 0.2700 | 0.5500 | 2.04x |
| WSL2 | Cholesky | 17.4267 | 50.7400 | 2.91x |
| WSL2 | MVT | 0.0233 | 0.0433 | 1.86x |
| Docker | GEMM | 0.3367 | 0.6200 | 1.84x |
| Docker | Cholesky | 20.9000 | 54.4533 | 2.61x |
| Docker | MVT | 0.0300 | 0.0500 | 1.67x |

## 5. Peak RSS Results

| Environment | Benchmark | Normal (KB) | ASan (KB) |
|---|---|---:|---:|
| WSL2 | GEMM | 29950.67 | 37518.67 |
| WSL2 | Cholesky | 64246.67 | 76106.67 |
| WSL2 | MVT | 32966.67 | 41041.33 |
| Docker | GEMM | 29573.33 | 37128.00 |
| Docker | Cholesky | 63968.00 | 75717.33 |
| Docker | MVT | 32740.00 | 40686.67 |

## 6. Evidence and Traceability

WSL2 verification records:

    results/verification/

Docker verification records:

    results_from_docker/final_verification/

Each batch contains raw CSV measurements,
individual timing records, environment information,
build logs, and a Makefile snapshot.

Historical experimental datasets were preserved.

## 7. Limitations

The environments use different compiler and
operating system versions. Therefore, performance
differences cannot be attributed solely to Docker.

The short execution time of MVT limits measurement
precision.

The verification batches are supplementary evidence
and do not replace the original experimental
datasets or their statistical analysis.

The Docker image specifies the Ubuntu release and
Clang major version, but does not fully pin all
package versions or the base image digest.

## 8. Conclusion

The updated framework successfully compiled and
executed all three workloads in both WSL2 and a
fresh Docker container.

The verification demonstrates the reproducibility
of the automated benchmark workflow under the
two tested environments.
