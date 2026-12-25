# Live Clinical Diagnostic Panel (`280.6×` ACMG-25) & Full 24-Chromosome Human WES Benchmark (`CladeCall v1.1.2`)

Cross-architecture head-to-head AWS verification executed on **2026-12-25** (`us-east-1`, `--network=none` offline Ed25519 license) against unmodified Broad Institute **`gatk-package-4.7.0.0-local.jar`** (`SHA-256: 882e180707e0e6887885853fc486fa54098620fe9a80bdcdaaa655c7e3861365`) on identical 64-vCPU hardware:
- **AWS Graviton4 (`aarch64`):** `c8gd.16xlarge` (64 vCPU, local NVMe; Stock Broad runs pure Java without Intel GKL) — [`aarch64/`](aarch64/)
- **AWS Intel Xeon Sapphire Rapids (`x86_64`):** `c7i.16xlarge` (64 vCPU, Platinum 8488C, gp3 EBS; Stock Broad confirmed `IntelSmithWaterman` + `IntelPairHmm - Using CPU-supported AVX-512 instructions` in `panel_stock_4t.log` and `wes_stock_chr1.log`) — [`x86_64/`](x86_64/)
- **Container Image:** `ghcr.io/cladecompute/cladecall:v1.1.2` (`sha256:99b410b38171a9af7c169b89ee9a28068398af56aaf77e94a54813b77a4d28b8`, multi-arch)

---

## 1. `280.6×` Clinical Diagnostic Panel (25 ACMG Hereditary Cancer & Cardiac Genes)

- **Input:** GIAB HG002 Illumina `300×` GRCh38 BAM subset via indexed seek (`samtools view -M`) across **485 merged coding targets (`211,841 bp`, `280.6×` mean depth)** covering `BRCA1`, `BRCA2`, `TP53`, `MLH1`, `MSH2`, `MSH6`, `PMS2`, `PALB2`, `ATM`, `CHEK2`, `APC`, `PTEN`, `STK11`, `CDH1`, `VHL`, `RET`, `LDLR`, `APOB`, `PCSK9`, `MYBPC3`, `MYH7`, `SCN5A`, `KCNQ1`, `KCNH2`, and `FBN1` (`1,120` Stock Broad `-ERC GVCF` records).

| Architecture & Mode | Stock Broad 4.7 | CladeCall v1.1.2 | Speedup | Record-Body Parity vs. Stock Broad 4.7 | CladeCall Record-Body SHA-256 |
|---|---:|---:|---:|---|---|
| **Graviton4 — Single-Traversal (`4t` vs `4t`)** | `34.54 s` | **`4.56 s`** | **`7.57×`** | **100.000% bit-identical (`0 / 1,120` diffs)** | `037fc3e44f475e4e…` (cross-arch identical!) |
| **Intel Xeon AVX-512 — Single-Traversal (`4t` vs `4t` f64)** | `20.02 s` | **`4.63 s`** | **`4.32×`** | **100.000% bit-identical (`0 / 1,120` diffs)** | `037fc3e44f475e4e…` (cross-arch identical!) |
| **Intel Xeon AVX-512 — Single-Traversal (`4t` vs `4t` default f32)** | `19.78 s` | **`4.63 s`** | **`4.27×`** | **`0` GT/ALT/QUAL/GQ/AD diffs** (`1` `<NON_REF>` PL Δ=1 in `PCSK9`) | `037fc3e44f475e4e…` |
| **Graviton4 — `--parallel-shards 16` (`64c` node)** | `34.54 s` (`4t`) | **`2.98 s`** | **`11.59×`** | **`0` GT/ALT/QUAL/GQ/AD diffs** (`3` `<NON_REF>` `END=` shard cuts) | `bf009b6c2a070f40…` (cross-arch identical!) |
| **Intel Xeon AVX-512 — `--parallel-shards 16` (`64c` node)** | `20.02 s` (`4t`) | **`3.33 s`** | **`6.01×`** | **`0` GT/ALT/QUAL/GQ/AD diffs** (`3` `<NON_REF>` `END=` shard cuts) | `bf009b6c2a070f40…` (cross-arch identical!) |

**Key Takeaway for Clinical Panels:**
- Single-traversal `gatk-accel` (`4t`) finishes a `280×` 25-gene clinical panel in **`4.56 s` (Graviton4)** / **`4.63 s` (Intel Xeon)** with **exact `0`-diff SHA-256 identity** to Broad `4.7.0.0` AND **100% cross-architecture identity** between ARM64 and x86_64.
- Adding `--parallel-shards 16` drops wall-clock to **`2.98 s` (ARM64) / `3.33 s` (x86_64)** with **`0` clinical genotype diffs** (and cross-arch identical SHA-256).

---

## 2. Full 24-Chromosome Human WES (`chr1–chr22, chrX, chrY`, `72.28 Mb` Padded RefSeq CDS)

- **Input:** Public Garvan Institute GIAB `HG001` Whole-Exome Sequencing paired FASTQs (`L001+L002`, `6.3 GB` gzipped), aligned to no-alt GRCh38 with CladeCall Stage 1 (`bwa-mem3 | dupblaster | mako` → sorted duplicate-marked BAM + `.bai`), then called across all 24 primary chromosomes (`72,279,022 bp` padded RefSeq coding intervals; `7,674,378` Stock Broad `-ERC GVCF` records).
- **Stock Broad 4.7 Baseline:** 24-chromosome parallel scatter (`16` concurrent × `4` threads = `64` vCPUs saturated; `--native-pair-hmm-use-double-precision`), concatenated with `bcftools concat` + `bcftools index -t`.
- **CladeCall v1.1.2:** Single-command `gatk-accel HaplotypeCaller -L wes_cds_pad100.bed --parallel-shards 64` (single warmed JVM, zero external scatter-gather orchestration).

| Architecture | Stage 1 FASTQ → BAM | Stock Broad 4.7 (`16×4t` GVCF) | CladeCall (`64-shard` GVCF) | Calling Speedup | CladeCall (`64-shard` `-ERC NONE`) | Full E2E FASTQ → GVCF | CladeCall GVCF SHA-256 (`7,674,439` recs) |
|---|---:|---:|---:|---:|---:|---:|---|
| **AWS Graviton4 (`c8gd.16xlarge`, NVMe)** | `50.23 s` | `359.07 s` (`5.98 min`) | **`17.33 s`** | **`20.72×`** | **`15.23 s`** | **`67.56 s` (`1.13 min`)** | `8d0bf5b86b8f9991…` |
| **AWS Intel Xeon AVX-512 (`c7i.16xlarge`, gp3)** | `160.42 s` | `147.77 s` (`2.46 min`) | **`21.39 s`** | **`6.91×`** | **`17.11 s`** | **`181.81 s` (`3.03 min`)** | `8d0bf5b86b8f9991…` |

### Cross-Architecture Determinism & Transparent Root Cause of the 64-Shard vs. 24-Chromosome WES Diffs
1. **100.000000% Cross-Architecture Determinism:** CladeCall's full 24-chromosome WES GVCF output (`7,674,439` records) produced the **exact same SHA-256 (`8d0bf5b86b8f9991425f423b7ecd2d071a747ee10899f94ecfe80ea600c005d3`) on AWS Graviton4 ARM64 and Intel Xeon x86_64** — zero architecture drift across 7.67 million records (even while Stock Broad `4.7.0.0` itself differed by 1 `<NON_REF>` PL line between ARM64 and x86_64).
2. **Why `wes_full_gvcf_parity.json` shows `567` shared diffs / `204` AD·GQ·QUAL diffs / `7` stock-only variants when comparing `24`-chromosome Stock Broad against `64`-shard CladeCall:**
   - **Cause 1 — Mismatched Scatter Granularity + GATK `PositionalDownsampler` RNG:** Stock Broad ran **24 chromosome shards** (resetting GATK's reservoir downsampling RNG at each chromosome start), whereas CladeCall `--parallel-shards 64` ran **64 shards** (resetting `ThreadLocalRandom` at each of the 64 shard starts). In high-depth WES exons (`>100×–550×`, e.g., `chr11:1016609–1016722` at `DP=430–559`), GATK's default `--max-reads-per-alignment-start 50` downsampler selects a different 50-read subset whenever scatter boundaries change — the same behavior occurs when comparing Stock Broad 24-shard vs. Stock Broad 64-shard.
   - **Cause 2 — Mid-Exon Interval Splitting in `v1.1.2 --parallel-shards`:** In `v1.1.2`, `HaplotypeCallerScatterMain.partitionIntervals()` splits BED intervals by exact base-pair target (`72,279,022 / 64 = 1,129,360 bp`), which cuts inside individual exon intervals at shard boundaries (also responsible for the 3 `<NON_REF>` `END=` ref-block splits in the 16-shard panel run). Planned for `v1.1.3`: snap `--parallel-shards` boundaries to inter-interval gaps whenever `intervals.size() >= numShards` so no exon is ever split mid-interval.

---

## 3. Recommended CLI Settings for External Clinical Benchmarks (`v1.1.2`)

| Assay / Use Case | Strict `0`-Diff Bridging Mode (vs. Stock Broad 4.7) | Maximum-Throughput Production Mode |
|---|---|---|
| **Targeted Clinical Panels (`<1 Mb` BED)** | Single-traversal `gatk-accel` (`-e GATK_ACCEL_THREADS=4`, no `--parallel-shards`) → **`4.6 s`**, **`0` diffs** on ARM64 & x86_64 | `--parallel-shards 16` → **`3.0–3.3 s`**, **`0` GT/ALT/QUAL/GQ/AD diffs** |
| **Whole-Exome Sequencing (WES)** | Match Stock Broad's scatter intervals (e.g., per-chromosome or Nextflow/WDL scatter chunks with single-traversal `gatk-accel` per chunk — verified **`0 / 663,622` diffs** on `HG001` full `chr20` WES in [`../multi-ancestry-wes/`](../multi-ancestry-wes/)) | Single-command `--parallel-shards 64` → **`17.3 s` (Graviton4) / `21.4 s` (Xeon)** GVCF; **`15.2–17.1 s`** `-ERC NONE`; 100% cross-arch identical |
| **30× Whole-Genome Sequencing (WGS)** | Match WDL/Nextflow scatter intervals (401 shards verified `99.9999935%` byte-identical, **`0` GT/ALT/QUAL/GQ/AD diffs** on Graviton4; `0` diffs on `chr20:10M–20M` on both ARM64 & x86_64) | `--parallel-shards 64` (auto hotspot sub-sharding) → **`8.59 min` GVCF / `6.07 min` VCF** on Graviton4 (`c8gd.16xlarge`) |
