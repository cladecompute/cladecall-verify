# OEM & Tertiary Clinical SaaS Integration Pack (`CladeCall v1.1.2`)

**Document Type:** Technical Integration & ISO 13485 / IVDR Partner Architecture Brief  
**Target Audience:** CTOs, VPs of Engineering, and Quality/Regulatory (QA/RA) Leads at Clinical Genomics SaaS, Tertiary Interpretation, and Cloud Omics Platforms  
**Vendor:** Clade Systems LLC (`Clade Compute` · `https://cladecompute.com` · `thomas@cladecompute.com`)

---

## 1. Why Embed CladeCall as Your Secondary-Analysis Engine?

Clinical interpretation and tertiary SaaS platforms (e.g., rare-disease, oncology, and hospital WGS suites) differentiate on **variant annotation, ACMG/AMP classification, phenotype prioritization, and clinical reporting** — yet secondary analysis (`FASTQ → BAM → GVCF`) drives **60–80% of raw cloud compute COGS**.

Embedding `CladeCall` as a containerized secondary-analysis engine beneath your tertiary platform delivers:
- **82% lower AWS Graviton4 calling compute:** `8.59 min` per 30× GRCh38 GVCF on one 64-vCPU Graviton4 node (`$0.45` OD / `$0.16` Spot) vs. Stock Broad `52.20` core-hours (`$2.56` OD / `$0.90` Spot).
- **22.8-min complete `FASTQ → GVCF` (`$1.19` OD, 0 GPUs):** `2.9×` faster and `3.6×` cheaper On-Demand than NVIDIA Parabricks 4.8 on `4× Tesla T4` — eliminating GPU quota bottlenecks and FPGA appliance lock-in.
- **Broad GATK `4.7.0.0` genotype parity:** Drop-in compatibility with existing downstream `GenomicsDBImport`, `GenotypeGVCFs`, VQSR, VEP/SnpEff, and tertiary ingestion pipelines (`0` diffs across Broad `4.6.0.0–4.7.0.0` on `chr20:10M–20M`; `0` GT/QUAL/GQ/AD/ALT diffs across `489.98M` full-WGS GVCF records).
- **Zero license-server infrastructure:** Offline Ed25519 license key mounted read-only (`--network=none`), zero outbound sockets, zero telemetry, zero PHI egress — ready for multi-region EU GDPR / AWS European Sovereign Cloud / US HIPAA VPC deployments.

---

## 2. Immutable Container & CLI Contract

| Property | Specification (`v1.1.2` LTS) |
|---|---|
| **Multi-Arch OCI Image** | `ghcr.io/cladecompute/cladecall:v1.1.2` (`linux/arm64` + `linux/amd64`) |
| **Pinned Digest** | `sha256:99b410b38171a9af7c169b89ee9a28068398af56aaf77e94a54813b77a4d28b8` |
| **Drop-In Entrypoint** | `/usr/local/bin/gatk` (supports `--java-options`, `--version` → `GATK v4.7.0.0`, `HTSJDK 5.0.0`, `Picard 3.5.0`) |
| **Turnkey Entrypoint** | `gatk-accel germline-wgs` (BQSR-free `FASTQ → BAM → GVCF + .tbi`, no-alt GRCh38) |
| **Health / CI Gate** | `gatk-accel --self-test` (verifies native libraries, offline Ed25519 license, and zero network requirement) |
| **Network Isolation** | Runs strictly under `--network=none` (zero DNS, zero HTTP/TCP telemetry, zero external license server) |
| **Exit Codes** | Standard POSIX / Broad GATK exit codes (`0` success, non-zero on validation/IO/license error) |
| **Orchestrators** | AWS Batch, AWS HealthOmics, EKS/Kubernetes, Nextflow (`nf-core/sarek 3.12+`), WDL/Cromwell, Slurm/Apptainer `.sif` |

---

## 3. Supply-Chain Hygiene, SBOM & Licensing Cleanliness

- **Zero GPLv3 Bioinformatics Binaries:** CladeCall's bioinformatics pipeline stack uses exclusively permissive licenses (MIT / Apache-2.0 / BSD-3-Clause / zlib; OpenJDK 21 GPLv2+CE). GPLv3 `bwa` is absent from `PATH` (asserted in CI and `self_verify_suite.sh`).
- **In-Image License Manifest:** Full third-party notices bundled at `/opt/gatk-accel/THIRD_PARTY_LICENSES.txt`.
- **Automated Security Artifacts (Supplied Per Release):**
  - SPDX Software Bill of Materials (SBOM, Syft)
  - Trivy container CVE scan summary
  - Immutable container SHA-256 digest & verbatim HG002 equivalence logs (`cladecall-verify/evidence/hg002-v1.1.2/`)

---

## 4. ISO 13485 / EU IVDR / CLIA Regulatory Responsibility Matrix

CladeCall is licensed to OEM partners as a **SOUP (Software of Unknown Provenance) / RUO compute component** designed to integrate smoothly into the OEM partner's existing **ISO 13485 QMS** and **IVDR / CE-IVD / CLIA** regulatory wrapper:

| Responsibility | Clade Systems LLC (Component Supplier) | OEM / Tertiary SaaS Partner (Legal Manufacturer) |
|---|---|---|
| **Pinned LTS & Regression Testing** | 24-month LTS on `v1.1.x` (Broad `4.7.0.0`), GIAB HG002 parity dossier, deterministic builds | Runs `cohort_bridging_verify.sh` in partner CI/CD on partner reference datasets |
| **Change Control & Advance Notice** | Versioned immutable digests; 30-day advance written notice + diff report for any patch | Evaluates impact under partner ISO 13485 change-control SOP before upgrading tag |
| **SBOM & Security Advisories** | SPDX SBOM, Trivy CVE report, rapid security patch backports on LTS branch | Integrates SBOM into Technical Documentation / post-market cybersecurity file |
| **Clinical Claims & IVDR / FDA Filings** | Supplies RUO / OEM compute component only (no independent clinical claim) | Owns end-to-end clinical performance evaluation, IVDR/CE-IVD or FDA submissions, & customer SLA |
| **Business Continuity** | Optional third-party source-code escrow + 1-line fallback to open-source Broad GATK | Maintains disaster-recovery fallback to unmodified Broad `4.7.0.0` JAR |

---

## 5. OEM Commercial Licensing & Evaluation

- **30–60 Day Technical Evaluation:** Free air-gapped OEM evaluation key (`--network=none`) + direct founder engineering support for AWS Batch / Kubernetes / HealthOmics integration.
- **OEM / Enterprise Licensing:** From **`$45,000 / yr`** (20k–50k WGS/yr) or **Custom OEM Agreement** (flat annual site/platform license or high-volume per-genome tier, redistribution rights, source-code escrow, AWS Marketplace Private Offer / EDP eligible).
- **Contact:** `thomas@cladecompute.com` · [cladecompute.com/ruo-oem](https://cladecompute.com/ruo-oem)
