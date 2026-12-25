# Verbatim AWS Verification Evidence — `CladeCall v1.1.2` (GIAB HG002 · No-Alt GRCh38)

Unmodified, verbatim primary logs, host specs, parity JSONs, and live `nf-core/sarek 3.12.0` workflow traces captured on **2026-12-08** (`us-east-1`, AWS Account ID redacted to `<AWS_ACCOUNT_ID>`).

**Container Image:** `ghcr.io/cladecompute/cladecall:v1.1.2` (`sha256:99b410b38171a9af7c169b89ee9a28068398af56aaf77e94a54813b77a4d28b8`, multi-arch `linux/arm64` + `linux/amd64`)  
**Baseline Broad GATK:** `gatk-package-4.7.0.0-local.jar` (`SHA-256: 882e180707e0e6887885853fc486fa54098620fe9a80bdcdaaa655c7e3861365`)  
**Version Note:** `CladeCall v1.1.x` targets Broad GATK `4.7.0.0` (`v1.1.2` directly verified `0` diffs across Broad `4.6.0.0`, `4.6.2.0`, and `4.7.0.0` on `chr20:10M–20M` in [`arm64/parity_arm64_v112_vs_broad_{460,462,470}_chr20_10m.json`](arm64/)); `v1.0.x` remains available for Graviton4 / ARM64 labs pinned to `4.5.0.0` (`4.4.x` and older are outside the supported range).

---

## 1. AWS Graviton4 (`c8gd.16xlarge`, 64 vCPU ARM64) — [`arm64/`](arm64/)

### A. Full 2.92 Gb 30× GRCh38 WGS (`401` identical shards, `-ERC GVCF`)
- **`cladecall_v112_64c_core_sec_summary.json` & `cladecall_v112_64c_default_gvcf.log`:**
  - **Turnkey `FASTQ → GVCF` (`--network=none`, BQSR-free, excl. `111.51 s` ref index):** **`1,367.77 s` (`22.80 min`)** = **`$1.19` OD** (`$0.42` Spot @ 65% off).
  - **Drop-In `HaplotypeCaller -ERC GVCF` (401 shards, 64 cores):**
    - **Total busy CPU work (`sum_core_sec`):** **`23,016.6 s` (`6.393 busy core-hrs`, 70% node util)** vs. Stock Broad `4.7.0.0` **`187,914.19 s` (`52.20 packable core-hrs` = `$2.56` OD / `$0.90` Spot)** → **`8.16×` less busy CPU work**.
    - **64-vCPU node wall-clock & billed node cost:** **`515.14 s` (`8.59 min` = `9.16 rented node core-hrs` = `$0.45` OD / `$0.16` Spot at 65% off)** vs. Stock Broad `4.7.0.0` **`10,657.23 s` (`177.62 min`, `$9.28` OD, 28% node util, `1,600 MB/JVM`)** → **`20.69×` faster wall-clock**.
    - **Per-shard latency (Spot reliability):** `min 0.6 s`, `p50 72.6 s`, `p95 106.2 s`, **`max 294.6 s` (`4.91 min`)** vs. Stock Broad's **`10,541 s` (`2.93 hrs`)** (**`35.8×` shorter worst shard**).
- **`cladecall_v112_64c_logless_gvcf.log` & `parity_arm64_v112_gvcf_all32_full.json` (Full-Genome `LOGLESS_CACHING` Proof & All 32/32 Untruncated Diffs):**
  - `CladeCall v1.1.2 --pair-hmm-implementation LOGLESS_CACHING` (`401/401` shards, **`10,483.75 s` = `174.73 min`**, stock pure-Java speed — exact full-genome bit-identity and the `8.16×` CPU speedup are mutually exclusive) produced record-body SHA-256 **`ef341850ca5a2399ff31affa2f59d4d2875831fd66970469f0ba51990066327f`** — **exact `0 / 489,975,011` match** to archived unmodified Stock Broad `4.7.0.0` ([`evidence/hg002-v1.1.1/node-a-graviton4/parity_arm64_gvcf.json`](../hg002-v1.1.1/node-a-graviton4/parity_arm64_gvcf.json)).
  - Default NEON `f64` (`e64c6d3a…`) vs. `LOGLESS_CACHING` (`ef341850…`): **`489,974,979 / 489,975,011` (`99.9999935%`) byte-identical**, `structural_header_identical: true`, **`0` `GT`, `QUAL`, `GQ`, `AD`, or `ALT` diffs**. All **32 / 32 full untruncated differing lines** are archived inside `parity_arm64_v112_gvcf_all32_full.json`:
    - `28` `<NON_REF>` `PL`-only lines (max PL Δ `45`),
    - `1` `<NON_REF>` ref-block `DP`-only line,
    - `1` `<NON_REF>` ref-block `MIN_DP`-only line (`chr21:10673802`),
    - `2` adjacent `<NON_REF>` `0/0` ref-block lines (`chrX:44486055`–`44486066`) where a 1-ULP PL shift moved one reference-block `END=`/`POS` boundary by 2 bp (`info_diffs: 1`, `0` variant-line `INFO` diffs).
- **`arm64_v112_a6_timings.txt` (Full-Genome `-ERC NONE`):** `cladecall_v112_64c_full_none_default` completed all 401 shards in **`364.33 s` (`6.07 min`)**; record-level parity is evaluated on `-ERC GVCF` and regional `-ERC NONE` (`chr20:10M–20M`), while full-genome `-ERC NONE` (`4,947,502` vs. `4,947,547` stock records, `-45` records, archived in `evidence/hg002-v1.1.1/`) is evaluated at GIAB v4.2.1 / CMRG v1.00 truth-set level without a full-genome position-keyed record diff.

### B. Regional Parity (`chr20:10M–20M`, 4t vs. 4t, `-ERC GVCF` & `-ERC NONE`, `arm64_v112_timings.txt`)
- **`parity_arm64_v112_chr20_10m_gvcf.json`:** **`0 / 1,607,359` diffs** (`20.03 s` vs. `288.21 s` = **`14.39×`**; SHA-256 `fba73fbcbc23cc114cfe4e25fb9bcc20a9aa6916c9409f605d79132668cc3752`, **100% cross-arch identical to x86_64**).
- **`parity_arm64_v112_chr20_10m_none.json` & `_poskeyed.json`:** **`0 / 16,935` diffs** (`12.70 s` vs. `224.30 s` = **`17.66×`**; SHA-256 `3b7b973bbff7edd64cfd39648f493f0844fbb5fd1575841db7f4acf66af0e870`, **100% cross-arch identical to x86_64**).
- **`parity_arm64_v112_vs_broad_{460,462,470}_chr20_10m.json` (`arm64_r5_timings.txt`, no-alt HG002 BAM):** Direct `CladeCall v1.1.2` (`21.42 s`) verification against unmodified Broad **`4.6.0.0`**, **`4.6.2.0`**, AND **`4.7.0.0`**: **`0 / 1,701,444` diffs** across all three Broad releases (`body_identical: true`, `structural_header_identical: true`, SHA-256 `193c01f9fafb30185014edf0403498e017cb1b704ffdc4a76fa6f9f6789d99a6`).
- **`cladecall_v112_gatk_version.txt` & `cladecall_v112_selftest.txt`:** Confirms `GATK v4.7.0.0`, `HTSJDK Version: 5.0.0`, `Picard Version: 3.5.0`, `--network=none` offline Ed25519 self-test PASS.

---

## 2. AWS Intel Xeon Sapphire Rapids (`c7i.16xlarge`, 64 vCPU AVX-512, `libgomp1`) — [`x86_64/`](x86_64/)

Confirmed `IntelPairHmm - Using CPU-supported AVX-512 instructions` in `broad47_gkl_f64_4t.log` and `broad47_gkl_f32_default_4t.log`.

- **`parity_x86_v112_4t_fgkl_f64_vs_broad_f64.json`:** `CladeCall v1.1.2` default (`fgkl f64`, **`17.22 s`**) vs. Broad `4.7.0.0 --native-pair-hmm-use-double-precision` (**`128.85 s`**) = **`7.48×` faster**, **`0 / 1,607,359` diffs** (SHA-256 `fba73fbc…`, identical to ARM64).
- **`parity_x86_v112_4t_fgkl_f64_vs_broad_f32_default.json`:** `CladeCall v1.1.2` default (`fgkl f64`) vs. Broad `4.7.0.0` default x86 (`f32`, `126.98 s`): **`7 / 1,607,359` diffs** (all `7` are `nonref_pl_only`, `0` GT/QUAL/GQ/AD/ALT/INFO diffs, max PL Δ `45`).
- **`parity_x86_v112_4t_intel_f32_vs_broad_f32_default.json`:** `CladeCall v1.1.2 --java-options "-Dgatk.useIntelPairHmm=true"` (**`64.14 s`**) vs. Broad `4.7.0.0` default x86 (`f32`, `126.98 s`) = **`1.98×` faster**, **`0 / 1,607,359` diffs** (SHA-256 `a52b7e58f56ceaf94ff5355b6289467016d853b642134cc33217d63829bc527e`).
- **`parity_x86_v112_4t_none.json`:** `CladeCall v1.1.2 -ERC NONE` (**`11.24 s`**) vs. Broad `4.7.0.0` `f64` (**`86.95 s`**) = **`7.74×` faster**, **`0 / 16,935` diffs** (SHA-256 `3b7b973b…`, identical to ARM64).
- **`parity_x86_v112_full_chr20_{default,broad_nodlog10_vs_cladecall_default,both_nodlog10,intel_f64_nodlog10}_poskeyed.json` & `x86_chr20_poskeyed_timings.txt` (Full `chr20`, `64.44 Mb`, 64 vCPU, streaming position-keyed diff with GIAB v4.2.1 HC BED):**
  - **Speedup:** **`2.55×–2.88×` faster** (`145.53 s` default / `128.14 s` `nodlog10` / `129.60 s` Intel `f64` `nodlog10` vs. `370.39 s` / `369.64 s` Broad 16×4t GKL `f64`; earlier line-numbered run `2.49×–2.83×`).
  - **Genotype & ALT parity:** **`0` `GT` diffs and `0` `ALT` diffs across all `10,589,923` records** (`only_in_a.variant = 0`, `only_in_b.variant = 0`, `gt_diff_in_giab_hc = 0`).
  - **Exact root cause of every diff:** Default JIT has **`10,589,869 / 10,589,916` (`99.99956%`) byte-identical** shared keys (`47` shared diffs). Passing `-XX:+UnlockDiagnosticVMOptions -XX:DisableIntrinsic=_dlog10` removes **4** OpenJDK `_dlog10` JIT diffs (`47 → 43` shared diffs — identical across both `fgkl f64` and `-Dgatk.useIntelPairHmm=true --native-pair-hmm-use-double-precision`!). Of those `43` shared diffs and `+1` record count (`6` `only_in_a` + `7` `only_in_b` ref-block lines): **`11`** are test-harness `1–8 bp` shard-split ref-block boundary differences at `32.22M..60.42M` (`0` variants affected), **`21`** are pericentromeric `<NON_REF>` PL-only lines (max PL Δ `45`), and **`11`** lie inside one `68 bp` pericentromeric active region (`chr20:28,830,216–28,830,284`, `0` GT diffs) — **zero diffs anywhere else on `chr20` (`1–26.60M` and `31.06M–64.44M`)**. Accordingly, x86_64 strict `0`-diff parity is verified on **`chr20:10M–20M` only**, with **`0` GT / `0` ALT diffs verified across full `chr20`**.

---

## 3. Live End-to-End `nf-core/sarek 3.12.0` Integration Proof (`chr20:10M–20M`, 1 sample, `--network=none`) — [`nf-core-sarek-3.12.0/`](nf-core-sarek-3.12.0/)

- Executed on AWS `c7i.2xlarge` (Nextflow `26.10.7`, Docker) on a **10 Mb (`chr20:10M–20M`), single-sample HG002** slice using unmodified [`integrations/nextflow/nf-core-sarek.config`](../../integrations/nextflow/nf-core-sarek.config) with `-params-file sarek_params.json` (`--step variant_calling --tools haplotypecaller --joint_germline`). This proves drop-in `sarek 3.12.0` pipeline integration; its output was not compared against stock `sarek` output.
- **`sarek_3_12_0_run.log` & `sarek_3_12_0_nextflow.log`:** **`-[nf-core/sarek] Pipeline completed successfully-`** (`9 / 9` processes PASS in `1m 46s`).
- **`sarek_hc_command.run`, `sarek_hc_command.sh`, `sarek_hc_command.log`:** Confirms `GATK4_HAPLOTYPECALLER` ran inside `CladeCall v1.1.2` with `--network=none -e GATK_ACCEL_THREADS=2 -e GATK_ACCEL_SHARDS=4 -e GATK_ACCEL_HEAP=10g`, verified offline Ed25519 key, completed 4 shards in `51.94 s`, reported `GATK v4.7.0.0`, and fed cleanly through downstream `GATK4_GENOMICSDBIMPORT` and `GATK4_GENOTYPEGVCFS` (`sarek_output_files.txt`).

---

## 4. Live 1-Click AWS CloudFormation Trial Stack Proof (`v1.1.2`, `Mode=giab-chr20`, `--network=none`) — [`cfn-self-verify/`](cfn-self-verify/)

- Executed live via `aws cloudformation create-stack` using unmodified [`aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml`](../../aws/CLOUDFORMATION_SELF_VERIFY_GRAVITON4.yaml) on AWS Graviton4 `c8gd.16xlarge` Spot (`us-east-1`, `cladecall:v1.1.2` + offline Ed25519 eval `.lic`).
- **`verification_report.json`, `verification_report.md`, `verification_report.html`, `self_verify.log`:** **`PASS (0 RECORD-BODY DIFFS)`** across **`1,607,358`** GIAB HG002 `chr20:10M–20M` GVCF records (`structural_header_identical: true`, SHA-256 `d2e4201b7b6cab0c13fbb983b28150f406d7303fb59c3be30fa17cf415ad83c7`, **`19.79 s` vs. `283.06 s` = `14.3×`**), uploaded all 4 artifacts to S3, and auto-terminated EC2 in `~7 min` (`~$0.10` Spot).

---

## 5. Live 5-Sample Multi-Ancestry (4 Populations) + Whole-Exome (WES) Cohort Bridging Proof (`v1.1.2`, `--jobs 5`, `--network=none`) — [`multi-ancestry-wes/`](multi-ancestry-wes/)

- Executed live on **2026-12-11** on AWS Graviton4 `c8gd.16xlarge` Spot (`us-east-1`, 64 vCPU) using unmodified [`scripts/cohort_bridging_verify.sh`](../../scripts/cohort_bridging_verify.sh) (`--jobs 5 --threads 4 --erc GVCF --network=none`) across four distinct human populations (**European CEU `HG001`**, **Ashkenazi Jewish `HG002`**, **East Asian Han Chinese `HG005`**, **African YRI `NA18488`** 1000G NovaSeq 6000) plus **Whole-Exome Sequencing (`HG001_Garvan_WES`, full `chr20`)**.
- **`cohort_verification_report.{json,md,html}`:** **`PASS_GENOTYPE_EQUIVALENT`** — **`7,485,945` total GVCF records compared**, **`0` `GT`, `ALT`, `QUAL`, `GQ`, or `AD` diffs across all 5/5 samples**, **`14.90×` aggregate speedup** (`113.93 s` vs. `1,697.19 s` Broad 4.7.0.0):
  - `HG001_CEU_European` (`chr20:10M–20M`): `1,379,081` records — `21.50 s` vs. `311.75 s` (**`14.50×`**) — **PASS (`0` SHA-256 diffs**, `f1dce7880ea3c43d…`)
  - `HG002_Ashkenazi` (`chr20:10M–20M`): `1,630,420` records — `19.84 s` vs. `282.72 s` (**`14.25×`**) — **PASS (`0` SHA-256 diffs**, `42be57f499299619…`)
  - `HG005_HanChinese` (`chr20:10M–20M`): `2,032,754` records — `30.37 s` vs. `531.17 s` (**`17.49×`**) — **PASS (`0` SHA-256 diffs**, `38d7132cb900ece6…`)
  - `HG001_Garvan_WES` (`chr20` full exome): `663,622` records — `16.66 s` vs. `151.15 s` (**`9.07×`**) — **PASS (`0` SHA-256 diffs**, `602e81cfe6fe872d…`)
  - `NA18488_YRI_African` (`chr20:10M–20M`): `1,780,068` records — `25.56 s` vs. `420.40 s` (**`16.45×`**) — **`0` GT/ALT/QUAL/GQ/AD diffs** (`99.99989%` byte-identical; `2` `<NON_REF>` `PL`-only ARM64 NEON FMA lines at `chr20:15143945` & `15143961`, archived untruncated in `NA18488_YRI_African.diff_summary.json` & `.diff_lines.txt`).
- *(Upstream Broad ARM64 note: Broad 4.7.0.0's `GenomicsDBImport` ships an x86_64-only `libtiledbgenomicsdb.so`; on ARM64 Graviton4, use Broad's pure-Java `CombineGVCFs` + `GenotypeGVCFs` or run `GenomicsDBImport` on x86_64.)*

---

## 6. Live `280.6×` Clinical Panel (ACMG-25) & Full 24-Chromosome Human WES Cross-Arch Proof (`v1.1.2`, Graviton4 & Intel Xeon AVX-512) — [`panels-and-full-wes/`](panels-and-full-wes/)

- Executed live on **2026-12-25** on identical 64-vCPU Spot nodes (`c8gd.16xlarge` Graviton4 ARM64 and `c7i.16xlarge` Intel Xeon Platinum 8488C AVX-512, with confirmed `IntelPairHmm` + `IntelSmithWaterman` AVX-512 in Stock Broad `4.7.0.0` x86_64 logs, `--network=none`).
- **`280.6×` 25-Gene ACMG Clinical Diagnostic Panel (`485` merged targets, `211,841 bp`, `1,120` GVCF records):**
  - **Single-traversal (`4t` vs `4t`):** **`4.56 s`** vs `34.54 s` on Graviton4 (**`7.57×`**) and **`4.63 s`** vs `20.02 s` Broad f64 (**`4.32×`**) / `19.78 s` Broad default f32 (**`4.27×`**) on Intel Xeon — **100.000% bit-identical (`0 / 1,120` diffs)** to Broad `4.7.0.0` f64 AND **100% cross-arch identical SHA-256 (`037fc3e44f475e4e…`)** (`0` GT/ALT/QUAL/GQ/AD diffs vs Broad default f32, `1` `<NON_REF>` PL Δ=1).
  - **`--parallel-shards 16`:** **`2.98 s`** on Graviton4 (**`11.59×`**) and **`3.33 s`** on Intel Xeon (**`6.01×`**) — **100% cross-arch identical SHA-256 (`bf009b6c2a070f40…`)**, **`0` GT/ALT/QUAL/GQ/AD diffs** (`3` `<NON_REF>` `END=` shard-boundary ref-block splits).
- **Full 24-Chromosome Human WES (`chr1–chr22, chrX, chrY`, Garvan `HG001`, `72.28 Mb` padded RefSeq CDS, `7,674,378` Stock Broad GVCF records):**
  - **Stage 1 FASTQ → markdup BAM:** `50.23 s` (Graviton4 NVMe) / `160.42 s` (Xeon gp3).
  - **Calling (`CladeCall --parallel-shards 64` vs Stock Broad `16×4t` per-chr):** **`17.33 s`** vs `359.07 s` (**`20.72×`**) on Graviton4 (`15.23 s` `-ERC NONE`; **`67.56 s` E2E FASTQ → GVCF**) and **`21.39 s`** vs `147.77 s` (**`6.91×`**) on Intel Xeon AVX-512 (`17.11 s` `-ERC NONE`).
  - **Cross-Arch Determinism & Scatter-Granularity Note:** CladeCall produced **100.000000% cross-arch identical SHA-256 (`8d0bf5b86b8f9991…`)** across all `7,674,439` WES records between ARM64 and x86_64. Comparing `64`-shard CladeCall directly against `24`-chromosome Stock Broad shows expected scatter-granularity differences (`567` shared lines / `204` AD·GQ·QUAL / `7` stock-only variants) driven by GATK's `--max-reads-per-alignment-start 50` `PositionalDownsampler` RNG reset across high-depth (`>100×–550×`) exons plus `v1.1.2` mid-exon BED splitting (see [`panels-and-full-wes/README.md`](panels-and-full-wes/README.md) for strict `0`-diff bridging CLI flags).
