# GATK-Accel-Pro — Auditable Self-Verification Suite & Pipeline Integrations

**Maintained by [Clade Systems LLC](https://cladecompute.com) (`Clade Compute`)**

This repository contains the complete, open-source (MIT) verification harness, 1-click AWS Graviton4 CloudFormation stack, validation documentation, and workflow integrations for **GATK-Accel-Pro** — drop-in native Rust & SIMD acceleration for **Broad Institute GATK 4.5.0.0** (`HaplotypeCaller`) plus a permissive MIT/BSD turnkey `FASTQ → GVCF` pipeline.

> **Don't trust vendor benchmarks.** Run [`scripts/self_verify_suite.sh`](scripts/self_verify_suite.sh) against official **Broad Institute GATK 4.5.0.0** on public GIAB **HG002** (or your own internal BAM) inside your own VPC under `--network=none` and inspect the SHA-256 hashes yourself.

---

## Verified Reference Checksums (Public GIAB HG002 · GRCh38)

Measured live on a single AWS Graviton4 `c8gd.16xlarge` (64 vCPU, NVMe, `us-east-1` `$0.8704/hr` Spot / `$3.1354/hr` On-Demand):

| Verification Test | Broad GATK `4.5.0.0` | `GATK-Accel-Pro` | Speedup | Record-Body SHA-256 Match |
|---|---:|---:|---:|---|
| **10 Mb chr20 (`chr20:10M-20M`, `-ERC GVCF`, 4t)** | 44.33 s | 3.17 s | **13.99×** | **0 diffs** (`68b7b433...`) |
| **Full 57.94 Mb human `chr20` (`-ERC GVCF`, 16 shards)** | 428.05 s | 51.49 s | **8.31×** | **0 diffs across 9,911,362 records** (`19c63f0c...`) |
| **Full 57.94 Mb human `chr20` (`-ERC NONE`, 16 shards)** | 405.51 s | 41.12 s | **9.86×** | **0 diffs** (`22316fa3...`) |
| **Full 30× GRCh38 WGS `BAM → GVCF` (2.92 Gb, BWA-MEM `-Y`)** | ~66.6 min est. (8.31× parity) | **8.01 min** | **~8.3×** | `$0.12` Spot / `$0.42` On-Demand |
| **Full Turnkey 30× GRCh38 WGS `FASTQ → GVCF` (89 GB HG002)** | Broad Terra WARP ~$5.23 Spot | **20.90 min** | **94% cheaper** | `$0.30` Spot / `$1.09` On-Demand (`--network=none`) |

Full 64-character SHA-256 digests, S3 input URIs (`s3://broad-references/...`, `s3://giab/...`), per-shard latency distributions, and CAP/CLIA Laboratory Director sign-off tables are published in [`docs/GATK-Accel-Pro-Validation-Report-HG002-GRCh38.pdf`](docs/GATK-Accel-Pro-Validation-Report-HG002-GRCh38.pdf).

---

## 10-Minute Customer Self-Verification (Air-Gapped)

Request a free 30-day offline Ed25519 evaluation key (`GPRO1...`) at **[cladecompute.com/#pilot](https://cladecompute.com/#pilot)** or email `thomas@cladecompute.com`, then run:

```bash
# Option A: Run locally or on any Linux x86_64 / ARM64 host with Docker
export GATK_ACCEL_LICENSE_FILE=/path/to/eval.lic
./scripts/self_verify_suite.sh --mode quick --out ./hg002-verify-out
```

What [`scripts/self_verify_suite.sh`](scripts/self_verify_suite.sh) verifies automatically:
1. **Air-gap & license compliance:** Executes under `docker run --network=none`, confirms zero outbound sockets, zero GPLv3 `bwa` binaries, and validates `/opt/gatk-accel/THIRD_PARTY_LICENSES.txt`.
2. **Bit-exactness vs. official Broad `broadinstitute/gatk:4.5.0.0`:** Downloads a public GIAB HG002 GRCh38 `chr20` slice (or uses your own `--bam`), runs unmodified Broad GATK `4.5.0.0` and `GATK-Accel-Pro` side-by-side with identical CLI arguments, and asserts identical `grep -v '^#' | sha256sum` digests.
3. **JSON & Markdown audit bundle:** Calls [`scripts/generate_equivalence_report.py`](scripts/generate_equivalence_report.py) to emit a signed-ready CAP `MOL.34229` / CLIA `42 CFR §493.1253` verification dossier.

### Option B: 1-Click AWS Graviton4 (`c8gd.16xlarge` Spot) Self-Verification

Deploy [`aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml`](aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml) in `us-east-1` (~$0.20 total AWS Spot cost; instance auto-terminates after uploading the verification report to your S3 bucket).

---

## Drop-In Workflow Integrations

| Platform | Ready-to-Use Template |
|---|---|
| **Nextflow / `nf-core/sarek`** | [`integrations/nextflow/nf-core-sarek.config`](integrations/nextflow/nf-core-sarek.config) |
| **Broad Terra / WDL / Cromwell** | [`integrations/wdl/HaplotypeCallerAccel.wdl`](integrations/wdl/HaplotypeCallerAccel.wdl) |
| **Hospital / Academic Slurm + Apptainer (`.sif`)** | [`integrations/slurm/run_apptainer_wgs.sh`](integrations/slurm/run_apptainer_wgs.sh) |
| **AWS Batch (Graviton4 Spot, `networkMode: none`)** | [`integrations/aws-batch/graviton4-spot-jobdef.json`](integrations/aws-batch/graviton4-spot-jobdef.json) |

---

## Published Technical & Regulatory Documentation

- **[HG002 GRCh38 Audit-Grade Validation Report (PDF)](docs/GATK-Accel-Pro-Validation-Report-HG002-GRCh38.pdf)** — Exact AWS provenance, 64-char SHA-256 digests, shard histograms, CAP/CLIA sign-off sheet.
- **[Clinical Validation & CAP/AMP Equivalence Brief (PDF)](docs/GATK-Accel-Pro-Clinical-Validation-Brief.pdf)** — Lightweight verification pathway under CAP `MOL.34229`/`MOL.35815`, CLIA `42 CFR §493.1253`, and ISO 15189:2022.
- **[Technical Architecture Whitepaper (PDF)](docs/GATK-Accel-Pro-Technical-Whitepaper.pdf)** — Native Rust JNI assembly, ARM64 NEON & x86_64 AVX-512 PairHMM/SW, 401-shard hotspot balancing, and MIT/BSD Stage 1 (`bwa-mem3` + `dupblaster` + `mako`).
- **[Third-Party Open-Source License Notices](THIRD_PARTY_LICENSES.txt)** — Complete permissive dependency ledger (zero GPLv3 bioinformatics binaries).

---

*GATK-Accel-Pro is general-purpose bioinformatics compute-acceleration infrastructure developed by **Clade Systems LLC** (Wyoming LLC, operating Clade Compute at [cladecompute.com](https://cladecompute.com)). It is not a medical device or IVD; analytical validation and diagnostic sign-off remain the responsibility of the clinical Laboratory Director.*
