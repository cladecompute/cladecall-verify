#!/usr/bin/env bash
# =============================================================================
# CladeCall — Multi-Sample RUO & OEM Cohort Bridging Verification Runner (MIT)
#
# Automates side-by-side Broad GATK 4.7.0.0 (or pinned 4.6.x via --stock-jar)
# vs. CladeCall verification across a 10–30+ sample cohort manifest (TSV) under
# --network=none for:
#   - Path A (RUO / In-House LDT): ISO 15189:2022 §7.3, EU IVDR Art. 5(5),
#     CLIA 42 CFR §493.1253 & AMP/CAP bridging verification
#   - Path B (OEM / Tertiary SaaS): Automated ISO 13485 release-gate regression
#
# Emits one aggregated QMS cohort dossier compatible with https://cladecompute.com/verify:
#   1. cohort_verification_report.json
#   2. cohort_verification_report.md
#   3. cohort_verification_report.html  (printable QMS packet w/ sign-off table)
#
# Manifest format (TSV, '#' comments and header row skipped):
#   sample_id<TAB>/abs/path/to/sample.bam[<TAB>intervals_or_region]
#
# Usage:
#   ./scripts/cohort_bridging_verify.sh \
#     --manifest ./scripts/samples.example.tsv \
#     --lab-name "University Hospital Clinical Genomics" \
#     --framework "ISO 15189:2022 / EU IVDR Art. 5(5)" \
#     --image ghcr.io/cladecompute/cladecall:v1.1.2 \
#     --stock-jar /opt/broad/gatk-package-4.7.0.0-local.jar \
#     --license /etc/gatk-accel/eval.lic \
#     --reference /data/GCA_000001405.15_GRCh38_no_alt_analysis_set.fasta \
#     --intervals chr20:10000001-20000000 --erc GVCF --threads 4 \
#     --out-dir ./cohort_bridging_dossier
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SELF_VERIFY="${SCRIPT_DIR}/self_verify_suite.sh"

MANIFEST=""
LAB_NAME="Clinical Genomics Bridging Lab"
FRAMEWORK="ISO 15189:2022 / EU IVDR Art. 5(5) + CLIA/CAP"
IMAGE="${GATK_ACCEL_IMAGE:-ghcr.io/cladecompute/cladecall:v1.1.2}"
LICENSE_FILE="${GATK_ACCEL_LICENSE_FILE:-}"
STOCK_JAR=""
REFERENCE=""
DEFAULT_INTERVALS="chr20:10000001-20000000"
ERC_MODE="GVCF"
THREADS="${GATK_ACCEL_THREADS:-4}"
OUT_DIR="./cohort_bridging_dossier"
DRY_RUN=0

usage() {
  sed -n '2,35p' "$0"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --manifest)   MANIFEST="$2"; shift 2 ;;
    --lab-name)   LAB_NAME="$2"; shift 2 ;;
    --framework)  FRAMEWORK="$2"; shift 2 ;;
    --image)      IMAGE="$2"; shift 2 ;;
    --license)    LICENSE_FILE="$2"; shift 2 ;;
    --stock-jar)  STOCK_JAR="$2"; shift 2 ;;
    --reference)  REFERENCE="$2"; shift 2 ;;
    --intervals)  DEFAULT_INTERVALS="$2"; shift 2 ;;
    --erc)        ERC_MODE="$2"; shift 2 ;;
    --threads)    THREADS="$2"; shift 2 ;;
    --out-dir)    OUT_DIR="$2"; shift 2 ;;
    --dry-run)    DRY_RUN=1; shift ;;
    -h|--help)    usage ;;
    *) echo "ERROR: Unknown argument: $1" >&2; usage ;;
  esac
done

[[ -n "$MANIFEST" && -f "$MANIFEST" ]] || { echo "ERROR: --manifest TSV file is required." >&2; usage; }
[[ -x "$SELF_VERIFY" || -f "$SELF_VERIFY" ]] || { echo "ERROR: Missing $SELF_VERIFY" >&2; exit 1; }

mkdir -p "$OUT_DIR/per_sample"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

SAMPLE_IDS=()
SAMPLE_BAMS=()
SAMPLE_INTERVALS=()

while IFS=$'\t' read -r sid bam ivl _rest; do
  [[ -z "${sid:-}" || "${sid:0:1}" == "#" ]] && continue
  [[ "$sid" == "sample_id" ]] && continue
  SAMPLE_IDS+=("$sid")
  SAMPLE_BAMS+=("$bam")
  SAMPLE_INTERVALS+=("${ivl:-$DEFAULT_INTERVALS}")
done < "$MANIFEST"

TOTAL="${#SAMPLE_IDS[@]}"
if [[ "$TOTAL" -eq 0 ]]; then
  echo "ERROR: No samples parsed from $MANIFEST" >&2
  exit 1
fi

echo "=============================================================================="
echo " CladeCall Multi-Sample RUO / OEM Cohort Bridging Runner"
echo " Lab / Org  : $LAB_NAME"
echo " Framework  : $FRAMEWORK"
echo " Samples    : $TOTAL (from $MANIFEST)"
echo " Image      : $IMAGE"
echo " Mode       : -ERC $ERC_MODE (${THREADS}t, --network=none)"
echo " Output Dir : $OUT_DIR"
echo "=============================================================================="

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[DRY-RUN] Validated manifest ($TOTAL samples):"
  for ((i=0; i<TOTAL; i++)); do
    exists="MISSING"
    [[ -f "${SAMPLE_BAMS[$i]}" ]] && exists="OK"
    printf "  %2d. %-28s  %-40s  [%s]  %s\n" "$((i+1))" "${SAMPLE_IDS[$i]}" "${SAMPLE_INTERVALS[$i]}" "$exists" "${SAMPLE_BAMS[$i]}"
  done
  exit 0
fi

[[ -n "$REFERENCE" && -f "$REFERENCE" ]] || { echo "ERROR: --reference FASTA is required." >&2; exit 1; }

REPORT_JSONS=()
for ((i=0; i<TOTAL; i++)); do
  sid="${SAMPLE_IDS[$i]}"
  bam="${SAMPLE_BAMS[$i]}"
  ivl="${SAMPLE_INTERVALS[$i]}"
  sdir="$OUT_DIR/per_sample/$sid"
  echo ""
  echo "[$((i+1))/$TOTAL] Verifying sample: $sid ($ivl)"
  [[ -f "$bam" ]] || { echo "ERROR: BAM not found: $bam" >&2; exit 1; }

  cmd=(bash "$SELF_VERIFY"
    --lab-name "$LAB_NAME"
    --image "$IMAGE"
    --reference "$REFERENCE"
    --bam "$bam"
    --intervals "$ivl"
    --erc "$ERC_MODE"
    --threads "$THREADS"
    --out-dir "$sdir")
  [[ -n "$LICENSE_FILE" ]] && cmd+=(--license "$LICENSE_FILE")
  [[ -n "$STOCK_JAR" ]] && cmd+=(--stock-jar "$STOCK_JAR")

  "${cmd[@]}"
  REPORT_JSONS+=("$sdir/verification_report.json")
done

# Aggregate per-sample verification_report.json files into one QMS cohort packet
python3 - "$OUT_DIR" "$LAB_NAME" "$FRAMEWORK" "$IMAGE" "$REFERENCE" "${REPORT_JSONS[@]}" <<'PYEOF'
import html, json, os, platform, sys
from datetime import datetime, timezone

out_dir, lab_name, framework, image, reference = sys.argv[1:6]
json_paths = sys.argv[6:]

merged_samples = []
host_info = {
    "platform": platform.platform(),
    "machine": platform.machine(),
    "cpus": os.cpu_count() or 1,
}

for p in json_paths:
    with open(p, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    if data.get("host"):
        host_info = data["host"]
    for row in data.get("samples", []):
        merged_samples.append(row)

passed = sum(1 for r in merged_samples if r.get("stock_sha256") and r.get("stock_sha256") == r.get("accel_sha256"))
total = len(merged_samples)
total_records = sum(int(r.get("records", 0)) for r in merged_samples)
sum_stock = sum(float(r.get("stock_wall_sec", 0.0)) for r in merged_samples)
sum_accel = sum(float(r.get("accel_wall_sec", 0.0)) for r in merged_samples)
agg_speedup = (sum_stock / sum_accel) if sum_accel > 0 else 0.0
verdict = "PASS" if (total > 0 and passed == total) else "REVIEW_REQUIRED"
ts = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

cohort = {
    "report_type": "cohort_bridging_verification",
    "generated_utc": ts,
    "laboratory": lab_name,
    "regulatory_framework": framework,
    "image": image,
    "reference": os.path.basename(reference),
    "host": host_info,
    "summary": {
        "verdict": verdict,
        "samples_total": total,
        "samples_passed_sha256": passed,
        "total_records_compared": total_records,
        "aggregate_stock_wall_sec": round(sum_stock, 2),
        "aggregate_accel_wall_sec": round(sum_accel, 2),
        "aggregate_speedup": round(agg_speedup, 2),
    },
    "samples": merged_samples,
}

json_out = os.path.join(out_dir, "cohort_verification_report.json")
with open(json_out, "w", encoding="utf-8") as fh:
    json.dump(cohort, fh, indent=2)

# Markdown summary
md_lines = [
    "# CladeCall Multi-Sample Cohort Bridging Verification Report",
    "",
    f"- **Laboratory / Organization:** {lab_name}",
    f"- **Regulatory Framework:** {framework}",
    f"- **Container Image:** `{image}`",
    f"- **Reference:** `{os.path.basename(reference)}`",
    f"- **Generated (UTC):** `{ts}`",
    f"- **Cohort Verdict:** **{verdict}** ({passed}/{total} samples bit-identical, {total_records:,} total records, {agg_speedup:.2f}x aggregate speedup)",
    "",
    "> Upload `cohort_verification_report.json` locally into https://cladecompute.com/verify (100% browser-side, zero PHI upload) to customize SOP IDs and export a signed QMS PDF.",
    "",
    "| Sample | Mode | Intervals | Records | Broad (s) | CladeCall (s) | Speedup | Body SHA-256 (16c) | Match |",
    "|---|---|---|---:|---:|---:|---:|---|---|",
]
for r in merged_samples:
    sp = (float(r.get("stock_wall_sec", 0)) / float(r.get("accel_wall_sec", 1))) if float(r.get("accel_wall_sec", 0)) > 0 else 0.0
    ok = "PASS" if (r.get("stock_sha256") and r.get("stock_sha256") == r.get("accel_sha256")) else "DIFF"
    h16 = str(r.get("accel_sha256", ""))[:16]
    md_lines.append(
        f"| `{r.get('sample')}` | `{r.get('erc_mode','GVCF')}` | `{r.get('intervals','')}` | "
        f"{int(r.get('records',0)):,} | {float(r.get('stock_wall_sec',0)):.2f} | "
        f"{float(r.get('accel_wall_sec',0)):.2f} | {sp:.2f}x | `{h16}...` | **{ok}** |"
    )

md_out = os.path.join(out_dir, "cohort_verification_report.md")
with open(md_out, "w", encoding="utf-8") as fh:
    fh.write("\n".join(md_lines) + "\n")

# Printable HTML QMS report
rows_html = []
for r in merged_samples:
    sp = (float(r.get("stock_wall_sec", 0)) / float(r.get("accel_wall_sec", 1))) if float(r.get("accel_wall_sec", 0)) > 0 else 0.0
    ok = (r.get("stock_sha256") and r.get("stock_sha256") == r.get("accel_sha256"))
    badge = '<span style="color:#059669;font-weight:700">PASS</span>' if ok else '<span style="color:#b91c1c;font-weight:700">DIFF</span>'
    rows_html.append(
        f"<tr><td><code>{html.escape(str(r.get('sample')))}</code></td>"
        f"<td>{html.escape(str(r.get('erc_mode','GVCF')))}</td>"
        f"<td><code>{html.escape(str(r.get('intervals','')))}</code></td>"
        f"<td style='text-align:right'>{int(r.get('records',0)):,}</td>"
        f"<td style='text-align:right'>{float(r.get('stock_wall_sec',0)):.2f}s</td>"
        f"<td style='text-align:right'>{float(r.get('accel_wall_sec',0)):.2f}s</td>"
        f"<td style='text-align:right;font-weight:700'>{sp:.2f}x</td>"
        f"<td><code>{html.escape(str(r.get('accel_sha256',''))[:16])}...</code></td>"
        f"<td>{badge}</td></tr>"
    )

html_doc = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"/>
<title>CladeCall Cohort Bridging Verification Report — {html.escape(lab_name)}</title>
<style>
  body {{ font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; color:#0f172a; margin:36px; font-size:13px; }}
  h1 {{ font-size:20px; margin:0 0 6px; }}
  .meta {{ background:#f8fafc; border:1px solid #cbd5e1; border-radius:8px; padding:12px 16px; margin:14px 0 20px; line-height:1.6; }}
  table {{ width:100%; border-collapse:collapse; font-size:12px; margin-bottom:24px; }}
  th, td {{ border:1px solid #cbd5e1; padding:7px 9px; text-align:left; }}
  th {{ background:#f1f5f9; }}
  .sign td {{ height:34px; }}
  .note {{ font-size:11px; color:#475569; margin-top:14px; }}
</style></head><body>
<h1>Software Equivalence &amp; Bridging Verification Report (Cohort Summary)</h1>
<div class="meta">
  <b>Laboratory / Organization:</b> {html.escape(lab_name)}<br/>
  <b>Regulatory Framework:</b> {html.escape(framework)}<br/>
  <b>Container Image:</b> <code>{html.escape(image)}</code> &nbsp;|&nbsp; <b>Reference:</b> <code>{html.escape(os.path.basename(reference))}</code><br/>
  <b>Generated (UTC):</b> <code>{ts}</code> &nbsp;|&nbsp; <b>Verdict:</b> <b style="color:{'#059669' if verdict=='PASS' else '#b91c1c'}">{verdict}</b> ({passed}/{total} samples bit-identical, {total_records:,} records, {agg_speedup:.2f}x aggregate speedup)
</div>
<table>
  <thead><tr><th>Sample</th><th>Mode</th><th>Intervals</th><th>Records</th><th>Broad</th><th>CladeCall</th><th>Speedup</th><th>Body SHA-256</th><th>Status</th></tr></thead>
  <tbody>{''.join(rows_html)}</tbody>
</table>
<table class="sign">
  <thead><tr><th>Role</th><th>Printed Name &amp; Credentials</th><th>Signature</th><th>Date</th></tr></thead>
  <tbody>
    <tr><td>Bioinformatics Lead</td><td></td><td></td><td></td></tr>
    <tr><td>Quality Assurance (QA)</td><td></td><td></td><td></td></tr>
    <tr><td>Laboratory Director</td><td></td><td></td><td></td></tr>
  </tbody>
</table>
<p class="note">RUO / Bridging Verification Notice: This report documents software equivalence evidence supporting laboratory-directed bridging verification under CLIA 42 CFR &sect;493.1253, AMP/CAP (Roy et al., 2018), ISO 15189:2022 &sect;7.3, and EU IVDR (Art. 5(5)). Final clinical acceptance rests solely with the Laboratory Director.</p>
</body></html>"""

html_out = os.path.join(out_dir, "cohort_verification_report.html")
with open(html_out, "w", encoding="utf-8") as fh:
    fh.write(html_doc)

print(f"\n[COHORT DONE] Verdict={verdict} ({passed}/{total} samples, {total_records:,} records, {agg_speedup:.2f}x)")
print(f"  JSON : {json_out}")
print(f"  MD   : {md_out}")
print(f"  HTML : {html_out}")
PYEOF
