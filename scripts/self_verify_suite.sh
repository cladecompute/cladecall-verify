#!/usr/bin/env bash
# =============================================================================
# CladeCall — Customer Self-Verification Suite (Auditable, Zero-Trust)
#
# Runs UNMODIFIED upstream Broad Institute GATK 4.7.0.0 side-by-side against
# CladeCall (under --network=none), computes exact 64-character SHA-256
# digests of uncompressed VCF/GVCF record bodies (excluding only '#' headers),
# asserts 0 differences across every record, and outputs:
#   1. verification_report.json  (compatible with /verify QMS PDF generator)
#   2. verification_report.md    (Markdown CAP/CLIA audit log)
#   3. verification_report.html  (standalone printable QMS report w/ sign-off)
#
# Note: On chr20:10M-20M (-ERC GVCF), CladeCall matches unmodified Broad GATK
# 4.6.0.0, 4.6.2.0, and 4.7.0.0 (on x86_64, Broad is run with
# --native-pair-hmm-use-double-precision to match CladeCall's f64 default). Use
# --stock-jar to verify directly against any pinned Broad 4.6.x or 4.7.0.0 JAR.
#
# Modes:
#   A) Public GIAB HG002 self-verify (downloads Broad GATK 4.7.0.0 from GitHub
#      + streams GIAB HG002 chr20 from public AWS Open Data, ~5-10 min):
#        ./scripts/self_verify_suite.sh \
#          --giab-chr20 \
#          --lab-name "Your Clinical Lab" \
#          --image ghcr.io/cladecompute/cladecall:v1.1.2 \
#          --license /etc/gatk-accel/eval.lic \
#          --out-dir ./verification_dossier
#
#   B) Air-gapped customer BAM verification (--network=none, zero PHI egress):
#        ./scripts/self_verify_suite.sh \
#          --lab-name "Your Clinical Lab" \
#          --image ghcr.io/cladecompute/cladecall:v1.1.2 \
#          --stock-jar /opt/broad/gatk-package-4.7.0.0-local.jar \
#          --license /etc/gatk-accel/eval.lic \
#          --reference /data/GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta \
#          --bam /data/clinical_val_01.bam \
#          --intervals chr20 --erc GVCF \
#          --out-dir ./verification_dossier
# =============================================================================
set -euo pipefail

LAB_NAME="Clinical Genomics Verification Lab"
IMAGE="${GATK_ACCEL_IMAGE:-ghcr.io/cladecompute/cladecall:v1.1.2}"
LICENSE_FILE="${GATK_ACCEL_LICENSE_FILE:-}"
STOCK_JAR=""
REFERENCE=""
BAMS=()
INTERVALS=""
ERC_MODE="GVCF"
THREADS="${GATK_ACCEL_THREADS:-4}"
OUT_DIR="./verification_dossier"
GIAB_MODE=0
GIAB_REGION="chr20:10000001-20000000"
EXTRA_ARGS=()

usage() {
  sed -n '2,36p' "$0"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --lab-name)    LAB_NAME="$2"; shift 2 ;;
    --image)       IMAGE="$2"; shift 2 ;;
    --license)     LICENSE_FILE="$2"; shift 2 ;;
    --stock-jar)   STOCK_JAR="$2"; shift 2 ;;
    --reference)   REFERENCE="$2"; shift 2 ;;
    --bam)         BAMS+=("$2"); shift 2 ;;
    --intervals)   INTERVALS="$2"; shift 2 ;;
    --erc)         ERC_MODE="$2"; shift 2 ;;
    --threads)     THREADS="$2"; shift 2 ;;
    --out-dir)     OUT_DIR="$2"; shift 2 ;;
    --giab-chr20)  GIAB_MODE=1; shift ;;
    --giab-full-chr20) GIAB_MODE=1; GIAB_REGION="chr20"; shift ;;
    --extra-arg)   EXTRA_ARGS+=("$2"); shift 2 ;;
    -h|--help)     usage ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage ;;
  esac
done

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
WORK_DIR="$OUT_DIR/_work"
mkdir -p "$WORK_DIR"

echo "=============================================================================="
echo " CladeCall Customer Self-Verification Suite"
echo " Lab       : $LAB_NAME"
echo " Image     : $IMAGE"
echo " Output    : $OUT_DIR"
echo " Mode      : $([[ $GIAB_MODE -eq 1 ]] && echo "Public GIAB HG002 ($GIAB_REGION)" || echo "Customer BAM(s) (${#BAMS[@]})")"
echo "=============================================================================="

# 1. Verify air-gapped self-test inside container first
DOCKER_LIC_ARGS=()
if [[ -n "$LICENSE_FILE" ]]; then
  LIC_ABS="$(cd "$(dirname "$LICENSE_FILE")" && pwd)/$(basename "$LICENSE_FILE")"
  DOCKER_LIC_ARGS=(-v "$LIC_ABS:/etc/gatk-accel/eval.lic:ro" -e "GATK_ACCEL_LICENSE_FILE=/etc/gatk-accel/eval.lic")
fi

echo "[1/5] Running air-gapped container self-test & license hygiene check (--network=none)..."
docker run --rm --network=none "${DOCKER_LIC_ARGS[@]}" "$IMAGE" gatk-accel --self-test
docker run --rm --network=none "$IMAGE" bash -euo pipefail -c '
  if command -v bwa >/dev/null 2>&1; then
    echo "FAIL: GPLv3 bwa binary unexpectedly present in PATH" >&2
    exit 1
  fi
  test -s /opt/gatk-accel/THIRD_PARTY_LICENSES.txt
  echo "  PASS: --network=none isolated, zero GPLv3 bwa binary, THIRD_PARTY_LICENSES.txt verified."
'

# 2. Obtain official unmodified Broad Institute GATK 4.7.0.0 JAR if not provided
if [[ -z "$STOCK_JAR" ]]; then
  STOCK_DIR="$WORK_DIR/broad-gatk-4.7.0.0"
  STOCK_JAR="$STOCK_DIR/gatk-4.7.0.0/gatk-package-4.7.0.0-local.jar"
  if [[ ! -f "$STOCK_JAR" ]]; then
    echo "[2/5] Downloading unmodified Broad GATK 4.7.0.0 from official GitHub Release..."
    mkdir -p "$STOCK_DIR"
    curl -sSfL "https://github.com/broadinstitute/gatk/releases/download/4.7.0.0/gatk-4.7.0.0.zip" \
      -o "$STOCK_DIR/gatk-4.7.0.0.zip"
    unzip -qo "$STOCK_DIR/gatk-4.7.0.0.zip" -d "$STOCK_DIR"
    rm -f "$STOCK_DIR/gatk-4.7.0.0.zip"
  fi
else
  STOCK_JAR="$(cd "$(dirname "$STOCK_JAR")" && pwd)/$(basename "$STOCK_JAR")"
fi
STOCK_JAR_SHA="$(sha256sum "$STOCK_JAR" | awk '{print $1}')"
echo "      Unmodified Broad GATK JAR SHA-256: $STOCK_JAR_SHA"

# 3. Prepare public GIAB HG002 slice if --giab-chr20 requested
if [[ $GIAB_MODE -eq 1 ]]; then
  echo "[3/5] Fetching public GIAB HG002 30x GRCh38 ($GIAB_REGION) from AWS Open Data..."
  DATA_DIR="$WORK_DIR/giab_data"
  mkdir -p "$DATA_DIR"
  REFERENCE="$DATA_DIR/GRCh38_no_alt.fa"
  BAM30="$DATA_DIR/HG002.GRCh38.30x.${GIAB_REGION//:/_}.bam"

  if [[ ! -f "$REFERENCE" ]]; then
    curl -sSfL "https://giab.s3.amazonaws.com/release/references/GRCh38/GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta.gz" \
      | gzip -dc > "$REFERENCE"
  fi
  if [[ ! -f "${REFERENCE}.fai" ]]; then
    docker run --rm --network=none -v "$DATA_DIR:/data" "$IMAGE" \
      samtools faidx /data/GRCh38_no_alt.fa
  fi
  if [[ ! -f "${REFERENCE%.fa}.dict" ]]; then
    docker run --rm --network=none -v "$DATA_DIR:/data" -v "$STOCK_JAR:/opt/broad.jar:ro" "$IMAGE" \
      java -Xmx4g -jar /opt/broad.jar CreateSequenceDictionary \
        -R /data/GRCh38_no_alt.fa -O /data/GRCh38_no_alt.dict
  fi
  if [[ ! -f "$BAM30" ]]; then
    # Stream ONLY the target chr20 slice directly over HTTPS range requests and downsample 60x -> 30x
    GIAB_BAM_URL="https://giab.s3.amazonaws.com/data/AshkenazimTrio/HG002_NA24385_son/NIST_HiSeq_HG002_Homogeneity-10953946/NHGRI_Illumina300X_AJtrio_novoalign_bams/HG002.GRCh38.60x.1.bam"
    docker run --rm -v "$DATA_DIR:/data" "$IMAGE" \
      bash -euo pipefail -c "
        samtools view -@ $THREADS -s 42.5 -u '$GIAB_BAM_URL' '$GIAB_REGION' \
          | samtools addreplacerg -@ $THREADS -r \$'@RG\tID:HG002\tSM:HG002\tPL:ILLUMINA' -o '/data/$(basename "$BAM30")' -
        samtools index -@ $THREADS '/data/$(basename "$BAM30")'
      "
  fi
  BAMS=("$BAM30")
  INTERVALS="$GIAB_REGION"
else
  echo "[3/5] Validating customer-provided reference and ${#BAMS[@]} BAM(s)..."
  [[ -n "$REFERENCE" && -f "$REFERENCE" ]] || { echo "ERROR: --reference is required and must exist" >&2; exit 1; }
  [[ "${#BAMS[@]}" -gt 0 ]] || { echo "ERROR: at least one --bam is required (or pass --giab-chr20)" >&2; exit 1; }
  REFERENCE="$(cd "$(dirname "$REFERENCE")" && pwd)/$(basename "$REFERENCE")"
fi

REF_DIR="$(dirname "$REFERENCE")"
REF_BASE="$(basename "$REFERENCE")"
IMAGE_DIGEST="$(docker image inspect --format='{{index .RepoDigests 0}}' "$IMAGE" 2>/dev/null || docker image inspect --format='{{.Id}}' "$IMAGE")"

# 4. Run head-to-head unmodified Broad GATK 4.7.0.0 vs CladeCall (--network=none)
echo "[4/5] Running head-to-head Broad GATK 4.7.0.0 vs CladeCall (--network=none)..."
RESULTS_TSV="$WORK_DIR/results.tsv"
printf "sample\tbam\terc\tintervals\tstock_records\taccel_records\tstock_sha256\taccel_sha256\tidentical\tdiff_lines\tgt_alt_qual_gq_ad_diffs\tpl_only_diffs\tstock_sec\taccel_sec\tspeedup\n" > "$RESULTS_TSV"

ALL_PASSED=1
for BAM_IN in "${BAMS[@]}"; do
  BAM_ABS="$(cd "$(dirname "$BAM_IN")" && pwd)/$(basename "$BAM_IN")"
  BAM_DIR="$(dirname "$BAM_ABS")"
  BAM_BASE="$(basename "$BAM_ABS")"
  SAMPLE_ID="${BAM_BASE%.bam}"
  EXT=$([[ "$ERC_MODE" == "GVCF" ]] && echo "g.vcf.gz" || echo "vcf.gz")

  STOCK_OUT="$OUT_DIR/${SAMPLE_ID}.stock.${EXT}"
  ACCEL_OUT="$OUT_DIR/${SAMPLE_ID}.accel.${EXT}"

  COMMON_FLAGS=(-R "/ref/$REF_BASE" -I "/bam/$BAM_BASE" -ERC "$ERC_MODE")
  if [[ -n "$INTERVALS" ]]; then
    COMMON_FLAGS+=(-L "$INTERVALS")
  fi
  if [[ "${#EXTRA_ARGS[@]}" -gt 0 ]]; then
    COMMON_FLAGS+=("${EXTRA_ARGS[@]}")
  fi

  STOCK_EXTRA_FLAGS=()
  if [[ "$(uname -m)" == "x86_64" && " ${COMMON_FLAGS[*]} " != *" --native-pair-hmm-use-double-precision "* ]]; then
    echo "  -> x86_64 host detected: passing --native-pair-hmm-use-double-precision to Stock Broad for exact IEEE-754 f64 parity with CladeCall"
    STOCK_EXTRA_FLAGS+=(--native-pair-hmm-use-double-precision)
  fi

  echo "  -> Running UNMODIFIED Broad GATK 4.7.0.0 on $SAMPLE_ID (-ERC $ERC_MODE)..."
  T0=$(python3 -c 'import time; print(time.monotonic())')
  docker run --rm --network=none \
    -v "$REF_DIR:/ref:ro" \
    -v "$BAM_DIR:/bam:ro" \
    -v "$OUT_DIR:/out" \
    -v "$STOCK_JAR:/opt/broad-stock.jar:ro" \
    "$IMAGE" \
    java -Xmx8g -jar /opt/broad-stock.jar HaplotypeCaller \
      "${COMMON_FLAGS[@]}" "${STOCK_EXTRA_FLAGS[@]}" --native-pair-hmm-threads "$THREADS" -O "/out/$(basename "$STOCK_OUT")" \
    >"$WORK_DIR/${SAMPLE_ID}.stock.log" 2>&1
  T1=$(python3 -c 'import time; print(time.monotonic())')
  STOCK_SEC=$(python3 -c "print(f'{$T1 - $T0:.2f}')")

  echo "  -> Running CladeCall on $SAMPLE_ID (-ERC $ERC_MODE, --network=none)..."
  T2=$(python3 -c 'import time; print(time.monotonic())')
  docker run --rm --network=none \
    "${DOCKER_LIC_ARGS[@]}" \
    -v "$REF_DIR:/ref:ro" \
    -v "$BAM_DIR:/bam:ro" \
    -v "$OUT_DIR:/out" \
    -e "GATK_ACCEL_HEAP=8g" \
    -e "GATK_ACCEL_THREADS=$THREADS" \
    "$IMAGE" \
    gatk-accel HaplotypeCaller \
      "${COMMON_FLAGS[@]}" -O "/out/$(basename "$ACCEL_OUT")" \
    >"$WORK_DIR/${SAMPLE_ID}.accel.log" 2>&1
  T3=$(python3 -c 'import time; print(time.monotonic())')
  ACCEL_SEC=$(python3 -c "print(f'{$T3 - $T2:.2f}')")

  # Compute strict uncompressed record-body SHA-256 (excluding only '#' header lines)
  read -r S_SHA S_RECS < <(python3 - "$STOCK_OUT" <<'PY'
import gzip, hashlib, sys
h, n = hashlib.sha256(), 0
with gzip.open(sys.argv[1], "rt", encoding="utf-8") as f:
    for line in f:
        if line.startswith("#"): continue
        h.update(line.encode("utf-8"))
        n += 1
print(h.hexdigest(), n)
PY
)
  read -r A_SHA A_RECS < <(python3 - "$ACCEL_OUT" <<'PY'
import gzip, hashlib, sys
h, n = hashlib.sha256(), 0
with gzip.open(sys.argv[1], "rt", encoding="utf-8") as f:
    for line in f:
        if line.startswith("#"): continue
        h.update(line.encode("utf-8"))
        n += 1
print(h.hexdigest(), n)
PY
)
  # Verify structural VCF '#' header parity (excluding volatile CLI/date/path metadata lines)
  HEADER_OK=$(python3 - "$STOCK_OUT" "$ACCEL_OUT" <<'PY'
import gzip, re, sys
vol = re.compile(r"^##(GATKCommandLine|fileDate|source|reference=)")
def hdrs(p):
    out = []
    with gzip.open(p, "rt", encoding="utf-8") as f:
        for line in f:
            if not line.startswith("#"): break
            s = line.rstrip("\r\n")
            if not vol.match(s):
                out.append(s)
    return out
print("true" if hdrs(sys.argv[1]) == hdrs(sys.argv[2]) else "false")
PY
)
  SPEEDUP=$(python3 -c "print(f'{float($STOCK_SEC)/max(float($ACCEL_SEC),0.01):.2f}')")
  IDENTICAL="false"
  DIFF_LINES=0
  GT_DIFFS=0
  PL_ONLY_DIFFS=0
  if [[ "$S_SHA" == "$A_SHA" && "$S_RECS" == "$A_RECS" && "$HEADER_OK" == "true" ]]; then
    IDENTICAL="true"
    echo "  PASS: 0 SHA-256 RECORD DIFFS (records=$A_RECS, structural headers identical) | stock=${STOCK_SEC}s | accel=${ACCEL_SEC}s (${SPEEDUP}x)"
    echo "        SHA-256: $A_SHA"
  else
    ALL_PASSED=0
    read -r DIFF_LINES GT_DIFFS PL_ONLY_DIFFS < <(python3 - "$STOCK_OUT" "$ACCEL_OUT" "$OUT_DIR/${SAMPLE_ID}.diff_lines.txt" "$OUT_DIR/${SAMPLE_ID}.diff_summary.json" <<'PY'
import gzip, json, sys
s_path, a_path, txt_path, json_path = sys.argv[1:5]

def iter_recs(p):
    with gzip.open(p, "rt", encoding="utf-8") as f:
        for line in f:
            if not line.startswith("#"):
                yield line.rstrip("\r\n")

def parse_fmt(fmt, val):
    return dict(zip(fmt.split(":"), val.split(":")))

diff_lines = 0
gt_diffs = 0
pl_only = 0
other_diffs = 0
samples_saved = []

with open(txt_path, "w", encoding="utf-8") as out:
    it_s, it_a = iter_recs(s_path), iter_recs(a_path)
    s_n = a_n = 0
    for ls, la in zip(it_s, it_a):
        s_n += 1
        a_n += 1
        if ls == la:
            continue
        diff_lines += 1
        cs, ca = ls.split("\t"), la.split("\t")
        # Compare core variant columns: CHROM, POS, REF, ALT, QUAL, FILTER
        core_diff = (len(cs) < 10 or len(ca) < 10 or cs[:2] != ca[:2] or cs[3:7] != ca[3:7])
        if not core_diff:
            fs, fa = parse_fmt(cs[8], cs[9]), parse_fmt(ca[8], ca[9])
            clin_keys = ("GT", "AD", "GQ")
            if any(fs.get(k) != fa.get(k) for k in clin_keys):
                gt_diffs += 1
                kind = "CLINICAL_GT_AD_GQ"
            elif cs[7] == ca[7] and all(fs.get(k) == fa.get(k) for k in set(fs) | set(fa) if k != "PL"):
                pl_only += 1
                kind = "PL_ONLY"
            else:
                other_diffs += 1
                kind = "INFO_OR_DP_OTHER"
        else:
            gt_diffs += 1
            kind = "CORE_POS_ALT_QUAL"
        if len(samples_saved) < 200:
            samples_saved.append({"kind": kind, "stock": ls, "accel": la})
            out.write(f"[{kind}]\n  STOCK: {ls}\n  ACCEL: {la}\n")
    rem_s = sum(1 for _ in it_s)
    rem_a = sum(1 for _ in it_a)
    if rem_s or rem_a:
        diff_lines += rem_s + rem_a
        gt_diffs += rem_s + rem_a

summary = {
    "diff_lines": diff_lines,
    "gt_alt_qual_gq_ad_diffs": gt_diffs,
    "pl_only_diffs": pl_only,
    "other_non_gt_diffs": other_diffs,
    "truncated_at_200": diff_lines > 200,
    "sample_diffs": samples_saved[:50],
}
with open(json_path, "w", encoding="utf-8") as jf:
    json.dump(summary, jf, indent=2)
print(diff_lines, gt_diffs, pl_only)
PY
)
    echo "  DIFF: Parity mismatch on $SAMPLE_ID (header_ok=$HEADER_OK) | diff_lines=$DIFF_LINES (gt_alt_qual_gq_ad=$GT_DIFFS, pl_only=$PL_ONLY_DIFFS)!" >&2
    echo "        stock ($S_RECS): $S_SHA" >&2
    echo "        accel ($A_RECS): $A_SHA" >&2
    echo "        Details saved to: $OUT_DIR/${SAMPLE_ID}.diff_summary.json & .diff_lines.txt" >&2
  fi

  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
    "$SAMPLE_ID" "$BAM_ABS" "$ERC_MODE" "${INTERVALS:-whole-genome}" \
    "$S_RECS" "$A_RECS" "$S_SHA" "$A_SHA" "$IDENTICAL" "$DIFF_LINES" "$GT_DIFFS" "$PL_ONLY_DIFFS" "$STOCK_SEC" "$ACCEL_SEC" "$SPEEDUP" >> "$RESULTS_TSV"
done

# 5. Generate JSON, Markdown, and Printable Standalone HTML QMS Verification Reports
echo "[5/5] Generating QMS verification reports (JSON + Markdown + printable HTML)..."
python3 - "$RESULTS_TSV" "$OUT_DIR" "$LAB_NAME" "$REFERENCE" "$ERC_MODE" "$IMAGE" "$IMAGE_DIGEST" "$STOCK_JAR_SHA" <<'PY'
import csv, datetime, html, json, os, platform, sys
from pathlib import Path

tsv_path, out_dir, lab, ref, erc, image, digest, jar_sha = sys.argv[1:9]
out = Path(out_dir)
ts = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

samples = []
all_passed = True
with open(tsv_path, newline="", encoding="utf-8") as f:
    for r in csv.DictReader(f, delimiter="\t"):
        ok = r["identical"] == "true"
        if not ok:
            all_passed = False
        samples.append({
            "sample": r["sample"],
            "bam": r["bam"],
            "erc_mode": r["erc"],
            "intervals": r["intervals"],
            "records": int(r["accel_records"]),
            "stock_records": int(r["stock_records"]),
            "stock_sha256": r["stock_sha256"],
            "accel_sha256": r["accel_sha256"],
            "identical": ok,
            "diff_lines": int(r.get("diff_lines", 0)),
            "gt_alt_qual_gq_ad_diffs": int(r.get("gt_alt_qual_gq_ad_diffs", 0)),
            "pl_only_diffs": int(r.get("pl_only_diffs", 0)),
            "stock_wall_sec": float(r["stock_sec"]),
            "accel_wall_sec": float(r["accel_sec"]),
            "speedup": float(r["speedup"]),
        })

report = {
    "schema": "cladecall.equivalence-verification.v1",
    "generated_utc": ts,
    "laboratory": lab,
    "host": {
        "platform": platform.platform(),
        "machine": platform.machine(),
        "cpus": os.cpu_count(),
    },
    "provenance": {
        "container_image": image,
        "container_digest": digest,
        "broad_gatk_4_7_0_0_jar_sha256": jar_sha,
        "network_isolation": "--network=none",
    },
    "reference": ref,
    "erc_mode": erc,
    "all_passed": all_passed,
    "samples": samples,
}

(out / "verification_report.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

verdict = "PASS (0 SHA-256 RECORD DIFFS ON TESTED SAMPLES)" if all_passed else "FAIL (MISMATCH DETECTED)"
md = [
    "# CladeCall — Self-Verification Equivalence Report",
    "",
    f"- **Verdict:** **{verdict}**",
    f"- **Laboratory:** {lab}",
    f"- **Generated (UTC):** `{ts}`",
    f"- **Host:** `{report['host']['platform']}` ({report['host']['cpus']} vCPU)",
    f"- **Container Digest:** `{digest}` (`--network=none`)",
    f"- **Unmodified Broad GATK 4.7.0.0 JAR SHA-256:** `{jar_sha}`",
    "",
    "| Sample | Mode | Intervals | Records | Broad 4.7.0.0 | CladeCall | Speedup | Status | Identical 64-Char Body SHA-256 |",
    "|---|---|---|---:|---:|---:|---:|---|---|",
]
html_rows = []
for s in samples:
    st = "PASS" if s["identical"] else "FAIL"
    md.append(
        f"| `{s['sample']}` | `{s['erc_mode']}` | `{s['intervals']}` | {s['records']:,} "
        f"| {s['stock_wall_sec']:.2f} s | {s['accel_wall_sec']:.2f} s | **{s['speedup']:.2f}x** "
        f"| **{st}** | `{s['accel_sha256']}` |"
    )
    html_rows.append(
        f"<tr><td><b>{html.escape(s['sample'])}</b></td><td class='mono'>{html.escape(s['erc_mode'])}</td>"
        f"<td class='mono'>{html.escape(s['intervals'])}</td><td class='num'>{s['records']:,}</td>"
        f"<td class='num'>{s['stock_wall_sec']:.2f} s</td><td class='num'><b>{s['accel_wall_sec']:.2f} s</b></td>"
        f"<td class='num pass'>{s['speedup']:.2f}×</td><td class='pass'>{st}</td>"
        f"<td class='sha'>{html.escape(s['accel_sha256'])}</td></tr>"
    )

(out / "verification_report.md").write_text("\n".join(md) + "\n", encoding="utf-8")

doc_html = f"""<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"/>
<title>CladeCall Self-Verification Report — {html.escape(lab)}</title>
<style>
body{{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;margin:32px;color:#0f172a;font-size:13px;line-height:1.5;}}
.hdr{{background:#0b2545;color:#fff;padding:18px 22px;border-radius:8px;display:flex;justify-content:space-between;align-items:center;}}
.pill{{background:{"#059669" if all_passed else "#dc2626"};padding:8px 14px;border-radius:5px;font-weight:800;font-size:12px;}}
table{{width:100%;border-collapse:collapse;margin:16px 0;font-size:12px;}}
th{{background:#0b2545;color:#fff;text-align:left;padding:8px;}}
td{{padding:7px 8px;border-bottom:1px solid #e2e8f0;vertical-align:top;}}
.num{{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap;}}
.mono{{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:11px;}}
.sha{{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:10px;word-break:break-all;color:#065f46;}}
.pass{{color:#065f46;font-weight:800;}}
.meta{{background:#f8fafc;border:1px solid #cbd5e1;border-radius:6px;padding:12px 16px;margin:14px 0;font-size:12px;}}
</style></head><body>
<div class="hdr"><div><div style="font-size:11px;color:#7dd3fc;text-transform:uppercase;font-weight:700;">Customer Self-Verification Dossier</div>
<div style="font-size:20px;font-weight:800;margin-top:2px;">{html.escape(lab)}</div></div>
<div class="pill">{verdict}</div></div>
<div class="meta">
<b>Generated (UTC):</b> {ts} &nbsp;|&nbsp; <b>Host:</b> <span class="mono">{html.escape(report['host']['platform'])}</span> ({report['host']['cpus']} vCPU)<br/>
<b>Container Digest:</b> <span class="mono">{html.escape(digest)}</span> (<span class="mono">--network=none</span>)<br/>
<b>Unmodified Broad GATK 4.7.0.0 JAR SHA-256:</b> <span class="mono">{html.escape(jar_sha)}</span>
</div>
<table><thead><tr><th>Sample</th><th>Mode</th><th>Intervals</th><th class="num">Records</th><th class="num">Broad 4.7.0.0</th><th class="num">CladeCall</th><th class="num">Speedup</th><th>Status</th><th>64-Char Body SHA-256 (Stock == Accel)</th></tr></thead>
<tbody>{''.join(html_rows)}</tbody></table>
<p style="font-size:11px;color:#475569;">Verification method: <code>gzip -dc output.g.vcf.gz | grep -v '^#' | sha256sum</code> (header lines reviewed separately). Provides software equivalence evidence to support laboratory-directed revalidation under CLIA 42 CFR &sect;493.1253, AMP/CAP (Roy et al., 2018, Rec. 4, 14 &amp; 17), CAP Molecular Pathology requirements, and ISO 15189:2022 &sect;7.3; scope and clinical approval rest solely with the Laboratory Director.</p>
<p style="font-size:12px;margin-top:24px;"><b>Laboratory Director Signature:</b> _______________________________ &nbsp;&nbsp; <b>Date:</b> _______________</p>
</body></html>"""
(out / "verification_report.html").write_text(doc_html, encoding="utf-8")
print("Wrote:", out / "verification_report.json")
print("Wrote:", out / "verification_report.md")
print("Wrote:", out / "verification_report.html")
PY

if [[ "$ALL_PASSED" -ne 1 ]]; then
  echo "VERIFICATION FAILED: One or more samples did not match SHA-256!" >&2
  exit 2
fi
echo "=============================================================================="
echo " ALL TESTED SAMPLES PASSED — 0 SHA-256 RECORD DIFFS VS BROAD GATK 4.7.0.0"
echo " Reports ready in: $OUT_DIR"
echo "=============================================================================="
