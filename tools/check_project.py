#!/usr/bin/env python3
"""Import, parse, boot and smoke-test Godot with bounded subprocesses."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
ERROR = re.compile(r"(?im)^\s*(?:SCRIPT ERROR|ERROR|Parse Error|USER ERROR):")

def run(command, timeout=180, marker=None):
    print("+", " ".join(map(str, command)), flush=True)
    try:
        result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True,
                                errors="replace", timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return False
    print(result.stdout, end="")
    ok = result.returncode == 0 and not ERROR.search(result.stdout)
    if marker is not None:
        ok = ok and marker in result.stdout.splitlines()
    print("PASS" if ok else f"FAIL (exit={result.returncode})")
    return ok

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    args = parser.parse_args()
    binary = shutil.which(args.godot)
    if not binary:
        print("NOT RUN: Godot editor CLI missing; use --godot /path/to/godot", file=sys.stderr)
        return 2
    pin = (ROOT / ".godot-version").read_text().strip().replace("-stable", ".stable")
    version = subprocess.check_output([binary, "--version"], text=True, timeout=20).strip()
    print(f"Godot: {version}; required: {pin}")
    if not (version == pin or version.startswith(pin + ".")):
        print("FAIL: version mismatch", file=sys.stderr)
        return 1
    base = [binary, "--headless", "--path", str(ROOT)]
    if not run(base + ["--import"], timeout=600):
        return 1
    scripts = sorted(p for p in ROOT.rglob("*.gd") if not any(
        part.startswith(".") or part in {"build", "dist"} for part in p.relative_to(ROOT).parts))
    for script in scripts:
        if not run(base + ["--check-only", "--script", "res://" + script.relative_to(ROOT).as_posix()]):
            return 1
    if not run(base + ["--", "--verify-boot"], marker="GUDK_BOOT_READY"):
        return 1
    if not run(base + ["--script", "res://tests/smoke.gd"], marker="GUDK_SMOKE_PASS"):
        return 1
    if not run([sys.executable, "tools/check_part1.py"]):
        return 1
    if not run(base + ["--script", "res://tests/part01_models.gd"]):
        return 1
    if not run(base + ["--script", "res://tests/part01_regression.gd"], marker="NBZ_PART01_PASS"):
        return 1
    if not run([sys.executable, "tools/check_part2.py"]):
        return 1
    if not run(base + ["--script", "res://tests/part02_models.gd"], marker="NBZ_PART02_MODELS_PASS"):
        return 1
    if not run(base + ["--script", "res://tests/part02_regression.gd"], marker="NBZ_PART02_PASS"):
        return 1
    if not run([sys.executable, "tools/check_part3.py"], marker="NBZ_PART03_SOURCES_PASS"):
        return 1
    if not run(base + ["--script", "res://tests/part03_exterior_resources.gd"], marker="NBZ_PART03_RESOURCES_PASS"):
        return 1
    if not run(base + ["--fixed-fps", "60", "--script", "res://tests/part03_exterior_regression.gd"], marker="NBZ_PART03_REGRESSION_PASS"):
        return 1
    print("PASS: import, GDScript, boot, smoke and Parts 01–03. GPU/Android not tested.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
