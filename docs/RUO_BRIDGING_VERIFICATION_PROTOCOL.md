# RUO Bridging Verification Protocol Template (ISO 15189 / EU IVDR Art. 5(5) / CLIA-CAP)

**Document Type:** Laboratory QMS Change-Control & Software Bridging Protocol Template  
**Subject Software:** `CladeCall v1.1.2` (`ghcr.io/cladecompute/cladecall:v1.1.2`, RUO / bioinformatics compute engine)  
**Baseline Reference:** Unmodified Broad Institute GATK `4.7.0.0` (or lab-pinned `4.6.0.0` / `4.6.2.0`)  
**Regulatory Scope:** Supports laboratory-directed bridging verification under **CLIA `42 CFR §493.1253`**, **AMP/CAP (Roy et al., *J Mol Diagn* 2018, Rec. 4, 14 & 17)**, **ISO 15189:2022 §7.3**, and **EU IVDR (2017/746, Art. 5(5) Health Institution Exemption)**.

> **Important Notice:** CladeCall is supplied as a **Research Use Only (RUO)** bioinformatics compute engine — not as a standalone CE-IVD / IVDR or FDA-cleared medical device. Vendor equivalence data does not replace laboratory-directed verification. Final bridging scope and clinical release rest solely with the Laboratory Director.

---

## 1. Purpose & Change-Control Scope

This protocol provides a reproducible, air-gapped procedure for an accredited clinical laboratory to verify that replacing stock Broad GATK `HaplotypeCaller` with `CladeCall v1.1.2` preserves clinically equivalent genotype calls on the laboratory's own validated BAMs, reference genome, and interval lists — without introducing an independent variant-calling algorithm.

- **In Scope:** Drop-in Stage 3 germline short-variant calling (`gatk HaplotypeCaller`, `-ERC GVCF` or `-ERC NONE`) on existing lab-validated BAM/CRAM inputs.
- **Out of Scope (Requires Full Assay Validation):** Adopting CladeCall's optional Stage 1 BQSR-free aligner (`bwa-mem3 + dupblaster + mako`), or non-GATK variant classes (`SMN1/SMN2`, `CYP2D6`, repeat expansions, structural variants, somatic `FLT3-ITD`).

---

## 2. Recommended Bridging Sample Cohort (10–30 Samples)

Select a representative cohort reflecting the laboratory's routine clinical assay:

| Category | Suggested Count | Purpose |
|---|---:|---|
| **NIST GIAB Reference Materials** (`HG001`, `HG002`, `HG005`) | 2–3 | Public truth-set reproducibility (`hap.py` / `vcfeval` SNV & INDEL F1 parity) |
| **Routine Positive Clinical Specimens** (anonymized lab BAMs) | 8–20 | Confirmed pathogenic SNVs, indels (`1–50 bp`), homopolymer regions, and clinically reportable genes |
| **Negative / Edge-Case Specimens** (high/low depth, repeat runs) | 2–5 | Run-to-run determinism (`SHA-256` repeatability across identical inputs) and low-coverage stability |

---

## 3. Pre-Defined Acceptance Criteria (Template — Customize Per Lab SOP)

| Metric | Target Acceptance Criterion | Evidence Source |
|---|---|---|
| **Air-Gap & Container Integrity** | `--network=none` self-test PASS; pinned OCI digest verified; zero GPLv3 `bwa` binary | `self_verify_suite.sh` step `[1/5]` |
| **Structural VCF/GVCF Headers** | 100% identical `#CHROM`, `##INFO`, `##FORMAT`, `##contig` definitions | `cohort_verification_report.json` |
| **Genotype (`GT`) & Allele (`ALT`) Concordance** | **100.0% (`0` GT diffs, `0` ALT diffs)** across all reportable variants & clinical regions | Position-keyed comparison |
| **Record-Body Parity (`chr20` / panels / WES)** | `0` diffs on regional slices (`100%` SHA-256 match vs. Broad `f64`) | `cohort_verification_report.json` |
| **Full-WGS Tolerance (ARM64 NEON FMA)** | `≥99.9999%` byte-identical; `0` GT/QUAL/GQ/AD/ALT diffs (rare `<NON_REF>` PL 1-ULP FMA lines documented & reviewed; or `--pair-hmm-implementation LOGLESS_CACHING` for `0` diffs at stock speed) | Full-WGS diff audit log |
| **Run-to-Run Determinism** | `100%` bit-identical SHA-256 across 2 repeated runs on identical input BAM | Repeatability run log |

---

## 4. Step-by-Step Air-Gapped Execution

### Option A — Local HPC / VPC Multi-Sample Cohort Runner (Recommended)
1. Copy `scripts/samples.example.tsv` to `samples.tsv` and populate your lab's 10–30 validation BAM paths.
2. Validate the manifest with `--dry-run`:
   ```bash
   ./scripts/cohort_bridging_verify.sh --manifest ./samples.tsv --dry-run
   ```
3. Execute the full air-gapped side-by-side bridging run (`--network=none`, zero PHI egress):
   ```bash
   ./scripts/cohort_bridging_verify.sh \
     --manifest ./samples.tsv \
     --lab-name "Your Clinical Genomics Laboratory" \
     --framework "ISO 15189:2022 / EU IVDR Art. 5(5)" \
     --image ghcr.io/cladecompute/cladecall:v1.1.2 \
     --stock-jar /opt/broad/gatk-package-4.7.0.0-local.jar \
     --license /etc/gatk-accel/eval.lic \
     --reference /data/reference.fasta \
     --intervals /data/clinical_regions.interval_list \
     --erc GVCF --threads 4 \
     --out-dir ./cohort_bridging_dossier
   ```
4. Inspect `cohort_verification_report.html` or upload `cohort_verification_report.json` locally into **[cladecompute.com/verify](https://cladecompute.com/verify)** (100% browser-side, zero network upload) to generate a formatted QMS PDF with SOP numbers and signature blocks.

### Option B — 1-Click Ephemeral AWS Graviton4 Smoke Verification (~7 min, ~$0.10 Spot)
Launch `aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml` inside your VPC (`Mode=giab-chr20` or `Mode=custom-bam`) to verify Broad `4.7.0.0` vs. `CladeCall v1.1.2` before scheduling the full cohort.

---

## 5. Deviation Handling & Rollback Plan

- **Any unexpected `GT`, `ALT`, `QUAL`, or reportable variant discrepancy:** Halt clinical deployment, inspect the archived diff lines, and verify Broad flags (on x86_64, note Broad's default `f32` PairHMM vs. `f64`; pass `-Dgatk.useIntelPairHmm=true` if strict x86 `f32` match is required).
- **Zero-Lock-In Rollback:** Reverting a single container tag in `nf-core/sarek`, Broad WDL, or Slurm restores unmodified Broad Institute GATK `4.7.0.0` immediately with zero schema or file-format migration.

---

## 6. QMS Approval & Sign-Off Block

| Role | Printed Name & Credentials | Signature | Date (YYYY-MM-DD) |
|---|---|---|---|
| **Bioinformatics Lead** | | | |
| **Quality Assurance (QA)** | | | |
| **Laboratory Director** | | | |
