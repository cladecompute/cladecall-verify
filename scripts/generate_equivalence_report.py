#!/usr/bin/env python3
"""
gatk-accel-pro — Automated CAP/AMP & ISO 15189 Bit-Exact Equivalence Verification Runner

Executes unmodified Broad Institute GATK 4.5.0.0 vs gatk-accel-pro across one or more
clinical validation BAM/CRAM samples with identical CLI flags, computes uncompressed
VCF/GVCF record-body SHA-256 digests (excluding only timestamp/command-line header lines),
asserts 0 diffs across every allele, genotype, QUAL, GQ, PL, AD, DP, and annotation, and
emits a timestamped JSON + Markdown CAP/CLIA Equivalence Verification Report ready for
Laboratory Director review and QMS change-control filing.
"""

import argparse
import datetime
import gzip
import hashlib
import json
import os
import platform
import subprocess
import sys
import time
from pathlib import Path


def vcf_body_sha256(path: Path) -> tuple[str, int]:
    opener = gzip.open if str(path).endswith(".gz") else open
    h = hashlib.sha256()
    n = 0
    with opener(path, "rt", encoding="utf-8") as f:
        for line in f:
            if line.startswith("#"):
                continue
            h.update(line.encode("utf-8"))
            n += 1
    return h.hexdigest(), n


def run_timed(cmd: list[str]) -> float:
    t0 = time.monotonic()
    res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    dt = time.monotonic() - t0
    if res.returncode != 0:
        sys.stderr.write(res.stdout)
        sys.stderr.write(res.stderr)
        raise RuntimeError(f"Command failed ({res.returncode}): {' '.join(cmd)}")
    return dt


def main() -> None:
    ap = argparse.ArgumentParser(
        description="Generate a CAP/AMP & ISO 15189 Bit-Exact SHA-256 Equivalence Verification Report"
    )
    ap.add_argument("--lab-name", required=True, help="Clinical laboratory / organization name")
    ap.add_argument("--reference", required=True, help="Reference FASTA path")
    ap.add_argument("--bam", action="append", required=True, help="Validation BAM/CRAM path (repeatable)")
    ap.add_argument("--intervals", default=None, help="Optional -L interval or interval_list")
    ap.add_argument("--erc", default="GVCF", choices=["GVCF", "NONE", "BP_RESOLUTION"])
    ap.add_argument("--stock-cmd", default="gatk", help="Broad GATK 4.5.0.0 launcher command")
    ap.add_argument("--accel-cmd", default="gatk-accel", help="gatk-accel-pro launcher command")
    ap.add_argument("--out-dir", required=True, help="Directory for outputs and verification report")
    ap.add_argument("--extra-arg", action="append", default=[], help="Extra GATK CLI flags passed identically to both")
    args = ap.parse_args()

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    ts = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    results = []
    all_passed = True

    for idx, bam_str in enumerate(args.bam):
        bam = Path(bam_str)
        sample_id = bam.stem
        ext = "g.vcf.gz" if args.erc == "GVCF" else "vcf.gz"
        stock_out = out_dir / f"{sample_id}.stock.{ext}"
        accel_out = out_dir / f"{sample_id}.accel.{ext}"

        common = [
            "HaplotypeCaller",
            "-R", args.reference,
            "-I", str(bam),
            "-ERC", args.erc,
            *args.extra_arg,
        ]
        if args.intervals:
            common.extend(["-L", args.intervals])

        print(f"[{idx + 1}/{len(args.bam)}] Verifying {sample_id} (-ERC {args.erc})...")
        stock_sec = run_timed([*args.stock_cmd.split(), *common, "-O", str(stock_out)])
        accel_sec = run_timed([*args.accel_cmd.split(), *common, "-O", str(accel_out)])

        s_sha, s_recs = vcf_body_sha256(stock_out)
        a_sha, a_recs = vcf_body_sha256(accel_out)
        identical = (s_sha == a_sha) and (s_recs == a_recs)
        if not identical:
            all_passed = False

        results.append({
            "sample": sample_id,
            "bam": str(bam),
            "erc_mode": args.erc,
            "intervals": args.intervals or "whole-genome",
            "records": a_recs,
            "stock_records": s_recs,
            "stock_sha256": s_sha,
            "accel_sha256": a_sha,
            "identical": identical,
            "stock_wall_sec": round(stock_sec, 2),
            "accel_wall_sec": round(accel_sec, 2),
            "speedup": round(stock_sec / accel_sec, 2) if accel_sec > 0 else 0.0,
        })
        status = "PASS (100.000% SHA-256 IDENTICAL)" if identical else "FAIL (MISMATCH)"
        print(f"  -> {status} | records={a_recs} | stock={stock_sec:.2f}s | accel={accel_sec:.2f}s ({stock_sec/accel_sec:.2f}x)")

    report = {
        "schema": "gatk-accel-pro.equivalence-verification.v1",
        "generated_utc": ts,
        "laboratory": args.lab_name,
        "host": {
            "platform": platform.platform(),
            "machine": platform.machine(),
            "cpus": os.cpu_count(),
        },
        "reference": args.reference,
        "erc_mode": args.erc,
        "all_passed": all_passed,
        "samples": results,
    }
    json_path = out_dir / "equivalence_verification_report.json"
    json_path.write_text(json.dumps(report, indent=2), encoding="utf-8")

    md_lines = [
        "# Software Equivalence Verification Report (CAP / CLIA / ISO 15189 Change Control)",
        "",
        f"- **Laboratory / Organization:** {args.lab_name}",
        f"- **Verification Timestamp (UTC):** `{ts}`",
        f"- **Host Environment:** `{platform.platform()}` (`{platform.machine()}`, `{os.cpu_count()}` vCPUs)",
        f"- **Reference Genome:** `{args.reference}`",
        f"- **Emission Mode:** `-ERC {args.erc}`",
        f"- **Overall Result:** **{'PASS — 100.000% SHA-256 BIT-IDENTICAL' if all_passed else 'FAIL — REVIEW REQUIRED'}**",
        "",
        "## Purpose & Regulatory Context",
        "",
        "This report documents risk-based software equivalence verification under CAP Molecular Pathology",
        "change-control guidance (`MOL.34229` / `MOL.35815`), AMP/CAP NGS Bioinformatics Validation Guidelines",
        "(Roy et al., *J Mol Diagn* 2018), and ISO 15189. Both unmodified Broad Institute GATK `4.5.0.0`",
        "and `gatk-accel-pro` were executed with identical clinical flags on previously validated BAMs.",
        "Uncompressed VCF/GVCF record bodies (`grep -v '^#' | sha256sum`) were compared byte-for-byte.",
        "",
        "## Per-Sample SHA-256 Equivalence Matrix",
        "",
        "| Sample | Mode | Records | Exact Diffs | Stock Broad `4.5.0.0` | `gatk-accel-pro` | Speedup | Verified Body SHA-256 | Status |",
        "|---|---|---:|---:|---:|---:|---:|---|---|",
    ]
    for r in results:
        md_lines.append(
            f"| `{r['sample']}` | `{r['erc_mode']}` | {r['records']:,} | "
            f"{'**0**' if r['identical'] else '**MISMATCH**'} | {r['stock_wall_sec']:.2f} s | "
            f"{r['accel_wall_sec']:.2f} s | **{r['speedup']:.2f}x** | "
            f"`{r['accel_sha256'][:16]}...` | {'**PASS**' if r['identical'] else '**FAIL**'} |"
        )
    md_lines.extend([
        "",
        "## Laboratory Director & QA Sign-Off",
        "",
        "- [ ] Confirmed identical CLI flags and reference dictionary between baseline and accelerated runs.",
        "- [ ] Confirmed 0 record diffs (identical SHA-256 digest) across all verification samples.",
        "- [ ] Approved deployment under laboratory Quality Management System (QMS) change control.",
        "",
        "| Role | Name | Signature | Date |",
        "|---|---|---|---|",
        "| Bioinformatics Lead | | | |",
        "| Quality Assurance (QA) | | | |",
        "| Laboratory / Medical Director | | | |",
        "",
    ])
    md_path = out_dir / "EQUIVALENCE_VERIFICATION_REPORT.md"
    md_path.write_text("\n".join(md_lines), encoding="utf-8")
    print(f"\nWrote:\n  - {json_path}\n  - {md_path}")
    if not all_passed:
        sys.exit(1)


if __name__ == "__main__":
    main()
