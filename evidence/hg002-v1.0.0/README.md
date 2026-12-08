> **Superseded historical archive (`v1.0.0`, Broad GATK `4.5.0.0`):** For current **`CladeCall v1.1.1`** (Broad GATK `4.7.0.0`, verified `0`-diff across `4.6.0.0–4.7.0.0`, full-genome Stock Broad parity, confirmed Intel GKL AVX-512 equal-thread parity, and no-alt GRCh38 `hap.py v0.3.15` accuracy), see **[`../hg002-v1.1.1/`](../hg002-v1.1.1/README.md)**. This `v1.0.0` directory is retained verbatim for auditability and for the live Parabricks `4× Tesla T4` (`g4dn.12xlarge`) reference logs.

# CladeCall `v1.0.0` — Verbatim AWS Verification Evidence (`GIAB HG002 30× GRCh38`)

This directory contains **unmodified, verbatim primary logs, provenance manifests, input SHA-256 digests, and accuracy CSV/JSON reports** captured directly from live AWS EC2 verification runs (`us-east-1`, Dec 7, 2026) against **unmodified Broad Institute GATK `4.5.0.0`** (`gatk-package-4.5.0.0-local.jar`, SHA-256 `7c5505c9ada6a49075635031ff488cf277b1266de57eeffb95a5a30ce0cd39b9`), **NVIDIA Clara Parabricks `4.8.0-1`**, **official Illumina `hap.py v0.3.15 --engine=vcfeval`**, and **`happy-eval v0.2.4`**.

---

## Container & Public Input Provenance

| Artifact | Verbatim SHA-256 / Digest |
|---|---|
| **CladeCall `v1.0.0` Multi-Arch OCI Image** | `sha256:5279c8693517bc2e6e762b01eb031540d81d303fa7fac0143a09762275875441` (`linux/arm64` + `linux/amd64`) |
| **Broad GATK `4.5.0.0` JAR (unmodified)** | `7c5505c9ada6a49075635031ff488cf277b1266de57eeffb95a5a30ce0cd39b9` |
| **Illumina `hap.py v0.3.15` Image** | `genonet/hap-py@sha256:03acabe84bbfba35f5a7234129d524c563f5657e1f21150a2ea2797f8e6d05f2` |
| `Homo_sapiens_assembly38.fasta` (3,366 contigs) | `93157a161863464c9435062fd67c173fdaf99cb8b32f1455018361387ffa5564` |
| `wgs_calling_regions.hg38.interval_list` (2,923,745,463 bp) | `6b240928c5b367a0fcfceb4fe04a0ca8847026e6cdfbea44ae9342bed24bc7cc` |
| `HG002_HiSeq30x_subsampled_R1.fastq.gz` | `e6ea1b8d986f876b93c1b10bfb9db4e4f438a1958d3b9806bef8e7dc5831d6e2` |
| `HG002_HiSeq30x_subsampled_R2.fastq.gz` | `00cefb7e778dcbd44b39ffacb21bcb16ec75e3e35464496031fea9280c26a255` |
| `HG002_GRCh38_1_22_v4.2.1_benchmark.vcf.gz` | `adb4d4a50048aa13353a06b84fcfcbca09a5d17525efaa4cea44f8822e81175c` |
| `HG002_GRCh38_1_22_v4.2.1_benchmark_noinconsistent.bed` | `fba9a57c36ec88e5d14ea3e259c8866c7935f4998d3ec0fa2d6c3962da5b5575` |
| `HG002_GRCh38_CMRG_smallvar_v1.00.vcf.gz` | `80f18efa283d953cfc615d30dd01b1ff80debcc46f52042b942da783acd48da2` |
| `HG002_GRCh38_CMRG_smallvar_v1.00.bed` | `dc77803bb474802fd3213d2f3649076dc14675d3b3c0ae3284036be09d2813f7` |

---

## Directory Index

### 1. [`test5-cloudformation-self-verify/`](./test5-cloudformation-self-verify/) — Live 1-Click CloudFormation Self-Verify (PASS)
- **Host:** AWS `c8gd.16xlarge` Spot (`us-east-1`, Linux `7.0.0-1021-aws-aarch64`, 64 vCPU Graviton4), total EC2 lifecycle **6m 52s (`~$0.10` Spot)**, auto-terminated.
- **Result (`verification_report.json`):** `chr20:10000001-20000000` (`1,607,357` GVCF records, 4t vs. 4t, `--network=none`): Broad `4.5.0.0` **`275.92 s`** vs. CladeCall `v1.0.0` **`20.78 s`** (**`13.28×`**), `identical: true`, SHA-256 `738abca54808effd7572c9bc7dbdb2a26fa68ccfc1a0509211166f4c59a88d36`.

### 2. [`node-a-graviton4/`](./node-a-graviton4/) — Full 2.92 Gb 30× GRCh38 on AWS Graviton4 (`c8gd.16xlarge`)
- **Host:** `c8gd.16xlarge` On-Demand (`i-0a76c1727f22924bd`, `us-east-1c`, Ubuntu `24.04.5 LTS`, Linux `7.0.0-1021-aws aarch64`, 64 vCPU).
- **Turnkey `FASTQ → GVCF` (`cladecall_turnkey_gvcf.log`):** **`1,290 s` (`21.50 min`)** total (`Stage 1 bwa-mem3 | dupblaster | mako`: **`810 s` = `13.50 min`**; `Stage 3 -ERC GVCF`, 401 hotspot shards: **`480 s` = `8.00 min`**, gather+index `1,675 ms`). One-time `bwa-mem3 index`: `87.41 s`.
- **Standalone `HaplotypeCaller` on `hg002.30x.bam` (69.5 GB, SHA-256 `76de8ed4...296e9`):**
  - `-ERC GVCF` (`cladecall_arm64_gvcf_standalone.log`): **`479.7 s` (`8.00 min`)**, gather+index `1,669 ms` (median shard `74.4 s`, max `302.4 s`, 64c utilization `74.8%`).
  - `-ERC NONE` (`cladecall_arm64_none.log`): **`322.2 s` (`5.37 min`)**, gather+index `618 ms` (median shard `38.4 s`, max `267.0 s`, 64c utilization `63.5%`).
- **`happy-eval v0.2.4` Accuracy:** `happy_cladecall_v4.2.1.{summary.csv,extended.csv,json}` and `happy_cladecall_cmrg_v1.00.{summary.csv,extended.csv,json}`.

### 3. [`node-b-x86-gkl/`](./node-b-x86-gkl/) — Official Illumina `hap.py v0.3.15` & Intel Xeon AVX-512 (`c7i.16xlarge`)
- **Host:** `c7i.16xlarge` On-Demand (`i-0f1dcd108543d3da5`, `us-east-1a`, Ubuntu `24.04.5 LTS`, Linux `7.0.0-1021-aws x86_64`, 64 vCPU / 32 physical Sapphire Rapids cores with AVX-512).
- **BAM QC (`bam_flagstat.txt`):** `681,708,020` primary reads (`99.57%` mapped, `97.34%` properly paired, `1.34%` duplicates, ~`31.8×` mapped GRCh38 coverage).
- **Official Illumina `hap.py v0.3.15 --engine=vcfeval` vs. `happy-eval v0.2.4` (0-variant exact match!):**
  - **GIAB v4.2.1:** SNP Recall `0.969863`, Precision `0.993727`, **F1 `0.981650`** (`TP=3,263,712`, `FN=101,415`, `FP=20,608`); INDEL Recall `0.963046`, Precision `0.988688`, **F1 `0.975699`** (`TP=506,051`, `FN=19,418`, `FP=6,019`) — **exact `0` variant delta** vs. `happy-eval v0.2.4`.
  - **GIAB CMRG v1.00:** SNP Recall `0.848492`, Precision `0.955181`, **F1 `0.898681`** (`TP=14,936`, `FN=2,667`, `FP=696`); INDEL Recall `0.799118`, Precision `0.951826`, **F1 `0.868813`** (`TP=2,900`, `FN=729`, `FP=157`) — **exact `0` variant delta** vs. `happy-eval v0.2.4`.
  - **Stage 1 ALT-Contig Note:** The ~3% SNP recall gap relative to `.alt`-aware `bwa-mem2` on Broad's 3,366-contig ALT-bearing `Homo_sapiens_assembly38.fasta` is caused by `bwa-mem3 0.18.0` lacking `.alt` MAPQ post-processing (`~21–31%` of reads in ALT-overlapping regions receive `MAPQ < 20` and are dropped by GATK's `MappingQualityReadFilter`). Drop-In Stage 3 (`gatk-accel HaplotypeCaller`) on existing `.alt`-aware `bwa-mem2` BAMs is unaffected; Turnkey Stage 1 should use GRCh38 primary/no-alt until `.alt` post-processing is added.

### 4. [`node-c-parabricks-4xt4/`](./node-c-parabricks-4xt4/) — Live NVIDIA Clara Parabricks `4.8.0-1` (`g4dn.12xlarge`, 4× Tesla T4 GPUs)
- **Host:** `g4dn.12xlarge` On-Demand (`$3.912/hr`, `us-east-1`, 4× NVIDIA Tesla T4 GPUs, 48 vCPU, 192 GB RAM, Linux `7.0.0-1018-aws x86_64`).
- **Exact Same 89 GB HG002 FASTQs + Broad GRCh38 (`parabricks_fq2bam.log`, `parabricks_hc_gvcf.log`, `parabricks_hc_none.log`):**
  - *Hardware caveat:* `g4dn.12xlarge` uses 4× NVIDIA Tesla T4 (oldest Parabricks-supported GPU, `--low-memory`, 1 stream/GPU). Newer 4× L4 GPUs are substantially faster (NVIDIA Parabricks v4.8 docs cite `17.75 min` for `fq2bam` on 4× L4).
  - `pbrun fq2bam`: **`2,591.1 s` (`43.19 min`)** = **`$2.82` OD** (vs. CladeCall Stage 1 `13.50 min` / `$0.67` OD on Graviton4 → **3.20× faster, 4.2× cheaper vs. 4× T4**).
  - `pbrun haplotypecaller --gvcf`: **`1,383.74 s` (`23.06 min` wall; `22m 54s` internal engine)** = **`$1.50` OD** (vs. CladeCall `-ERC GVCF` `8.00 min` / `$0.40` OD → **2.88× faster, 3.75× cheaper vs. 4× T4**).
  - `pbrun haplotypecaller` (standard VCF): **`624 s` (`10.40 min`)** = **`$0.68` OD** (vs. CladeCall `-ERC NONE` `5.37 min` / `$0.27` OD → **1.94× faster, 2.5× cheaper vs. 4× T4**).
  - **Total Turnkey `FASTQ → GVCF` (4× Tesla T4 vs. 1 Graviton4 CPU):** **`66.25 min` (`$4.32` OD, 4× T4 GPUs)** vs. CladeCall **`21.50 min` (`$1.06` OD at `$2.9696/hr` OD, 0 GPUs)** → **3.08× faster, 4.08× cheaper OD vs. 4× T4**.

### 5. [`diag-x86-pairhmm/`](./diag-x86-pairhmm/) — Diagnostic on Intel Xeon Sapphire Rapids (`c7i.16xlarge`) *(GKL-less Stock Baseline — Rerun with `libgomp1` Pending)*
- **Important correction (caught during re-audit E1–E3):** On this diagnostic host, `libgomp1` was not installed outside Docker, so the stock Broad `4.5.0.0` baseline failed to load `libgkl_utils.so` and fell back to **pure-Java `LOGLESS_CACHING` + Java Smith-Waterman** (both `broad_default_f32` and `broad_f64` ran identical pure-Java code at `4t`, taking `217.34 s` / `216.24 s`, while CladeCall ran at `16t`). Therefore, this diagnostic **does not measure speedup or parity against Intel GKL AVX-512**; an equal-thread rerun with `libgomp1` installed and `IntelPairHmm - Using CPU-supported AVX-512 instructions` confirmed on the stock side is pending.
- **What this diagnostic *did* confirm:**
  - **CladeCall `v1.0.0` on `x86_64` has a known pericentromeric straggler bug:** On `c7i.16xlarge`, `v1.0.0`'s default `IntelPairHmmOMP` path took `71.0 min` on a single `chr16:34.5M–35.1M` shard (and timed out at `180 s` in this diagnostic), and differed by `6` records out of `1,680,012` vs. the pure-Java baseline on `chr20:10M–20M`.
  - **Rust SIMD `FgklPairHmm (f64)` (`-Dgatk.forceFgklPairHmm=true`):** Completed `chr16:34.5M–35.1M` in **`38.96 s`** (`27.61 s` in `f32` mode) and matched the pure-Java Broad `4.5.0.0` baseline with **`0` diffs across all `1,680,012` records** (`structural_header_identical: true`, SHA-256 `e1731e4d...`). Parity against **GKL-enabled** Broad `4.5.0.0` on x86_64 will be settled by the upcoming `libgomp1` rerun before releasing `v1.0.1`.
