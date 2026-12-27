#!/usr/bin/env python3
"""Check all R10 beam pairs from the actual screenshots. Outside CI, needs Pillow and NumPy."""
import argparse
import csv
import itertools
from pathlib import Path

import numpy as np
from PIL import Image


def read_image(folder, name):
    with Image.open(folder / (name + ".png")) as im:
        return np.asarray(im.convert("RGB"), np.float32)


def luminance(image):
    return image @ np.array([.2126, .7152, .0722], np.float32)


def pair(folder, name, row):
    ref = luminance(read_image(folder, name + "_off"))
    frame = luminance(read_image(folder, name))
    h, w = (n // 2 for n in frame.shape)
    q = ref.shape[0] // 2
    lit = frame[h-q:h+q, w-q:w+q]
    y, x = np.mgrid[-q:q, -q:q]
    rr = x*x + y*y
    region = (rr <= int(row["radius_px"])**2) & (rr >= 36)
    wider = (rr <= q*q) & (rr >= 36)
    before, after = ref[region].mean(), lit[region].mean()
    if (region.sum() != int(row["samples"]) or abs(float(row["ref_y8"])-before) > .003
            or abs(float(row["lit_y8"])-after) > .003):
        raise ValueError(f"{name}: PNG and CSV disagree")
    dark, drop = lit < 16, lit < ref-10
    counts = [int((region & flag).sum()) for flag in (dark, drop)]
    if counts != [int(row["below_16"]), int(row["drop_gt_10"])]:
        raise ValueError(f"{name}: outlier counts disagree")
    if after <= before+1 or max(counts)*100 >= region.sum():
        raise ValueError(f"{name}: check beam coverage and dark area")
    return dict(id=name, samples=region.sum(), minimum=lit[region].min(), increase=after-before,
                dark=counts[0], drop=counts[1], saturated=(lit[region] >= 254.99).sum(),
                wider_samples=wider.sum(), wider_black=(wider & dark).sum(), wider_drop=(wider & drop).sum())


def review(folder, output):
    with (folder/"snow.csv").open() as f:
        rows = {r["id"]: r for r in csv.DictReader(f)}
    stats = []
    cases = itertools.product(range(3), [60,75,95], [0,65,120], [55,165,420], [1,0])
    for p, fov, az, distance, moon in cases:
        name = f"p{p}_f{fov}_a{az:03}_d{distance:03}_s{moon}"
        stats.append(pair(folder, name, rows[name]))
    if output:
        with output.open("x", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=stats[0].keys())
            writer.writeheader()
            writer.writerows(stats)
    for label in ["p0_", "p1_", "p2_", ""]:
        series = [r for r in stats if r["id"].startswith(label)]
        mins = {key: round(float(min(r[key] for r in series)), 3) for key in ["minimum", "increase"]}
        totals = {key: int(sum(r[key] for r in series))
                  for key in series[0] if key not in {"id", "minimum", "increase"}}
        print(label or "all", len(series), mins, totals)
    for name in rows:
        if name.startswith(("p0_", "p1_", "p2_", "walk_")):
            continue
        reference = {"drift_off": "drift", "contact_off": "car"}.get(name, "bank")
        diff = np.abs(read_image(folder, reference)-read_image(folder, name))
        print(f"{reference} vs {name}: RGB MAE {diff.mean():.4f}, max {diff.max()},",
              f"{(diff.max(axis=2)>2).sum()} pixels above 2")
    print("NBZ_PART03_PNG_PASS")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--csv", type=Path, help="new CSV to write outside the capture directory")
    args = parser.parse_args()
    review(args.folder, args.csv)
