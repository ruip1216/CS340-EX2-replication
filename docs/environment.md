# Experimental Environment Specification

This document records the hardware and software configurations used to replicate the AddressSanitizer (ASan) experiments.

## 1. Local Execution Environment (WSL2 / Ubuntu)

| Component | Specification |
| :--- | :--- |
| **CPU** | 12th Gen Intel(R) Core(TM) i7-12800HX |
| **Architecture** | x86_64 (`x86_64-pc-linux-gnu`) |
| **Memory (RAM)** | 7.6 GiB (WSL2 allocated) + 2.0 GiB Swap |
| **Operating System** | Ubuntu (WSL2 on Windows) |
| **Kernel Version** | `6.18.33.2-microsoft-standard-WSL2` (#1 SMP PREEMPT_DYNAMIC) |
| **Compiler** | Ubuntu clang version 21.1.8 (`6ubuntu1`, `-fsanitize=address`) |
| **Thread Model** | POSIX |
| **Build System** | GNU Make 4.4.1 |
| **Benchmark Suite** | PolyBench/C |
| **Measurement Tools** | GNU `time` (`/usr/bin/time -v`), `bc` |

## 2. Containerized Environment (Docker)

To verify cross-environment reproducibility, benchmark runs were also executed inside an isolated Docker container defined by the root `Dockerfile`.
- **Base Image:** Ubuntu (configured in `Dockerfile`)
- **Logged Metadata:** Archived in `results_from_docker/environment_info.txt` and `results_from_docker/environment_info_extended.txt`.

## 3. Reproducibility Notes

- All performance measurements (Normal vs. ASan) were conducted on the same machine under identical compiler optimization flags to minimize environmental variance.
- Raw environment snapshots are automatically captured by `scripts/run_experiments.sh` and saved to `results/environment_info.txt`.

## Final Verification Environment (2026-12-05)

### Local WSL2

- CPU: Intel Core i7-12800HX (x86-64)
- OS: Ubuntu 26.04 LTS
- Kernel: 6.18.33.2-microsoft-standard-WSL2
- Compiler: Clang 21.1.8 (6ubuntu1)
- GNU Make: 4.4.1
- ASan options: default

### Docker

- Base image: ubuntu:24.04
- Observed OS: Ubuntu 24.04.5 LTS
- Kernel: 6.18.33.2-microsoft-standard-WSL2
- Compiler: Clang 18.1.3 (1ubuntu1)
- Python: 3.12.3
- Docker Engine: 29.10.1

### Experimental Configuration

- Workloads: GEMM, Cholesky, MVT
- Optimization: -O2
- ASan flags: -fsanitize=address -g
- Measurement: GNU time, using -f "%e,%M"
- Repetitions: 3 per workload and build mode
- Total verification runs: 36

These records describe the final verification
batches, not necessarily the historical experiments.

See final_reproducibility_verification.md for
the complete verification summary.
