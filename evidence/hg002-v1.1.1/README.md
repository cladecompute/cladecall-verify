# CladeCall `v1.1.1` (Broad GATK `4.7.0.0` Rebase) — Verbatim AWS Verification Evidence (`GIAB HG002 30× GRCh38`)

This directory contains **verbatim primary logs, provenance manifests, input SHA-256 digests, full-genome parity JSONs, and official Illumina `hap.py v0.3.15` accuracy CSV/JSON reports** captured directly from live AWS EC2 verification runs (`us-east-1`, Dec 8, 2026) against **unmodified Broad Institute GATK `4.7.0.0`** (plus version-equivalence proof against unmodified Broad **`4.6.0.0`** and **`4.6.2.0`**) on GIAB's recommended no-alt GRCh38 reference (`GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta`, `2,923,745,463 bp`).

> *Privacy hygiene:* Only the internal AWS account number in ECR URIs and S3 bucket paths was replaced with `<AWS_ACCOUNT_ID>` across wrapper logs. Every SHA-256 digest, record count, timing, parity JSON, and accuracy CSV is unmodified.

---

## Container & Public Input Provenance

| Artifact | Verbatim SHA-256 / Digest |
|---|---|
| **CladeCall `v1.1.1` Multi-Arch OCI Image** (`linux/arm64` + `linux/amd64`, fixed `SeqGraph.zipLinearChains` order) | `sha256:08fe8ab7adcd34d0691a1b5012157a61cdeda5c54b7adf2e210e2600fc82ee60` |
| **CladeCall `v1.1.0` Multi-Arch OCI Image** (`linux/arm64` + `linux/amd64`, initial Broad `4.7.0.0` rebase) | `sha256:e654a72e5edf4699f0c56f7d0c03a7240efca75f62ea64a3d81e3463be13cee7` |
| **Broad GATK `4.7.0.0` JAR (unmodified)** | `882e180707e0e6887885853fc486fa54098620fe9a80bdcdaaa655c7e3861365` |
| **Illumina `hap.py v0.3.15` Image** | `genonet/hap-py@sha256:03acabe84bbfba35f5a7234129d524c563f5657e1f21150a2ea2797f8e6d05f2` |
| `GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta` | `9cce8b926416dd96b152deea85188495b75f7ac8d634cc723a017067be8702b7` |
| `wgs_calling_regions.no_alt.interval_list` (`2,923,745,463 bp`) | `0b6452198da14ed056735fa2f8c7b5192611ef48a588840b5379de60bdd62370` |
| `hg002_noalt.30x.bam` (Stage 1 output, `681,708,020` reads, `99.52%` mapped, `1.49%` dup) | `ad356dac302ae2802215bc07d1390bb726387a37f9a18bdc0c848409abc15918` |
| `HG002_HiSeq30x_subsampled_R1.fastq.gz` | `e6ea1b8d986f876b93c1b10bfb9db4e4f438a1958d3b9806bef8e7dc5831d6e2` |
| `HG002_HiSeq30x_subsampled_R2.fastq.gz` | `00cefb7e778dcbd44b39ffacb21bcb16ec75e3e35464496031fea9280c26a255` |
| `HG002_GRCh38_1_22_v4.2.1_benchmark.vcf.gz` | `adb4d4a50048aa13353a06b84fcfcbca09a5d17525efaa4cea44f8822e81175c` |
| `HG002_GRCh38_1_22_v4.2.1_benchmark_noinconsistent.bed` | `fba9a57c36ec88e5d14ea3e259c8866c7935f4998d3ec0fa2d6c3962da5b5575` |
| `HG002_GRCh38_CMRG_smallvar_v1.00.vcf.gz` | `80f18efa283d953cfc615d30dd01b1ff80debcc46f52042b942da783acd48da2` |
| `HG002_GRCh38_CMRG_smallvar_v1.00.bed` | `dc77803bb474802fd3213d2f3649076dc14675d3b3c0ae3284036be09d2813f7` |

---

## Summary of Verified Results (Single Unified No-Alt GRCh38 Dataset · `$3.1354/hr` `c8gd.16xlarge` On-Demand)

### 1. [`node-a-graviton4/`](./node-a-graviton4/) — Full 2.92 Gb 30× GRCh38 Parity & Speed on AWS Graviton4 (`c8gd.16xlarge`, 64 vCPU)
- **Host:** `c8gd.16xlarge` On-Demand (`us-east-1a`, Ubuntu `24.04.5 LTS`, Linux `7.0.0-1021-aws aarch64`, 64 vCPU, `$3.1354/hr` OD).
- **Full 2.92 Gb 30× `-ERC GVCF` (`401` identical shards, Stock Broad `4.7.0.0` vs. CladeCall):**
  - Stock Broad `4.7.0.0` (64 concurrent JVMs, pure Java, `broad_arm64_gvcf_summary.json`): **`10,657.23 s` (`177.62 min` / `2.96 hrs`)**, `489,975,011` records, SHA-256 `ef341850ca5a2399ff31affa2f59d4d2875831fd66970469f0ba51990066327f`. *(Note: `run_broad_scatter.py` prints a static `Broad GATK 4.5.0.0` label field, while the actual invocation ran `gatk-package-4.7.0.0-local.jar`, SHA-256 `882e1807…`, confirmed in `node_a_v110.log` and `node_a_v110_summary.json`.)*
  - CladeCall standalone (`64` vCPU, `cladecall_arm64_gvcf_standalone.log`): **`511.90 s` (`8.53 min`, `$0.45` OD)** → **`20.82×` faster** (`v1.1.1` on 48 pinned idle cores: `540.51 s` / `9.01 min`).
  - **Exact full-genome GVCF parity (`parity_arm64_v111_gvcf.json`):** **`489,975,011` vs. `489,975,011` records** (`0` record-count delta, `structural_header_identical: true`), **`489,974,979 / 489,975,011` (`99.9999935%`) byte-for-byte identical**. The remaining **`32` lines (`0.0000065%`)** are strictly 1-ULP IEEE-754 hardware FMA (`vfmaq_f64`) tie-breaks in `FgklPairHmm f64` (`<NON_REF>` PL/DP only, **`0` `GT`, `QUAL`, `GQ`, `AD`, `ALT`, or `INFO` differences**; confirmed `0` diffs when run with `--pair-hmm-implementation LOGLESS_CACHING`).
  - **Run-to-run determinism (`parity_arm64_gvcf_repro.json`):** `489,975,011 / 489,975,011` records, **`0` diffs** (`body_identical: true`, SHA-256 `7e796321…`).
- **Full 2.92 Gb 30× `-ERC NONE` (`401` identical shards, Stock Broad `4.7.0.0` vs. CladeCall):**
  - Stock Broad `4.7.0.0` (64 concurrent JVMs, `broad_arm64_none_summary.json`): **`10,549.41 s` (`175.82 min` / `2.93 hrs`)**, `4,947,547` variant records.
  - CladeCall standalone (`64` vCPU, `cladecall_arm64_none.log`): **`361.69 s` (`6.03 min`, `$0.32` OD)** → **`29.17×` faster** (`v1.1.1` on 48 pinned idle cores: `405.11 s` / `6.75 min`).
  - **Accuracy equivalence vs. Stock Broad `4.7.0.0` (`happy_broad_noalt_*` vs. `happy_cladecall_v111_noalt_*`):** On GIAB v4.2.1 (`3,890,596` truth variants), **`0` SNP TP/FN/FP delta** (`TP=3,340,970`, `FN=24,157`, `FP=31,902`, `F1=0.991682`) and **`0` INDEL TP/FN delta** (`1` FP delta out of `525,469` truth INDELs). On GIAB CMRG v1.00 (`21,232` truth variants, 273 medically relevant genes), **`0` SNP and `0` INDEL TP/FN/FP delta**. *(Note: raw `-ERC NONE` VCF lines diverge on `QualByDepth` `QD>35` Gaussian PRNG jitter + 1 downstream read-downsampler draw; `parity_arm64_v111_none.json` is archived verbatim.)*
- **Optional Turnkey `FASTQ → GVCF` (`cladecall_turnkey_gvcf.log`, BQSR-free, `--network=none`, no-alt GRCh38):**
  - Total wall time: **`1,384.55 s` (`23.08 min`, `$1.21` OD)** (`868 s` / `14.47 min` Stage 1 `bwa-mem3 | dupblaster | mako` + `513 s` / `8.55 min` Stage 3 `HaplotypeCaller -ERC GVCF`, gather+index `1.57 s`; one-time `bwa-mem3 index`: `85.84 s`).
  - Compared to live NVIDIA Clara Parabricks `4.8.0-1` on `4× Tesla T4` GPUs (`g4dn.12xlarge`, `--low-memory`, 1 stream/GPU, archived in [`../hg002-v1.0.0/node-c-parabricks-4xt4/`](../hg002-v1.0.0/node-c-parabricks-4xt4/)): `23.08 min` (`$1.21` OD) vs. `66.25 min` (`$4.32` OD) = **`2.87×` faster and `3.57×` cheaper On-Demand vs. `4× Tesla T4`** (standalone `-ERC GVCF`: `8.53 min` vs. `23.06 min` / `1,383.74 s` = **`2.70×` faster vs. `4× Tesla T4`**).
- **Broad Version-Equivalence Proof (`chr20:10M–20M`, `1,701,444` GVCF records, `parity_v111_version_{460,462,470}.json`):**
  - CladeCall `v1.1.1` vs. unmodified Broad **`4.6.0.0`**, **`4.6.2.0`**, AND **`4.7.0.0`**: **`0` diffs against ALL THREE**, `structural_header_identical: true`, identical SHA-256 `193c01f9fafb30185014edf0403498e017cb1b704ffdc4a76fa6f9f6789d99a6`.
- **`nf-core/sarek` Drop-In Verification (`sarek_v111_gatk_version.txt`, `cladecall_v111_selftest.txt`):**
  - `/usr/local/bin/gatk` symlink verified (`gatk --version` → `The Genome Analysis Toolkit (GATK) v4.7.0.0`); `--java-options` forwarding and `"CladeCall Enterprise Self-Test"` banner confirmed.

### 2. [`node-b-x86-gkl/`](./node-b-x86-gkl/) & [`diag-x86-gkl-real/`](./diag-x86-gkl-real/) — Confirmed Intel GKL AVX-512 (`c7i.16xlarge`) & Official Illumina `hap.py v0.3.15`
- **Host:** `c7i.16xlarge` On-Demand (`us-east-1`, Ubuntu `24.04.5 LTS`, Linux `7.0.0-1021-aws x86_64`, 64 vCPU / 32 physical Intel Xeon Sapphire Rapids cores with AVX-512, **`libgomp1` installed**).
- **Confirmed Intel GKL AVX-512 Equal-Thread Benchmark (`chr20:10M–20M`, `4t vs 4t`, `1,701,444` GVCF records):**
  - Stock Broad `4.7.0.0` log (`broad47_gkl_f64_4t_chr20_10m.log`) explicitly confirms: `IntelPairHmm - Using CPU-supported AVX-512 instructions`.
  - Stock Broad `4.7.0.0` Intel GKL AVX-512 `f64` (`--native-pair-hmm-use-double-precision`, 4t): **`131.91 s`** (`f32` default: `129.92 s`).
  - **CladeCall default (`FgklPairHmm f64`, 4t):** **`17.66 s`** (**`7.47×` faster** than Stock Broad GKL AVX-512 `f64` at equal threads), **`0` diffs across `1,701,444` records**, `structural_header_identical: true`, exact same SHA-256 `193c01f9fafb30185014edf0403498e017cb1b704ffdc4a76fa6f9f6789d99a6` as Graviton4 and Broad `4.6.0.0–4.7.0.0`.
- **Full `chr20` (`64.44 Mb`, `11,321,103` records, 64 vCPU):**
  - Stock Broad `4.7.0.0` GKL AVX-512 `f64` (16×4t): **`470.66 s` (`7.84 min`)** vs. CladeCall: **`172.78 s` (`2.88 min`, `2.72×` faster)**.
  - `parity_x86_full_chr20.json`: `25 / 11,321,103` diffs (`24` `<NON_REF>` PL shifts caused by OpenJDK x86_64 HotSpot `_dlog10` JIT intrinsic differing by 1 ULP from IEEE `StrictMath.log10` / ARM64 OpenJDK on 25 integers in `1..500`; `1` AT-repeat where Stock Broad GKL `f64` itself differs from Stock Broad pure-Java `LOGLESS_CACHING`; confirmed `0` diffs when Broad runs `-XX:DisableIntrinsic=_dlog10`).
- **Full 2.92 Gb 30× GRCh38 on x86_64 (`cladecall_v110_x86_full_30x_gvcf.log` — `E3` straggler fix verified!):**
  - Completed all `401` shards in **`638.10 s` (`10.63 min`)**, eliminating the `v1.0.0` `71 min` `IntelPairHmmOMP` pericentromeric straggler. Cross-arch comparison (`parity_cross_arch_full_30x_gvcf.json`) matched the first `51,135,857` consecutive records identically (`489,975,011` vs. `489,975,006` due to 5 OpenJDK x86 vs. ARM64 `Math.exp` block-boundary splits).
- **Official Illumina `hap.py v0.3.15 --engine=vcfeval` on Node A's No-Alt 30× Turnkey VCF (`official_happy_noalt_*.summary.csv`):**
  - **GIAB HG002 v4.2.1 (`3,890,596` truth variants):** SNP Recall **`99.29%`** (`0.992869`), Precision **`99.06%`** (`0.990558`), **F1 `99.17%`** (`0.991712`); INDEL Recall **`98.14%`** (`0.981392`), Precision **`98.68%`** (`0.986799`), **F1 `98.41%`** (`0.984088`).
  - **GIAB CMRG v1.00 (`21,232` truth variants, 273 medically relevant genes):** SNP Recall **`95.23%`** (`0.952281`), Precision **`94.88%`** (`0.948846`), **F1 `95.06%`** (`0.950561`); INDEL Recall **`87.99%`** (`0.879857`), Precision **`94.52%`** (`0.945243`), **F1 `91.14%`** (`0.911379`) — **exact `0` variant delta** vs. `happy-eval v0.2.4`.

### 3. [`test5-cloudformation/`](./test5-cloudformation/20261208T041439Z/) — Live 1-Click CloudFormation Self-Verify (PASS)
- **Host:** AWS `c8gd.16xlarge` Spot (`us-east-1`, Linux `7.0.0-1021-aws-aarch64`, 64 vCPU Graviton4), auto-terminated cleanly.
- **Result (`verification_report.json`):** `chr20:10000001-20000000` (`1,607,358` GVCF records, 4t vs. 4t, `--network=none`): Stock Broad `4.7.0.0` **`281.14 s`** vs. CladeCall **`20.10 s`** (**`13.99×`**), `identical: true`, **`0` diffs**, SHA-256 `d2e4201b7b6cab0c13fbb983b28150f406d7303fb59c3be30fa17cf415ad83c7`.
