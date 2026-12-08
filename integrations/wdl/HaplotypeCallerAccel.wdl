version 1.0

# Drop-in Broad Terra / Cromwell / MiniWDL task for accelerated Broad GATK 4.7.0.0 HaplotypeCaller.
# Replaces 50-64 scattered WDL JVMs (~200 GB RAM) with ONE multi-shard JVM (~8.53 min, $0.45 OD / ~$0.12 Spot on Graviton4).

task HaplotypeCallerAccel {
  input {
    File input_bam
    File input_bam_index
    File ref_fasta
    File ref_fasta_index
    File ref_dict
    File calling_interval_list
    String output_filename
    File license_key_file
    String erc_mode = "GVCF"
    Int parallel_shards = 256
    Int cpu = 64
    Int memory_gb = 64
    Int disk_gb = 200
    String docker_image = "ghcr.io/cladecompute/cladecall:v1.1.1"
  }

  command <<<
    set -euo pipefail
    export GATK_ACCEL_LICENSE_FILE="~{license_key_file}"
    export GATK_ACCEL_THREADS=~{cpu}
    export GATK_ACCEL_HEAP=32g

    gatk-accel HaplotypeCaller \
      -R "~{ref_fasta}" \
      -I "~{input_bam}" \
      -L "~{calling_interval_list}" \
      -ERC "~{erc_mode}" \
      --parallel-shards ~{parallel_shards} \
      -O "~{output_filename}"
  >>>

  output {
    File output_vcf = "~{output_filename}"
    File output_vcf_index = "~{output_filename}.tbi"
  }

  runtime {
    docker: docker_image
    cpu: cpu
    memory: "${memory_gb} GiB"
    disks: "local-disk ${disk_gb} SSD"
    preemptible: 3
  }
}
