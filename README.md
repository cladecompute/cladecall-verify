# CladeCall — Auditable Self-Verification Suite & Pipeline Integrations

**Maintained by [Clade Systems LLC](https://cladecompute.com) (`Clade Compute`)**

This repository contains the open-source (MIT) verification harness, 1-click AWS Graviton4 CloudFormation stack, equivalence & benchmark reports, and workflow integrations for **CladeCall** — drop-in native Rust & SIMD acceleration for **Broad Institute GATK 4.5.0.0** (`HaplotypeCaller`, invoked via `gatk-accel`) plus an optional BQSR-free MIT-licensed Stage 1 (`bwa-mem3` + `dupblaster` + `mako`).

> **Don't trust vendor benchmarks.** Run [`scripts/self_verify_suite.sh`](scripts/self_verify_suite.sh) against official **Broad Institute GATK 4.5.0.0** on public GIAB **HG002** (or your own internal BAM) inside your own VPC under `--network=none` and inspect the SHA-256 digests yourself.

---

## Verified Reference Checksums (Public GIAB HG002 · GRCh38)

Measured live on AWS Graviton4 `c8gd.16xlarge` (64 vCPU, NVMe, `us-east-1` `$0.8704/hr` Dec 2026 Spot / `$3.1354/hr` On-Demand; stock Broad GATK on ARM64 runs pure Java without Intel GKL) and Linux `x86_64` CI (where stock Broad uses Intel GKL):

| Verification Test | Broad GATK `4.5.0.0` | `CladeCall` | Speedup | Record-Body SHA-256 Match |
|---|---:|---:|---:|---|
| **Full human `chr20` (64.44 Mb contig, `-ERC GVCF`, 16 shards, ARM64)** | 162.71 s (pure Java) | 19.58 s | **8.31×** | **0 diffs across 9,911,362 records** (`03c51b3f...f1c4f326`) |
| **Full human `chr20` (64.44 Mb contig, `-ERC NONE`, 16 shards, ARM64)** | 139.60 s (pure Java) | 14.16 s | **9.86×** | **0 diffs across 93,337 records** (`d669f141...9e05d94`) |
| **1-Click AWS CloudFormation Self-Verify (`chr20:10M-20M`, `-ERC GVCF`, 4t, ARM64 Spot)** | 275.92 s (pure Java) | **20.78 s** (`6m 52s` total EC2, `~$0.10`) | **13.28×** | **0 diffs across 1,607,357 records** (`738abca5...59a88d36`) |
| **GIAB HG002 60× `chr20:10M-12M` (`-ERC NONE` / `-ERC GVCF`, x86_64 CI)** | 46.50 s / 60.39 s (Intel GKL) | 16.05 s / 20.17 s | **2.90× / 2.99×** | **0 diffs** (`4dbd249c...` / `aa35b842...`) |
| **Full 2.92 Gb 30× GRCh38 WGS `HaplotypeCaller` (`-ERC GVCF` / `-ERC NONE`, 401 shards)** | Parabricks 4× T4: `22.90m` / `10.40m` | **8.00 min / 5.37 min** (`$0.40` / `$0.27` OD) | **2.86× / 1.94× vs. 4× T4 GPU** | Official Illumina `hap.py v0.3.15` ≡ `happy-eval v0.2.4` (`0` Δ) |
| **Optional Turnkey 30× GRCh38 `FASTQ → GVCF` (89 GB HG002, BQSR-free)** | Parabricks 4× T4: `66.09m` (`$4.31` OD) | **21.50 min** (`$1.06` OD / `~$0.34` Spot) | **3.07× faster, 4.05× cheaper OD** | `13.50m` Stage 1 + `8.00m` HC (`1.67s` `.tbi`; `--network=none`) |

> **Verbatim Audit Evidence Archive:** All raw AWS logs, host `uname -a`/`/etc/os-release`/`lscpu`, input SHA-256 digests, live NVIDIA Clara Parabricks `4.8.0-1` (`g4dn.12xlarge`, 4× Tesla T4) logs, official Illumina `hap.py v0.3.15 --engine=vcfeval` & `happy-eval v0.2.4` CSVs (0 variant delta on GIAB v4.2.1 & CMRG v1.00), and the live 1-click CloudFormation verification report are archived in **[`evidence/hg002-v1.0.0/`](evidence/hg002-v1.0.0/README.md)**.

*Scope notes: Broad Terra WARP's published `~$5` preemptible guidance includes BQSR, QC metrics, VerifyBamID, CRAM conversion, and reblocking (a broader pipeline scope than our BQSR-free turnkey flow). Optional Stage 1 (`bwa-mem3 v0.18.0 + dupblaster + mako`, BQSR-free) requires full lab validation if adopted; note `bwa-mem3 0.18.0` lacks `.alt` MAPQ post-processing on ALT-bearing GRCh38 (`Homo_sapiens_assembly38.fasta`, 3,366 contigs), so use GRCh38 primary/no-alt for Turnkey or retain `.alt`-aware `bwa-mem2` BAMs for Drop-In Stage 3 (`gatk-accel HaplotypeCaller`). Full 64-character SHA-256 digests and provenance are published in [`docs/CladeCall-Validation-Report-HG002-GRCh38.pdf`](docs/CladeCall-Validation-Report-HG002-GRCh38.pdf).*

---

## Customer Self-Verification (Air-Gapped)

Request a free 30-day offline Ed25519 evaluation key (`GPRO1...`) at **[cladecompute.com/#pilot](https://cladecompute.com/#pilot)** or email `thomas@cladecompute.com`, then run:

```bash
# Option A: Public GIAB HG002 chr20:10M-20M self-verify on any Linux x86_64 / ARM64 host with Docker
./scripts/self_verify_suite.sh \
  --giab-chr20 \
  --lab-name "Your Clinical Lab" \
  --image ghcr.io/cladecompute/cladecall:v1.0.0 \
  --license /path/to/eval.lic \
  --out-dir ./hg002-verify-out
```

What [`scripts/self_verify_suite.sh`](scripts/self_verify_suite.sh) verifies automatically:
1. **Air-gap & license hygiene:** Runs `gatk-accel --self-test` under `docker run --network=none`, confirms no GPLv3 `bwa` binary is present in `PATH`, and verifies `/opt/gatk-accel/THIRD_PARTY_LICENSES.txt` is non-empty.
2. **Bit-exactness vs. official Broad `gatk-package-4.5.0.0-local.jar`:** Streams a public GIAB HG002 GRCh38 `chr20` slice (`HG002.GRCh38.60x.1.bam`, downsampled to 30× with `GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta.gz`) — or runs on your own internal `--bam` and `--reference` — executes unmodified Broad GATK `4.5.0.0` and `CladeCall` side-by-side under `--network=none`, asserts identical `grep -v '^#' | sha256sum` record-body digests, and checks structural VCF `#` header parity.
3. **JSON, Markdown & printable HTML bundle:** Emits `verification_report.json` (importable into the browser-local `/verify` printable report generator), `verification_report.md`, and `verification_report.html` with Laboratory Director signature lines.

### Option B: 1-Click AWS Graviton4 (`c8gd.16xlarge` Spot) Self-Verification

Deploy [`aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml`](aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml) in `us-east-1` (`Mode=giab-chr20` ~10 min / ~$0.15 indicative Spot cost; instance auto-terminates on completion or failure after uploading reports and logs to your S3 bucket).

---

## Drop-In Workflow Integrations

| Platform | Ready-to-Use Template |
|---|---|
| **Nextflow / `nf-core/sarek`** | [`integrations/nextflow/nf-core-sarek.config`](integrations/nextflow/nf-core-sarek.config) |
| **Broad Terra / WDL / Cromwell** | [`integrations/wdl/HaplotypeCallerAccel.wdl`](integrations/wdl/HaplotypeCallerAccel.wdl) |
| **Hospital / Academic Slurm + Apptainer (`.sif`)** | [`integrations/slurm/run_apptainer_wgs.sh`](integrations/slurm/run_apptainer_wgs.sh) |
| **AWS Batch (Graviton4 Spot, `networkMode: none`)** | [`integrations/aws-batch/graviton4-spot-jobdef.json`](integrations/aws-batch/graviton4-spot-jobdef.json) |

---

## Published Technical & Equivalence Documentation

- **[HG002 GRCh38 Software Equivalence & Benchmark Report (PDF)](docs/CladeCall-Validation-Report-HG002-GRCh38.pdf)** — AWS provenance, 64-char SHA-256 digests, 401-shard latency histogram, and Laboratory Director review sign-off form.
- **[Clinical Equivalence & Product Brief (PDF)](docs/CladeCall-Clinical-Validation-Brief.pdf)** — Equivalence evidence supporting laboratory-directed revalidation under CLIA `42 CFR §493.1253`, AMP/CAP (Roy et al., *J Mol Diagn* 2018, Rec. 4, 14 & 17), CAP Molecular Pathology requirements, and ISO 15189:2022 §7.3.
- **[Technical Architecture Whitepaper (PDF)](docs/CladeCall-Technical-Whitepaper.pdf)** — Native Rust JNI assembly, ARM64 NEON & x86_64 AVX-512 PairHMM/SW, 401-shard hotspot balancing, and optional MIT Stage 1 (`bwa-mem3` + `dupblaster` + `mako`).
- **[Third-Party Open-Source License Notices](THIRD_PARTY_LICENSES.txt)** — Complete component license ledger (zero GPLv3 bioinformatics binaries; OpenJDK 21 runtime under GPLv2+CE).

---

*CladeCall is general-purpose bioinformatics compute-acceleration infrastructure developed by **Clade Systems LLC** (Wyoming LLC, operating Clade Compute at [cladecompute.com](https://cladecompute.com)). It is not a medical device or IVD; software equivalence verification is not clinical assay validation, and analytical validation, revalidation scope, and diagnostic sign-off remain solely the responsibility of the clinical Laboratory Director.*
