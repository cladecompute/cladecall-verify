# CladeCall Multi-Sample Cohort Bridging Verification Report

- **Laboratory / Organization:** Clade Compute Multi-Ancestry & WES Reference Cohort
- **Regulatory Framework:** ISO 15189:2022 / EU IVDR Art. 5(5) + CLIA/CAP
- **Container Image:** `ghcr.io/cladecompute/cladecall:v1.1.2`
- **Reference:** `GRCh38_no_alt.fa`
- **Generated (UTC):** `2026-12-11T20:56:15Z`
- **Cohort Verdict:** **PASS_GENOTYPE_EQUIVALENT** (4/5 SHA-256 identical; 5/5 with 0 GT/ALT/QUAL/GQ/AD diffs across 7,485,945 records; 2 total diff lines; 14.90x aggregate speedup)

> Upload `cohort_verification_report.json` locally into https://cladecompute.com/verify (100% browser-side, zero PHI upload) to customize SOP IDs and export a signed QMS PDF.

| Sample | Mode | Intervals | Records | Broad (s) | CladeCall (s) | Speedup | Body SHA-256 (16c) | Status |
|---|---|---|---:|---:|---:|---:|---|---|
| `HG001_CEU_European` | `GVCF` | `chr20:10000001-20000000` | 1,379,081 | 311.75 | 21.50 | 14.50x | `f1dce7880ea3c43d...` | **PASS (0 diffs)** |
| `HG002_Ashkenazi` | `GVCF` | `chr20:10000001-20000000` | 1,630,420 | 282.72 | 19.84 | 14.25x | `42be57f499299619...` | **PASS (0 diffs)** |
| `HG005_HanChinese` | `GVCF` | `chr20:10000001-20000000` | 2,032,754 | 531.17 | 30.37 | 17.49x | `38d7132cb900ece6...` | **PASS (0 diffs)** |
| `NA18488_YRI_African` | `GVCF` | `chr20:10000001-20000000` | 1,780,068 | 420.40 | 25.56 | 16.45x | `5e2f6d6b66ed9e8d...` | **0 GT diffs (2 non-GT, 2 PL-only)** |
| `HG001_Garvan_WES` | `GVCF` | `chr20` | 663,622 | 151.15 | 16.66 | 9.07x | `602e81cfe6fe872d...` | **PASS (0 diffs)** |
