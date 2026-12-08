#!/usr/bin/env bash -C -e -u -o pipefail
gatk --java-options "-Xmx9830M -XX:-UsePerfData" \
    HaplotypeCaller \
    --input hg002_chr20_10m.bam \
    --output HG002.haplotypecaller.g.vcf.gz \
    --reference GRCh38_no_alt.fasta \
    --native-pair-hmm-threads 2 \
     \
    --intervals chr20_10000001-20000000.bed \
     \
     \
    --tmp-dir . \
    -ERC GVCF --pcr-indel-model CONSERVATIVE

# capture process environment
set +u
set +e
cd "$NXF_TASK_WORKDIR"

nxf_eval_cmd() {
    {
        IFS=$'\n' read -r -d '' "${1}";
        IFS=$'\n' read -r -d '' "${2}";
        (IFS=$'\n' read -r -d '' _ERRNO_; return ${_ERRNO_});
    } < <((printf '\0%s\0%d\0' "$(((({ shift 2; "${@}"; echo "${?}" 1>&3-; } | tr -d '\0' 1>&4-) 4>&2- 2>&1- | tr -d '\0' 1>&4-) 3>&1- | exit "$(cat)") 4>&1-)" "${?}" 1>&2) 2>&1)
}

echo '' > .command.env
#
nxf_eval_cmd STDOUT STDERR bash -c "gatk --version | sed -n '/GATK.*v/s/.*v//p'"
status=$?
if [ $status -eq 0 ]; then
  echo nxf_out_eval_3_2="$STDOUT" >> .command.env
  echo /nxf_out_eval_3_2/=exit:0 >> .command.env
else
  echo nxf_out_eval_3_2="$STDERR" >> .command.env
  echo /nxf_out_eval_3_2/=exit:$status >> .command.env
fi
