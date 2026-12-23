#!/usr/bin/env python3
"""Validate kit layout, skill metadata, workflow YAML and shell syntax."""
from pathlib import Path
import re
import subprocess
import sys
import yaml

ROOT = Path(__file__).resolve().parents[1]
EXPECTED = {
    "godot-lead-architect", "godot-senior-programmer", "gameplay-designer",
    "graphics-programmer", "environment-artist", "technical-artist",
    "character-programmer", "game-ai-programmer", "physics-programmer",
    "mobile-optimization", "ui-ux-designer", "audio-designer",
    "qa-engineer", "devops-engineer", "game-director",
}
def main():
    errors = []
    required = ["AGENTS.md", "README.md", ".godot-version", "project.godot",
                "export_presets.cfg", "tests/smoke.gd", "docs/termux.md",
                "docs/ci.md", "docs/mobile-budget.md", "tools/check_project.py",
                "tools/gudk.sh", "tools/install_termux.sh", ".github/workflows/check.yml",
                ".github/workflows/android.yml"]
    for name in required:
        if not (ROOT / name).is_file():
            errors.append(f"missing {name}")
    found = {p.parent.name for p in (ROOT / ".agents/skills").glob("*/SKILL.md")}
    if found != EXPECTED:
        errors.append(f"skills mismatch: missing={EXPECTED-found}; extra={found-EXPECTED}")
    for skill in sorted(found):
        p = ROOT / ".agents/skills" / skill / "SKILL.md"
        text = p.read_text(encoding="utf-8")
        match = re.fullmatch(r"---\n(.*?)\n---\n(.+)", text, re.S)
        if not match:
            errors.append(f"{skill}: invalid front matter")
            continue
        try:
            meta = yaml.safe_load(match[1])
            if (not isinstance(meta, dict) or set(meta) != {"name", "description"}
                or meta["name"] != skill or not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", skill)
                or len(skill) > 64 or not isinstance(meta["description"], str)
                or not 1 <= len(meta["description"]) <= 1024):
                errors.append(f"{skill}: invalid metadata")
            if len(match[2].splitlines()) > 500 or "## Контроль качества" not in match[2]:
                errors.append(f"{skill}: missing checks or excessive length")
        except yaml.YAMLError as exc:
            errors.append(f"{skill}: {exc}")
    for p in (ROOT / ".github/workflows").glob("*.yml"):
        try:
            # BaseLoader preserves the YAML 1.2 workflow key 'on'.
            doc = yaml.load(p.read_text(), Loader=yaml.BaseLoader)
            if not isinstance(doc, dict) or not {"name", "on", "jobs"} <= set(doc):
                errors.append(f"{p.name}: invalid workflow root")
        except yaml.YAMLError as exc:
            errors.append(f"{p.name}: {exc}")
    for p in (ROOT / "tools").glob("*.sh"):
        if subprocess.run(["bash", "-n", str(p)]).returncode:
            errors.append(f"{p.name}: invalid bash")
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"PASS: {len(found)} skills, layout, YAML and shell syntax")
    return 0
if __name__ == "__main__":
    sys.exit(main())
