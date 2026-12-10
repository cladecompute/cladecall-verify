# CladeCall — Auditable Self-Verification Suite & Pipeline Integrations

**Maintained by [Clade Systems LLC](https://cladecompute.com) (`Clade Compute`)**

This repository contains the open-source (MIT) verification harness, 1-click AWS Graviton4 CloudFormation stack, equivalence & benchmark reports, and workflow integrations for **CladeCall `v1.1.2`** — drop-in native Rust & SIMD acceleration for **Broad Institute GATK `4.7.0.0`** (`HaplotypeCaller`, invoked via `gatk` or `gatk-accel`; `v1.1.2` directly verified `0` diffs across Broad `4.6.0.0`, `4.6.2.0`, and `4.7.0.0` on `chr20:10M–20M`; `v1.0.x` remains available for Graviton4 / ARM64 labs pinned to `4.5.0.0`) plus an optional BQSR-free MIT-licensed Stage 1 (`bwa-mem3` + `dupblaster` + `mako`).

> **Don't trust vendor benchmarks.** Run [`scripts/self_verify_suite.sh`](scripts/self_verify_suite.sh) against official **Broad Institute GATK `4.7.0.0`** (or `4.6.0.0` / `4.6.2.0`) on public GIAB **HG002** (or your own internal BAM) inside your own VPC under `--network=none` and inspect the SHA-256 digests yourself. For a full architectural & cost comparison against Sentieon, NVIDIA Parabricks, and Illumina DRAGEN, see our **[GATK Alternatives Buyer's Guide](https://cladecompute.com/guides/gatk-alternatives-for-high-throughput-labs)**.

---

## Verified Reference Parity & Speed (Public GIAB HG002 · No-Alt GRCh38)

All 30× GRCh38 metrics below come from **one single unified no-alt GRCh38 benchmark dataset** (`GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta`, `2,923,745,463 bp`) measured on AWS Graviton4 `c8gd.16xlarge` (64 vCPU, `$3.1354/hr` `us-east-1` On-Demand / `$1.0974/hr` illustrative 65%-off Spot; stock Broad runs pure Java on ARM64, `1,600 MB/JVM`) and Intel Xeon Sapphire Rapids `c7i.16xlarge` (64 vCPU, `libgomp1` installed, **`IntelPairHmm - Using CPU-supported AVX-512 instructions` confirmed** in stock Broad logs).

### 1. Side-by-Side Parity vs. Unmodified Broad Institute GATK `4.7.0.0` (`4.6.0.0–4.7.0.0`)

| Verification Test | Stock Broad `4.7.0.0` | `CladeCall v1.1.2` | Speedup | Record-Body Parity & SHA-256 |
|---|---:|---:|---:|---|
| **Full 2.92 Gb 30× GRCh38 `-ERC GVCF`** (`401` identical shards, Graviton4 64 vCPU) | `52.20 core-hrs` (`$0.90` Spot / `$2.56` OD) · `177.62 min` wall (`$9.28` OD, max shard `2.93 hrs`, 28% util) | **`8.59 min`** node (`$0.16` Spot / `$0.45` OD; `6.39` busy core-hrs, max shard `4.91 min`) | **`8.16×` busy CPU** · **`20.69×` wall** | **`489,974,979 / 489,975,011` (`99.9999935%`) byte-identical**; `0` GT/QUAL/GQ/AD/ALT diffs; `32` FMA lines (`28` `<NON_REF>` PL max Δ `45`, `1` DP, `1` MIN_DP, `2` `chrX` ref-block boundary `info_diffs: 1`); `0` diffs with `LOGLESS_CACHING` (`174.7 min`, stock speed) |
| **Full 2.92 Gb 30× GRCh38 `-ERC NONE`** (`401` identical shards, Graviton4 64 vCPU) | `175.82 min` (`10,549.41 s`, 64 JVMs, pure Java; `4,947,547` recs) | **`6.03 min`** `v1.1.1` / **`6.07 min`** `v1.1.2` (`4,947,502` recs; `-45`) | **`29.17×` wall** | GIAB v4.2.1 (`3.89M` truth): **`0` SNP TP/FN/FP Δ**, **`0` INDEL TP/FN Δ (`1` FP Δ)** vs. Broad `4.7.0.0`; CMRG v1.00: **`0` TP/FN/FP Δ** *(truth-set evaluated; no full-genome position-keyed `-ERC NONE` record diff; `0 / 16,935` on `chr20:10M–20M`)* |
| **ARM64 `v1.1.2` Parity vs. Broad `4.6.0–4.7.0`** (`chr20:10M–20M`, 4t) | `288.21 s` GVCF / `224.30 s` NONE | **`20.03 s`** GVCF / **`12.70 s`** NONE | **`14.39×` / `17.66×`** | **`0` diffs** across `1,607,359` GVCF (`fba73fbc…`) & `16,935` NONE (`3b7b973b…`) records (cross-arch identical to x86_64); **`v1.1.2` directly verified `0 / 1,701,444` diffs across Broad `4.6.0.0`, `4.6.2.0`, & `4.7.0.0`** (`193c01f9…`) |
| **x86_64 Intel Xeon AVX-512 Equal-Thread (`4t vs 4t`)** (`chr20:10M–20M` only, `c7i.16xlarge`, `libgomp1`) | `128.85 s` (GKL AVX-512 `f64`) · `126.98 s` (GKL `f32` default) | **`17.22 s`** (`FgklPairHmm f64` default) · **`64.14 s`** (`-Dgatk.useIntelPairHmm=true` `f32`) | **`7.48×`** (`f64`) · **`1.98×`** (opt-in `f32`) | **`0` diffs** vs. Broad `f64` (`--native-pair-hmm-use-double-precision`, `fba73fbc…`, `chr20:10M–20M` only); `7 / 1,607,359` `<NON_REF>` PL diffs vs. stock x86 `f32` default; **`0` diffs** vs. stock `f32` (`a52b7e58…`) via `-Dgatk.useIntelPairHmm=true` |
| **Live End-to-End `nf-core/sarek 3.12.0`** (`10 Mb` `chr20:10M–20M`, 1 sample, `Nextflow 26.10.7`, `--network=none`) | Official `nf-core/sarek -r 3.12.0` (`integrations/nextflow/nf-core-sarek.config`) | **`1m 46s`** (`9/9` processes; `51.9 s` HC) | **Integration Proof** | Emitted valid `HG002.haplotypecaller.g.vcf.gz` + downstream `GATK4_GENOMICSDBIMPORT` & `GATK4_GENOTYPEGVCFS` `joint_germline.vcf.gz` *(pipeline integration proof; not diffed vs. stock `sarek`)* |
| **x86_64 Full `chr20` (`v1.1.2`, position-keyed) & Full WGS (`v1.1.0`)** (`c7i.16xlarge`, 64 vCPU) | `chr20`: `370.39 s` (`6.17m`, 16×4t GKL `f64`); no stock x86 WGS run | **`145.53 s` / `128.14 s`** `chr20` (`2.55×–2.88×`) · **`10.63 min`** WGS (`v1.1.0`) | `2.55×–2.88×` (`chr20`) | **Position-keyed (`10,589,923` recs): `0` GT diffs, `0` ALT diffs, `0` variant-only diffs (`gt_diff_in_giab_hc = 0`)**; `99.99956%` byte-identical (`47 → 43` shared diffs w/ `DisableIntrinsic=_dlog10`: `11` harness shard-boundary ref-blocks + `21` PL-only + `11` in 68 bp pericentromeric region `chr20:28.83M`; strict `0`-diff is `chr20:10M–20M`) |

### 2. Optional Turnkey 30× GRCh38 `FASTQ → GVCF` (No-Alt GRCh38, BQSR-Free) — Throughput & Official Illumina `hap.py v0.3.15` Accuracy

| Pipeline Configuration (89 GB GIAB HG002 30× FASTQs) | Wall Time | Compute Cost (On-Demand) | Speed / Cost vs. `4× Tesla T4` GPU | Official Illumina `hap.py v0.3.15 --engine=vcfeval` Accuracy |
|---|---:|---:|---|---|
| **CladeCall `v1.1.2` Turnkey `FASTQ → GVCF`** (`bwa-mem3 + dupblaster + mako + HC`, `c8gd.16xlarge` Graviton4, 0 GPUs, `--network=none`) | **`22.80 min`** (`14.15m` Stage 1 + `8.59m` HC GVCF) | **`$1.19`** (`$3.1354/hr` OD; `$0.42` Spot) | **`2.91×` faster, `3.63×` cheaper OD vs. `4× Tesla T4`** | **GIAB v4.2.1:** SNP F1 **`99.17%`** (Recall `99.29%`, Prec `99.06%`), INDEL F1 **`98.41%`** (Recall `98.14%`, Prec `98.68%`) · **CMRG v1.00:** SNP F1 **`95.06%`**, INDEL F1 **`91.14%`** (`0` Δ vs. `happy-eval v0.2.4`) |
| **NVIDIA Clara Parabricks `4.8.0-1`** (`g4dn.12xlarge`, **`4× Tesla T4` GPUs**, `--low-memory`, 1 stream/GPU) | `66.25 min` (`43.19m` `fq2bam` + `23.06m` / `1,383.74s` HC GVCF) | `$4.32` (`$3.912/hr` OD) | Reference `4× Tesla T4` GPU baseline *(newer 4× L4 is faster; NVIDIA docs cite `17.75m` `fq2bam` on 4× L4)* | Not compared with stock GATK (`fq2bam` + GPU HC reference baseline) |

> **Verbatim Audit Evidence Archive:** All raw AWS logs, host `lscpu`, input SHA-256 digests, `cladecall_v112_64c_core_sec_summary.json`, direct `v1.1.2` vs. Broad `4.6.0.0`/`4.6.2.0`/`4.7.0.0` `0`-diff JSONs, confirmed Intel GKL AVX-512 `f64` & opt-in `-Dgatk.useIntelPairHmm=true` `f32` logs, position-keyed full-`chr20` x86 parity JSONs (`0` GT/ALT diffs; `47 → 43` shared diffs w/ `DisableIntrinsic=_dlog10`), and live 10 Mb `nf-core/sarek 3.12.0` integration logs are archived in **[`evidence/hg002-v1.1.2/`](evidence/hg002-v1.1.2/README.md)** (previous `v1.1.1` & `v1.0.0` + Parabricks `4× Tesla T4` archives in [`evidence/hg002-v1.1.1/`](evidence/hg002-v1.1.1/README.md) and [`evidence/hg002-v1.0.0/`](evidence/hg002-v1.0.0/README.md)).

*Scope notes: Broad Terra WARP's published `~$5` preemptible guidance includes BQSR, QC metrics, VerifyBamID, CRAM conversion, and reblocking (a broader scope than our BQSR-free turnkey flow). Optional Stage 1 (`bwa-mem3 v0.18.0 + dupblaster + mako`, BQSR-free) requires full lab validation if adopted and should be run on GRCh38 primary/no-alt (`bwa-mem3 0.18.0` lacks `.alt` MAPQ post-processing); retain your existing `.alt`-aware `bwa-mem2` BAMs for Drop-In Stage 3 (`gatk HaplotypeCaller`). Full 64-character SHA-256 digests and provenance are published in [`docs/CladeCall-Validation-Report-HG002-GRCh38.pdf`](docs/CladeCall-Validation-Report-HG002-GRCh38.pdf).*

---

## Customer Self-Verification, RUO Bridging & OEM Integration (Air-Gapped)

> **RUO & OEM Documentation:** See **[cladecompute.com/ruo-oem](https://cladecompute.com/ruo-oem)**, our ready-to-adopt **[RUO Bridging Verification Protocol](docs/RUO_BRIDGING_VERIFICATION_PROTOCOL.md)** (ISO 15189:2022 §7.3 / EU IVDR Art. 5(5) / CLIA-CAP), our **[OEM & Tertiary SaaS Integration Pack](docs/OEM_INTEGRATION_PACK.md)** (ISO 13485 partner spec), and the multi-sample cohort runner [`scripts/cohort_bridging_verify.sh`](scripts/cohort_bridging_verify.sh) (`samples.example.tsv`).

Request a free 30-day offline Ed25519 evaluation key (`GPRO1...`) at **[cladecompute.com/#pilot](https://cladecompute.com/#pilot)** or email `thomas@cladecompute.com`, then run:

```bash
# Option A: Public GIAB HG002 chr20:10M-20M self-verify on any Linux x86_64 / ARM64 host with Docker
./scripts/self_verify_suite.sh \
  --giab-chr20 \
  --lab-name "Your Clinical Lab" \
  --image ghcr.io/cladecompute/cladecall:v1.1.2 \
  --license /path/to/eval.lic \
  --out-dir ./hg002-verify-out
```

What [`scripts/self_verify_suite.sh`](scripts/self_verify_suite.sh) verifies automatically:
1. **Air-gap & license hygiene:** Runs `gatk-accel --self-test` under `docker run --network=none`, confirms no GPLv3 `bwa` binary is present in `PATH`, and verifies `/opt/gatk-accel/THIRD_PARTY_LICENSES.txt` is non-empty.
2. **Record-body parity vs. official Broad `gatk-package-4.7.0.0-local.jar`** (or pass `--stock-jar` for `4.6.0.0` / `4.6.2.0`): Streams a public GIAB HG002 GRCh38 `chr20` slice (`HG002.GRCh38.60x.1.bam`, downsampled to 30× with `GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta.gz`) — or runs on your own internal `--bam` and `--reference` — executes unmodified Broad GATK and `CladeCall` side-by-side under `--network=none` (using `--native-pair-hmm-use-double-precision` on x86_64; or pass `--java-options "-Dgatk.useIntelPairHmm=true"` for `0`-diff parity vs. stock x86_64 `f32`), asserts identical `grep -v '^#' | sha256sum` record-body digests, and checks structural VCF `#` header parity.
3. **JSON, Markdown & printable HTML bundle:** Emits `verification_report.json` (importable into the browser-local `/verify` printable report generator), `verification_report.md`, and `verification_report.html` with Laboratory Director signature lines.

### Option B: 1-Click AWS Graviton4 (`c8gd.16xlarge` Spot) Self-Verification

Deploy [`aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml`](aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml) in `us-east-1` (`Mode=giab-chr20` ~7 min / `~$0.10` indicative Spot cost; instance auto-terminates on completion or failure after uploading reports and logs to your S3 bucket).

---

## Drop-In Workflow Integrations

`CladeCall v1.1.2` provides a drop-in `/usr/local/bin/gatk` entrypoint supporting `--java-options`, `--version` (`The Genome Analysis Toolkit (GATK) v4.7.0.0`, `HTSJDK Version: 5.0.0`, `Picard Version: 3.5.0`), and live-verified `nf-core/sarek 3.12.0` execution under `--network=none`.

| Platform | Ready-to-Use Template |
|---|---|
| **Nextflow / `nf-core/sarek 3.12.0`** | [`integrations/nextflow/nf-core-sarek.config`](integrations/nextflow/nf-core-sarek.config) |
| **Broad Terra / WDL / Cromwell** | [`integrations/wdl/HaplotypeCallerAccel.wdl`](integrations/wdl/HaplotypeCallerAccel.wdl) |
| **Hospital / Academic Slurm + Apptainer (`.sif`)** | [`integrations/slurm/run_apptainer_wgs.sh`](integrations/slurm/run_apptainer_wgs.sh) |
| **AWS Batch (Graviton4 Spot, `networkMode: none`)** | [`integrations/aws-batch/graviton4-spot-jobdef.json`](integrations/aws-batch/graviton4-spot-jobdef.json) |

---

## Published Technical & Equivalence Documentation

- **[HG002 GRCh38 Software Equivalence & Benchmark Report (PDF)](docs/CladeCall-Validation-Report-HG002-GRCh38.pdf)** — AWS provenance, 64-char SHA-256 digests, full-genome `489,975,011`-record parity & Illumina `hap.py v0.3.15` accuracy, and Laboratory Director review sign-off form.
- **[Clinical Equivalence & Product Brief (PDF)](docs/CladeCall-Clinical-Validation-Brief.pdf)** — Equivalence evidence supporting laboratory-directed revalidation under CLIA `42 CFR §493.1253`, AMP/CAP (Roy et al., *J Mol Diagn* 2018, Rec. 4, 14 & 17), CAP Molecular Pathology requirements, and ISO 15189:2022 §7.3.
- **[Technical Architecture Whitepaper (PDF)](docs/CladeCall-Technical-Whitepaper.pdf)** — Native Rust JNI assembly, ARM64 NEON & x86_64 AVX-512 PairHMM/SW, 401-shard hotspot balancing, and optional MIT Stage 1 (`bwa-mem3` + `dupblaster` + `mako`).
- **[Third-Party Open-Source License Notices](THIRD_PARTY_LICENSES.txt)** — Complete component license ledger (zero GPLv3 bioinformatics binaries; OpenJDK 21 runtime under GPLv2+CE).

---

*CladeCall is general-purpose bioinformatics compute-acceleration infrastructure developed by **Clade Systems LLC** (Wyoming LLC, operating Clade Compute at [cladecompute.com](https://cladecompute.com)). It is not a medical device or IVD; software equivalence verification is not clinical assay validation, and analytical validation, revalidation scope, and diagnostic sign-off remain solely the responsibility of the clinical Laboratory Director.*
