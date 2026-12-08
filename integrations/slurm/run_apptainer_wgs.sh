#!/usr/bin/env bash
#SBATCH --job-name=gatk-accel-wgs
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --mem=96G
#SBATCH --time=02:00:00
#SBATCH --output=gatk-accel-%j.log

# Hospital / Academic HPC Air-Gapped Slurm + Apptainer (.sif) Template
# Convert OCI image once on a staging node:
#   apptainer pull cladecall_v1.1.1.sif docker://ghcr.io/cladecompute/cladecall:v1.1.1

set -euo pipefail

SIF="${SIF:-/shared/containers/cladecall_v1.1.1.sif}"
LICENSE_FILE="${LICENSE_FILE:-/etc/gatk-accel/site.lic}"
DATA_DIR="${DATA_DIR:-/scratch/clinical_wgs}"
REF="${REF:-/data/GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta}"
INTERVALS="${INTERVALS:-/data/wgs_calling_regions.no_alt.interval_list}"
SAMPLE="${SAMPLE:-HG002}"
R1="${R1:-/data/${SAMPLE}_R1.fastq.gz}"
R2="${R2:-/data/${SAMPLE}_R2.fastq.gz}"
OUT_GVCF="${OUT_GVCF:-/data/out/${SAMPLE}.g.vcf.gz}"

# 1. Verify air-gapped offline license & native engine before starting cohort run
apptainer exec --containall --net --network none \
  -B "${LICENSE_FILE}:/etc/gatk-accel/license.key:ro" \
  "${SIF}" gatk-accel --self-test

# 2. Run turnkey FASTQ -> BWA-MEM-exact BAM -> GATK-4.7.0.0-compatible GVCF + .tbi
apptainer exec --containall --net --network none \
  -B "${DATA_DIR}:/data" \
  -B "${LICENSE_FILE}:/etc/gatk-accel/license.key:ro" \
  --env GATK_ACCEL_HEAP=32g \
  --env GATK_ACCEL_THREADS="${SLURM_CPUS_PER_TASK:-64}" \
  "${SIF}" gatk-accel germline-wgs \
    -R "${REF}" \
    -1 "${R1}" \
    -2 "${R2}" \
    --sample-name "${SAMPLE}" \
    --aligner bwa-mem3 \
    --dup-mode picard-exact \
    --intervals "${INTERVALS}" \
    --threads "${SLURM_CPUS_PER_TASK:-64}" \
    --shards 256 \
    --erc GVCF \
    -O "${OUT_GVCF}"
