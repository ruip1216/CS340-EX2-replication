# CS340 EX2: AddressSanitizer (ASan) Replication

This repository contains the replication and extension framework for the USENIX ATC 2012 paper: ***AddressSanitizer: A Fast Address Sanity Checker*** (Serebryany et al.). Using custom C vulnerability test cases and the PolyBench/C benchmark suite (`gemm`, `cholesky`, `mvt`), this project evaluates:

1. **Claim 1 (Detection Capability):** Effectiveness in detecting Heap, Stack, and Global Buffer Overflows as well as Use-After-Free errors, along with boundary cases.
2. **Claim 2 (Performance & Memory Overhead):** Execution time slowdown and Peak RSS memory overhead introduced by `-fsanitize=address`.
3. **Extension 1 (Workload-Dependent Overhead):** Sensitivity of ASan runtime and memory overhead across distinct PolyBench/C computational kernels.
4. **Extension 2 (Detection Boundary & Fuzzing):** Automated vulnerability discovery via AFL++ fuzzing and configuration-dependent testing of stack variable lifetime detection (Use-After-Scope).

## Team Members & Roles

- **Member A:** xuhuaze (1240031225) — Paper Analysis, Claims Extraction & Verification
- **Member B:** pengrui (1240020556) — Environment Setup, Automation Scripts, Docker & Reproducibility
- **Member C:** weiyuchen (1240023961) — Memory Error Testing & Benchmark Execution
- **Member D:** yuankexin (1240024103) — Statistical Analysis, Visualization & Discrepancy Analysis

## Repository Structure

- `Makefile`: Automated build rules for compiling baseline (`*_normal`) and ASan-instrumented (`*_asan`) executables.
- `Dockerfile`: Container configuration (`ubuntu:24.04` + `clang-18`) for isolated, clean-environment reproducibility.
- `.dockerignore`: Excludes existing benchmark sources, generated binaries and local verification outputs from the Docker build context.
- `.gitignore`: Excludes compiled binaries, downloaded benchmark sources, and temporary OS files.
- `docs/`: Complete project documentation, including paper analysis, extracted claims, claim verification, experimental design, environment setup (`environment.md`), and paper-vs-ours deviations (`deviations.md`).
- `scripts/`: Automation scripts (`download_benchmarks.sh`, `run_experiments.sh`) for fetching PolyBench/C and executing repeated performance measurements.
- `tests/`: Intentional C memory bug test cases (`test_asan.c`, `test_stack.c`, `test_global.c`, `test_uaf.c`), boundary/edge-case tests (`sptest_dfs.c`, `sptest_loop.c`), and extension tests (`fuzz_target.c`, `test_scope.c`).
- `results/`: Collected experimental outputs, including ASan detection logs (`.log`), `detection_results.md`, WSL2 benchmark data (`raw_data.csv`), statistical summaries (`statistical_summary_v1.0.csv`, `overhead_summary_v1.0.csv`), `analysis_v1.0.py`, and generated plots under `results/figures/`. Extension evidence is stored in `results/afl_fuzz_ui.png`, `results/scope_silent_blind_spot.png`, and `results/scope_asan_caught.png`.
- `results_from_docker/`: Cross-environment validation datasets (`raw_data.csv`, `raw_data_extended_v1.0.csv`), environment snapshots, and compile logs generated inside Docker.

## Environment Requirements

The following versions were observed during the final verification on December 5, 2026 (not necessarily during earlier experiments).

| Item | Local WSL2 | Docker |
| --- | --- | --- |
| OS | Ubuntu 26.04 LTS | Ubuntu 24.04.5 LTS (`ubuntu:24.04`) |
| CPU / architecture | Intel Core i7-12800HX, x86-64 | Same host, x86-64 |
| Kernel | 6.18.33.2-microsoft-standard-WSL2 | 6.18.33.2-microsoft-standard-WSL2 |
| Compiler | Clang 21.1.8 (6ubuntu1) | Clang 18.1.3 (1ubuntu1) |
| Build and measurement | GNU Make 4.4.1, GNU time, awk | build-essential, GNU time, awk, util-linux |
| Analysis | Python 3 with pandas, numpy and matplotlib | Python 3.12.3 with pandas, numpy and matplotlib |
| Docker Engine | — | 29.10.1 |

The Dockerfile specifies the Ubuntu release and Clang major version, installs the ASan runtime development library and analysis dependencies, and enables APT download retries. Individual package versions and the base image digest are not fully pinned. Docker uses a WSL2 kernel rather than a separate Ubuntu kernel.

## Quick Start & Reproducibility Guide

Start from a fresh checkout or extracted final source archive. Run commands from the repository root.

### Option A: Docker (Recommended for Clean Environment)

```bash
docker build -t asan-replication:verification .
docker run -it --name asan-final-check asan-replication:verification /bin/bash
```

The first build downloads compiler and Python dependencies and may take a considerable amount of time depending on network conditions. Use a different container name if `asan-final-check` already exists. The container is retained after `exit` so that new measurement files can be copied out.

### Option B: Local Ubuntu / WSL2

```bash
sudo apt-get update
sudo apt-get install -y build-essential clang git ca-certificates wget unzip time bc util-linux python3 python3-pandas python3-numpy python3-matplotlib
chmod +x scripts/*.sh
```

Use the recorded compiler version where possible; the default Ubuntu packages may differ across releases. The local verification used Clang 21.1.8. Keep any existing benchmark sources and historical results intact; use a fresh project directory for pinned-source verification if necessary.

---

## Running the Experiments

Execute all commands below from the repository root (inside either Docker or local Ubuntu/WSL2):

### 1. Fetch PolyBench/C & Compile Benchmarks

```bash
bash scripts/download_benchmarks.sh
git -C polybench rev-parse HEAD
make -B
```

The download script fetches the [PolyBench/C 4.2.1 repository](https://github.com/MatthiasJReisinger/PolyBenchC-4.2.1) directly and checks out commit `3e872547cef7e5c9909422ef1e6af03cf4e56072`. A matching clean checkout is reused. Other existing `polybench/` directories are preserved and cause the download script to stop; use a fresh project directory rather than deleting historical sources.

- **Expected output:** `gemm_normal`, `gemm_asan`, `cholesky_normal`, `cholesky_asan`, `mvt_normal`, `mvt_asan`.
- **Build configuration:** both modes use `-O2` and link with `-lm`; the ASan build additionally uses `-fsanitize=address -g`.
- Download and compilation time depend on the network and machine. The performance script also rebuilds all six binaries automatically.

### 2. Claim 1: Memory Error Detection Tests

Run these commands in a disposable checkout/container or store new logs separately to avoid replacing the submitted detection evidence.

```bash
mkdir -p results
LOG_DIR=$(mktemp -d results/detection_check_XXXXXX)
for pair in 'test_asan heap' 'test_stack stack' 'test_global global' 'test_uaf uaf'; do
    read -r source name <<< "$pair"
    clang -fsanitize=address -g "tests/${source}.c" -o "$LOG_DIR/test_$name" || break
    "$LOG_DIR/test_$name" > "$LOG_DIR/$name.log" 2>&1
    status=$?
    printf '%s: exit status %s\n' "$name" "$status"
    grep 'ERROR: AddressSanitizer:' "$LOG_DIR/$name.log" || true
done
```

- **Expected reports:** `heap-buffer-overflow`, `stack-buffer-overflow`, `global-buffer-overflow`, and `heap-use-after-free`, respectively, under the tested ASan configuration. An exit status alone does not establish successful detection.
- **Historical evidence:** `results/*.log` and `results/detection_results.md`.
- The December 5 verification described below covers performance benchmarks, not a new execution of these detection tests.

### 3. Claim 2 & Extension 1: Performance & Memory Overhead

```bash
bash scripts/run_experiments.sh
```

- **Expected output:** 18 successful executions: three workloads, two build modes, three runs per condition. The script stops on compilation failures, unsuccessful executions or malformed measurements.
- **Measurement:** GNU `/usr/bin/time -f "%e,%M"` records elapsed wall-clock seconds and peak RSS (KiB, labelled KB in the CSV). Timing records are separated from program stdout and stderr.
- **Output:** a unique batch directory under `results/verification/` containing `raw_data.csv`, `environment_info.txt`, `build.log`, `Makefile.snapshot`, and per-run `.time`, `.stdout.log` and `.stderr.log` files. Historical CSV files are not overwritten.
- **Runtime:** the final WSL2 and Docker batches required roughly 3–4 minutes of benchmark execution, dominated by Cholesky; compilation and downloads are additional.

For Docker, exit the container after successful execution and copy the new records to the host (from the repository root):

```bash
exit
mkdir -p results_from_docker/final_verification
docker cp asan-final-check:/app/results/verification/. results_from_docker/final_verification/
```

Use a fresh container and unique destination if repeating verification to avoid overwriting existing evidence. The Docker image label is independent of the GitHub release tag.

### 4. Statistical Analysis & Visualization

The existing scripts reproduce the historical analysis artifacts, not the December 5 verification batches:

```bash
python3 results/analysis_v1.0.py
python3 results/figures/plot_results_v1.0.py
```

`analysis_v1.0.py` reads `results_from_docker/raw_data_extended_v1.0.csv` and writes `results/statistical_summary_v1.0.csv` and `results/overhead_summary_v1.0.csv`. The existing plotting script uses historical hard-coded overhead values. Both commands can overwrite their historical outputs; run them in a separate checkout if preserving submitted artifacts.

For the new verification batches, compute sample mean and sample standard deviation separately for each environment, workload and build mode using the three raw observations. Do not merge the new CSVs into the historical input file.

### 5. Extension 2: Automated Fuzzing & Detection Boundaries (By Member C)

#### 5.1 Automated Fuzzing (Breadth)

> **Prerequisite:** Requires `afl++` (`sudo apt-get install -y afl++` on local Ubuntu; use `apt-get` as root in Docker). AFL++ is not included in the base verification image. This extension was not re-run in the December 5 performance verification.

```
# Compile the fuzzing target with ASan and AFL++ instrumentation
afl-clang-fast -fsanitize=address -g -O1 tests/fuzz_target.c -o fuzz_target

# Set up seed and run AFL++ (run for ~30–60 seconds)
mkdir -p fuzz_in && echo "AAAA" > fuzz_in/seed.txt
afl-fuzz -i fuzz_in -o fuzz_out -- ./fuzz_target @@

# Verify the discovered crash with ASan
./fuzz_target fuzz_out/default/crashes/id:000000*
```

- **Expected Output:** AFL++ searches for crashes; discovery is not guaranteed within a fixed time. In the recorded extension, replaying a saved crash input triggered an ASan `stack-buffer-overflow` report.
- **Evidence:** See `results/afl_fuzz_ui.png`.

#### 5.2 Use-After-Scope Detection Configuration (Depth)

```
# 1. Silent False Negative (When use-after-scope check is disabled)
clang -fsanitize=address -fno-sanitize-address-use-after-scope -g tests/test_scope.c -o test_scope
./test_scope        # Output: Value: 42 (No ASan error)

# 2. Successful Detection (When use-after-scope check is enabled)
clang -fsanitize=address -fsanitize-address-use-after-scope -g tests/test_scope.c -o test_scope_fix
./test_scope_fix    # Output: ERROR: AddressSanitizer: stack-use-after-scope
```

- **Expected Output:** Demonstrates that catching stack variable lifetime bugs (`stack-use-after-scope`, shadow byte `0xf8`) depends directly on the corresponding ASan compiler flag configuration.
- **Evidence:** See `results/scope_silent_blind_spot.png` and `results/scope_asan_caught.png`.

---

## References & Third-Party Sources

- **Original Paper:** Konstantin Serebryany, Derek Bruening, Alexander Potapenko, and Dmitry Vyukov. *"AddressSanitizer: A Fast Address Sanity Checker."* USENIX Annual Technical Conference (USENIX ATC 2012).
- **Benchmark Suite:** PolyBench/C (open-source polyhedral benchmark suite), retrieved via `scripts/download_benchmarks.sh` (fixed commit listed above) to substitute the proprietary SPEC CPU2006 suite (see `docs/deviations.md` for full justification).

### Credits, License & Code Modifications

- **Original Tool & License:** AddressSanitizer (Serebryany et al., USENIX ATC 2012), integrated into LLVM/Clang (`clang-18` in Docker / `Clang 21.1.8` in WSL2), licensed under the **Apache License v2.0 with LLVM Exceptions**.
- **Benchmark Suite & License:** PolyBench/C (fetched via `scripts/download_benchmarks.sh`), licensed under the **PolyBench/C BSD-style academic license**.
- **Starting Commit / Baseline:** The team built its own experimental harness using upstream Clang ASan and PolyBench/C kernels. The fixed PolyBench/C commit used for the final Docker verification is listed above; historical source revisions and the initial team repository commit are not established by this README.
- **Files Authored by Team:** `Dockerfile`, `.dockerignore`, `Makefile`, `scripts/download_benchmarks.sh`, `scripts/run_experiments.sh`, `tests/*.c`, `results/analysis_v1.0.py`, and `results/figures/plot_results_v1.0.py`.

---

## Supplementary Research Context

This section adds research context and interpretation notes to the original project guide. It does not replace the build instructions, experiment commands, or file descriptions above.

### Research Questions

The experiments are organized around three questions:

| **ID**                        | **Research question**                       | **Evaluation focus**                                                                                                          |
| ----------------------------- | ------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| **C1 – Detection Capability** | Can ASan detect the selected memory errors? | Heap buffer overflow, stack buffer overflow, global buffer overflow, and use-after-free test cases.                           |
| **C2 – Performance Overhead** | How does ASan affect execution time?        | Comparison of Normal and ASan builds for GEMM, Cholesky, and MVT.                                                             |
| **C3 – Memory Overhead**      | How does ASan affect memory usage?          | Comparison of the memory measurements recorded for Normal and ASan builds. The available CSV files label these values as RSS. |

The four vulnerability test cases are used to examine detection capability. The PolyBench/C kernels are used for performance and memory measurements. These are separate parts of the evaluation and should be interpreted separately.

### How ASan Detects Memory Errors

The ASan build is enabled through compiler instrumentation. In the recorded WSL2 build configuration, the command-line options include:

```
-fsanitize=address -g
```

The main mechanisms relevant to this project are:

- **Compiler instrumentation:** the compiler adds checks around relevant memory accesses. At runtime, these checks can detect accesses to memory that ASan has marked as invalid.
- **Shadow memory:** ASan maintains metadata that describes whether application-memory addresses are accessible. The runtime checks this metadata when instrumented code accesses memory.
- **Redzones:** ASan places protected regions around selected memory objects and marks those regions as inaccessible. An out-of-bounds access that reaches a redzone can therefore be detected.

The `-g` option generates debugging information. It helps ASan produce reports that identify the source location associated with a detected error.

These mechanisms explain the detection approach; they are not additional experimental metrics in this project.

### Experimental Design and Measurement Notes

The study compares two build configurations:

- **Normal build:** compiled without AddressSanitizer instrumentation.
- **ASan build:** compiled with AddressSanitizer instrumentation.

For performance and memory evaluation, the selected PolyBench/C workloads are GEMM, Cholesky, and MVT. The project workflow uses the Makefile and `scripts/run_experiments.sh` to automate builds and measurements.

The available CSV structure contains individual run fields and average fields for execution time and RSS. Statistical summaries should be treated as final only after the raw records have been checked for:

1. the number of valid runs for each workload and build type;
2. correct pairing between Normal and ASan runs;
3. missing or invalid measurements; and
4. consistency between the raw values and the reported averages and standard deviations.

Do not infer a complete set of valid repeated trials solely from the presence of three run columns in a CSV file.

### Cross-Environment Validation

On December 5, 2026, Member B verified the updated build and measurement workflow in WSL2 and a freshly created Docker container. All 36 benchmark executions (18 per environment) completed successfully. The container downloaded the specified PolyBench/C commit after confirming the source directory was absent. The existing WSL2 benchmark source was preserved; its exact upstream commit remains unconfirmed.

The following supplementary results use the three individual observations per condition (mean ± sample standard deviation, n = 3). Slowdown is the ratio of ASan to Normal mean time; RSS overhead is the relative increase in mean peak RSS.

| Environment | Workload | Normal time (s) | ASan time (s) | Slowdown |
| --- | --- | ---: | ---: | ---: |
| WSL2 | GEMM | 0.2700 ± 0.0100 | 0.5500 ± 0.0265 | 2.04× |
| WSL2 | Cholesky | 17.4267 ± 0.5107 | 50.7400 ± 1.1837 | 2.91× |
| WSL2 | MVT | 0.0233 ± 0.0058 | 0.0433 ± 0.0058 | 1.86× |
| Docker | GEMM | 0.3367 ± 0.0153 | 0.6200 ± 0.0200 | 1.84× |
| Docker | Cholesky | 20.9000 ± 1.3560 | 54.4533 ± 0.0723 | 2.61× |
| Docker | MVT | 0.0300 ± 0.0000 | 0.0500 ± 0.0000 | 1.67× |

| Environment | Workload | Normal RSS (KiB) | ASan RSS (KiB) | RSS overhead |
| --- | --- | ---: | ---: | ---: |
| WSL2 | GEMM | 29950.67 ± 127.77 | 37518.67 ± 203.27 | 25.27% |
| WSL2 | Cholesky | 64246.67 ± 22.03 | 76106.67 ± 50.33 | 18.46% |
| WSL2 | MVT | 32966.67 ± 16.65 | 41041.33 ± 12.86 | 24.49% |
| Docker | GEMM | 29573.33 ± 92.12 | 37128.00 ± 97.73 | 25.55% |
| Docker | Cholesky | 63968.00 ± 131.64 | 75717.33 ± 30.02 | 18.37% |
| Docker | MVT | 32740.00 ± 14.42 | 40686.67 ± 40.86 | 24.27% |

Verification evidence (to be included in the final repository):

- WSL2: [`results/verification/`](results/verification/)
- Docker: [`results_from_docker/final_verification/`](results_from_docker/final_verification/)

The results demonstrate that the updated workflow builds and runs all three workloads in both tested environments. They do not establish numerical equivalence across environments: OS and compiler versions differ, and the WSL2 source revision is unconfirmed. MVT times are near the timer's displayed 0.01-second resolution, so its slowdown is approximate and zero observed standard deviation does not imply zero variability. The two batches remain separate from the earlier experimental datasets and do not replace the original report statistics.

### Relationship to the Original Paper

The current study adapts the original paper's evaluation to the tools and workloads available to the project. The project materials identify the following differences:

| **Dimension**   | **Original-paper setup recorded in the project materials** | **Current study**                             |
| --------------- | ---------------------------------------------------------- | --------------------------------------------- |
| Benchmark suite | SPEC CPU2006                                               | PolyBench/C (`gemm`, `cholesky`, `mvt`)       |
| Hardware        | HP Z600 workstation                                        | Intel i9 and i7 machines                      |
| Memory metric   | VmPeak                                                     | RSS, as labelled in the available CSV headers |

These differences affect how the results should be interpreted. PolyBench/C is not the same benchmark suite as SPEC CPU2006, and RSS is not the same memory metric as VmPeak. The results should therefore be presented as a replication-oriented evaluation using a modified experimental setup, not as a direct numerical reproduction of the original paper.

### Evidence Scope and Current Limitations

The repository contains source files, scripts, raw CSV data, logs, environment records, analysis outputs, and research documentation. Derived summaries and plots should remain traceable to the corresponding raw measurements.

For the historical datasets (not the December 5 verification batches), the following details require confirmation from the original run records and the contributors who produced them before making stronger claims:

1. **CSV provenance:** the reported batch mapping (`first_i9_second_i7_extended_i9`) and the mapping of individual rows to source machines.
2. **Workload coverage:** whether all three PolyBench/C workloads were completed on both hardware platforms.
3. **Memory collection method:** the exact command and sampling method used to obtain the RSS values in the CSV files.
4. **Build configuration:** the compiler version and paired compilation flags used for every Normal/ASan build in each environment.
5. **Statistical processing:** the valid run count, Normal/ASan pairing, and consistency of the raw values with the calculated averages and standard deviations.

Until these points have been checked, conclusions that depend on them should be described as preliminary. The new verification demonstrates broader workflow coverage on the i7 host, but does not resolve the provenance of all earlier i9/i7 records.

### Interpreting the Results

The project evaluates three related but distinct aspects of AddressSanitizer:

- **Detection:** whether the selected memory errors are reported.
- **Performance:** how much execution time changes between Normal and ASan builds.
- **Memory:** how the recorded memory-use measurements change between Normal and ASan builds.

These results should be reported separately before drawing an overall conclusion about the engineering trade-off. A claim should be treated as supported only when the relevant raw data, execution configuration, and measurement procedure are available for inspection.
