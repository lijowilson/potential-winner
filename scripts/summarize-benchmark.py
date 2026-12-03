#!/usr/bin/env python3
"""Summarize the CSV exported by the room photo feasibility build."""

import argparse
import csv
import math
from collections import Counter, defaultdict


def percentage(numerator, denominator):
    return f"{numerator}/{denominator} ({numerator / denominator:.1%})" if denominator else "n/a"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file", type=argparse.FileType("r", encoding="utf-8", errors="strict"))
    args = parser.parse_args()
    groups = defaultdict(dict)
    for row in csv.DictReader(args.csv_file):
        group = groups[row["method"], int(row["long_edge_px"])]
        if row["photo_id"] in group:
            parser.error(f"duplicate result for {row['photo_id']} in a method/size group")
        group[row["photo_id"]] = row
    if not groups:
        parser.error("CSV has no results")

    for (method, size), records in sorted(groups.items()):
        eligible = list(records.values())
        expected = Counter(row["expected"] for row in eligible)
        statuses = Counter(row["model_status"] for row in eligible)
        accepted = Counter(row["expected"] for row in eligible if row["verdict"] == "usable")
        retakes = Counter(row["expected"] for row in eligible if row["verdict"] == "retake")
        timings = sorted(
            int(row["elapsed_ms"]) for row in eligible
            if row["model_status"] == "classified" and row["expected"] in {"usable", "unsupported"}
        )
        p95 = timings[math.ceil(0.95 * len(timings)) - 1] if timings else None

        print(f"{method} at up to {size} px")
        print("  Clear room acceptance:", percentage(accepted["usable"], expected["usable"]))
        print("  Unsupported false accepts:", percentage(accepted["unsupported"], expected["unsupported"]))
        print("  Retakes for poor or ambiguous photos:", percentage(retakes["retake"], expected["retake"]))
        print("  p95 elapsed:", f"{p95} ms ({len(timings)} classified clean/unsupported cases)" if p95 is not None else "n/a")
        print("  Model/input statuses:", dict(sorted(statuses.items())))
        print("  Retake verdicts by expected label:", dict(sorted(retakes.items())))


if __name__ == "__main__":
    main()
