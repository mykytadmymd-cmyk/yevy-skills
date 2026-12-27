#!/usr/bin/env python3
"""Summarize a Lighthouse JSON report: category scores, metrics, weighted failing audits."""
import json
import sys


def main(path: str) -> None:
    rep = json.load(open(path))
    print(f"# {path}  ->  {rep.get('finalDisplayedUrl', '?')}")
    for name, cat in rep["categories"].items():
        print(f"  {name:20s} {round((cat['score'] or 0) * 100)}")
    audits = rep["audits"]
    for key in (
        "first-contentful-paint",
        "largest-contentful-paint",
        "total-blocking-time",
        "cumulative-layout-shift",
        "speed-index",
        "interactive",
        "server-response-time",
    ):
        audit = audits.get(key)
        if audit:
            print(f"  {key:26s} {str(audit.get('displayValue', '')):10s} score={audit.get('score')}")
    weights = {}
    for cat in rep["categories"].values():
        for ref in cat["auditRefs"]:
            weights[ref["id"]] = max(weights.get(ref["id"], 0), ref.get("weight", 0))
    rows = []
    for key, audit in audits.items():
        if audit.get("score") is not None and audit["score"] < 1 and weights.get(key):
            save = (audit.get("details") or {}).get("overallSavingsMs") or 0
            rows.append((weights[key], save, key, audit.get("displayValue", "")))
    print("  -- weighted failing audits --")
    for weight, save, key, display in sorted(rows, key=lambda r: (-r[0], -r[1])):
        print(f"  w={weight:<4} save={save:>7.0f}ms  {key:34s} {display}")


if __name__ == "__main__":
    for p in sys.argv[1:]:
        main(p)
        print()
