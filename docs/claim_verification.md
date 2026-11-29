# Claim Verification (Revised Evidence Audit)

**Status:** Evidence-based interim verification. Quantitative results are separated by machine and experiment batch. This is not a claim of exact reproduction of the original paper.

## 1. Evidence inventory and provenance

### 1.1 i9 evidence supplied by Member C

`benchmark_run(1).log` identifies:
- CPU: 13th Gen Intel Core i9-13900H
- OS: Linux on WSL2
- Kernel: 6.18.54.1-microsoft-standard-WSL2
- Compiler: Ubuntu Clang 18.1.3 (1ubuntu1)
- Architecture: x86_64
- Optimization: `-O2`
- ASan flags: `-fsanitize=address -g`

Important provenance limitation: the log is explicitly described as **reconstructed from `raw_data_extended.csv` and environment/compilation records**, not as a contemporaneously captured terminal execution log. It records three runs each for GEMM, Cholesky, and MVT under Normal and ASan conditions.

The provenance register identifies `raw_data_extended.csv` as the main i9 extended dataset. The repository screenshot previously supplied shows a Docker-results file named `raw_data_extended_v1.0.csv`. These names should be reconciled against the actual repository paths before final release; this audit does not assume they are identical.

### 1.2 i7 evidence supplied by Member B

`benchmark_run(2).log` records a V2 run attributed to Member B's i7 machine. The supplied excerpt contains only one GEMM Normal measurement and one GEMM ASan measurement:
- Normal: 0.2866 s; reported Peak RSS 29,493 KB
- ASan: 0.5666 s; reported Peak RSS 37,526 KB

This is a **single-run observation**, not a three-run sample. It cannot be combined with the i9 results or used to claim complete i7 coverage.

The provenance register maps `raw_data (1).csv` to the second batch on i7. It contains three GEMM runs per condition:
- Normal times: 0.41, 0.43, 0.39 s; RSS: 29,456, 29,292, 29,452 KB
- ASan times: 0.80, 0.90, 0.91 s; RSS: 37,188, 37,160, 37,196 KB

The three-run CSV and the later V2 single-run log are retained as separate records because their values differ. They must not be merged or averaged. The i7 attribution of the three-run batch follows the provenance register's earlier machine mapping; the V2 log itself does not independently print the CPU model.

### 1.3 Additional first-batch GEMM data

The provenance register maps `raw_data.csv` to an earlier i9 GEMM batch, with three runs per condition. It is retained separately from the extended i9 dataset:
- Normal mean runtime: 0.3000 s; mean recorded RSS: 29,494.67 KB
- ASan mean runtime: 0.5667 s; mean recorded RSS: 37,594.67 KB

This batch is not substituted for the extended i9 dataset. Retain it separately until the group confirms the exact run history and why the extended measurements were repeated.

## 2. C1 — Detection capability

The current `results_v1.0.md` reports that the ASan test detected a heap-buffer-overflow. It describes a test that allocated 10 bytes and attempted to write to the 101st byte; ASan reported the invalid access and terminated the program.

The detection summary also reports four tested error classes:
- Heap: `heap-buffer-overflow`
- Stack: `stack-buffer-overflow`
- Global: `global-buffer-overflow`
- Use-after-free: `heap-use-after-free`

The previously inspected raw logs independently confirmed:
- `stack_overflow.log`: `stack-buffer-overflow`, with `stack_array` identified.
- `global_overflow.log`: `global-buffer-overflow`, with `global_array` identified.
- `uaf.log`: `heap-use-after-free`, with allocation and free traces.

**Heap-log status update:** The user has confirmed that `heap_overflow.log` has now been added/updated in the repository. Its presence is therefore no longer treated as an outstanding missing-file issue. However, the actual log contents have not yet been supplied for this audit, so the diagnostic text cannot yet be independently checked against the expected `heap-buffer-overflow` report.

**Interim verdict: PARTIALLY SUPPORTED pending direct inspection of the updated heap log.**

If the log contains the expected ASan diagnostic and corresponds to the described 10-byte allocation / out-of-bounds write test, the project may state: “ASan detected all four representative error classes tested.” Do not generalize this to all memory bugs.

## 3. C2 — Runtime overhead

### 3.1 Main i9 results (three runs per condition)

Source: `raw_data_extended.csv`, with environment and compilation metadata summarized in Member C's `benchmark_run(1).log`. The provenance register identifies this as the main i9 extended dataset.

| Benchmark | Normal mean ± sample SD (s) | ASan mean ± sample SD (s) | Runtime overhead |
|---|---:|---:|---:|
| GEMM | 0.2967 ± 0.0058 | 0.5833 ± 0.0252 | 96.63% |
| Cholesky | 17.3767 ± 0.9874 | 54.3567 ± 3.6371 | 212.81% |
| MVT | 0.0300 ± 0.0000 | 0.0467 ± 0.0058 | 55.56% |

The separately supplied `results_v1.0.md` reports the corresponding average times as 0.2966, 0.5833, 17.3766, 54.3566, 0.0300, and 0.0466 seconds. The differences of 0.0001 seconds in some displayed means may result from rounding or truncation at different stages. The raw CSV values should be treated as the authoritative source for final recalculation. The raw CSV was not included with the files inspected in this revision, so the means, sample standard deviations, and overhead percentages have not been independently recalculated here.

Interpretation:
- All three i9 workloads ran slower in the ASan condition.
- Cholesky had the largest observed relative runtime overhead.
- MVT has a very short baseline runtime (about 0.03 s), so its relative overhead is particularly sensitive to timer resolution and system noise.
- These are workload-specific PolyBench/C observations, not a reproduction of the paper's 73% SPEC CPU2006 average.

### 3.2 i7 GEMM results (three-run CSV batch)

Source: `raw_data (1).csv`, mapped to the second batch on i7 in the provenance register.

| Condition | Mean runtime ± sample SD (s) | Mean recorded RSS ± sample SD (KB) |
|---|---:|---:|
| Normal | 0.4100 ± 0.0200 | 29,400.00 ± 93.55 |
| ASan | 0.8700 ± 0.0608 | 37,181.33 ± 18.90 |

Observed GEMM runtime overhead: **112.20%**.

This is a separate i7 result and must not be pooled with i9. The more recent B V2 log has only one run per condition and is recorded separately in the evidence inventory.

### 3.3 Additional first-batch GEMM data

Source: `raw_data.csv` (three runs per condition; first batch in the provenance register).

| Condition | Mean runtime ± sample SD (s) | Mean recorded RSS ± sample SD (KB) |
|---|---:|---:|
| Normal | 0.3000 ± 0.0173 | 29,494.67 ± 36.95 |
| ASan | 0.5667 ± 0.0058 | 37,594.67 ± 94.35 |

Observed GEMM runtime overhead: **88.89%**.

This batch is not substituted for the extended i9 dataset; retain it as a separate batch until the group confirms the exact run history and why the extended measurements were repeated.

**Interim verdict: SUPPORTED for the narrow statement that ASan increased measured runtime in the available paired PolyBench/C runs.**

**Not supported as an exact quantitative reproduction of the paper's 73% aggregate slowdown.** i7 coverage remains incomplete because Cholesky and MVT three-run pairs were not provided in the current i7 evidence set.

## 4. C3 — Memory overhead

### 4.1 Main i9 results (recorded RSS)

| Benchmark | Normal mean ± sample SD (KB) | ASan mean ± sample SD (KB) | ASan / Normal ratio | Memory overhead |
|---|---:|---:|---:|---:|
| GEMM | 29,670.67 ± 10.07 | 37,308.00 ± 117.23 | 1.257× | 25.74% |
| Cholesky | 63,898.67 ± 11.55 | 75,513.33 ± 149.74 | 1.182× | 18.18% |
| MVT | 32,730.67 ± 66.97 | 40,609.33 ± 49.69 | 1.241× | 24.07% |

All three i9 workloads show higher recorded RSS in the ASan condition.

The `results_v1.0.md` summary reports the same average RSS values to two decimal places. The raw CSV and the exact measurement command were not included in this revision's uploaded files, so the standard deviations and collection method have not been independently recalculated or verified here.

### 4.2 i7 GEMM (three-run CSV batch)

- Normal mean recorded RSS: 29,400.00 KB
- ASan mean recorded RSS: 37,181.33 KB
- ASan / Normal ratio: **1.265×**
- Memory overhead: **26.47%**

### 4.3 i7 V2 single-run observation

From Member B's `benchmark_run(2).log`:
- Normal: 29,493 KB
- ASan: 37,526 KB
- Ratio: approximately **1.272×**
- Single-run memory increase: approximately **27.23%**

This single observation is descriptive only and is not merged into the three-run i7 dataset.

**Measurement limitation:** `results_v1.0.md` describes the measurement as maximum resident set size (RSS), while the CSV column is named `RSS (KB)` and the logs label the values “Peak RSS”. The exact command and field used to collect the values have not yet been independently verified. Until they are confirmed, describe the metric as **recorded RSS (reported as Peak RSS)**. The paper's 3.37× figure is identified in the paper notes as VmPeak; it is not directly comparable to the group's RSS values.

**Interim verdict: PARTIALLY SUPPORTED for the narrow statement that recorded RSS was higher in the ASan runs.** A final measurement-quality verdict requires the exact RSS collection command and confirmation that the same method was used for Normal and ASan.

## 5. Overall interim verdict

| Claim | Interim verdict | Defensible statement |
|---|---|---|
| C1 Detection | Partially Supported | The results summary reports the heap test, and three other raw logs confirm their expected diagnostics. The updated heap log still requires direct content inspection. |
| C2 Runtime | Supported within available paired workloads | ASan increased runtime in the available paired PolyBench/C data. Exact paper-level quantitative reproduction is not established. |
| C3 Memory | Partially Supported | Recorded RSS increased in the available paired data; the exact measurement method remains unverified and differs from the paper's VmPeak metric. |

## 6. Remaining evidence required before final submission

1. Inspect the updated `heap_overflow.log` and confirm that it contains the expected `heap-buffer-overflow` diagnostic for the described test.
2. Ask Member B to provide three-run i7 Cholesky and MVT Normal/ASan data, or explicitly state that the i7 study covers GEMM only.
3. Confirm whether the i7 three-run CSV (`raw_data (1).csv`) and the later B V2 single-run log are separate experiments and document why their values differ.
4. Provide the exact memory measurement command and the exact field used to extract RSS.
5. Confirm the exact workload input sizes / PolyBench dataset parameters and source revision.
6. Confirm the compiler version and flags for the i7 dataset; do not assume the i9 Clang 18.1.3 metadata applies to i7.
7. Confirm whether the first-batch GEMM dataset and extended i9 GEMM dataset are separate runs, and retain both without pooling.
8. Consider re-running MVT with a longer measurement interval or repeated timing if time permits; its ~0.03–0.05 s duration limits precision.
9. Add a machine identifier and batch identifier to every raw-data row or provide a separate provenance manifest.
10. Reconcile the `raw_data_extended.csv` name in the provenance register with the `raw_data_extended_v1.0.csv` name shown in the repository, if both refer to the same dataset.
11. Finalize Claim verdicts only after the above evidence is resolved or explicitly recorded as a limitation.

## 7. Reproduction boundary

This project is a modified reproduction using PolyBench/C and representative C error tests. It does not reproduce the paper's SPEC CPU2006 aggregate benchmark, original hardware/software stack, or Chromium deployment study.

The original paper also reports binary-size increase, but this project did not measure binary size. Therefore, no direct comparison of binary-size overhead is made.
