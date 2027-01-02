#!/usr/bin/env python3
"""Verify the runtime footprint independently of the untracked ZIP files."""
from pathlib import Path
import hashlib
import json
import re
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs/part03"
OUT = ROOT / "assets/materials/exterior"
ARCHIVES = {
    "PART_03": "8ed1df542348d76477f2ae143a114f3d98d3a961c5aece9ea984d8ef670aa2ec",
    "PART_04": "95618d389a4fbc081ab33c1e28b79aeea9ffc75dcd66dff6fba19eab5a2d6a36",
    "PART_05": "b252dd63367094d3ac18ea214bc6a49ebdce1b24526150b5b8850d33bf01aa38",
    "PART_07": "13495a370170a20da4fc40420b9bbb132ec6a9cdd02e3cb6065b4b74a1d00f84",
    "PART_08": "8c88fd4c94b4f32ebaf79dc05e12b4905fb797e793b4e501c8124a1bdf42ad15",
}
LIVE = {2,6,8,9,10,14,15,16,18,22,24,29,35,38,39,40,78}
STAGED = {11,12,32,34,37,42,52,53,55,76,77}
MISSING = {51,56,58,60,62,65,66,68,69,71,72,73}


def require(ok, label):
    if not ok:
        raise ValueError(f"Exterior asset check failed: {label}")


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def check():
    src = json.loads((DOC / "source_inventory.json").read_text())
    require(len(src["archives"]) == 5, "pack count")
    require({a["part"]: a["sha256"] for a in src["archives"]} == ARCHIVES, "registered archives")
    require(sum(a["bytes"] for a in src["archives"]) == 118738830, "package size")
    bank = {item["number"]: item for item in src["assets"]}
    require(len(bank) == len(src["assets"]) == 40 and set(bank) == LIVE | STAGED | MISSING, "inventory")
    for number in LIVE | STAGED:
        require(bank[number]["license"] == "CC0-1.0" and bank[number]["files"], number)
    for number in MISSING:
        require(not bank[number].get("files"), number)
    info = json.loads((DOC / "manifest.json").read_text())
    require(info["source_inventory_sha256"] == sha(DOC / "source_inventory.json"), "source ledger")
    require(info["bake_sha256"] == sha(DOC / "bake.json"), "runtime ledger")
    decisions = {item["number"]: item for item in info["assets"]}
    require(len(info["assets"]) == len(decisions) == 40, "runtime decisions")
    for group, status in [(LIVE, "applied"), (STAGED, "staged"), (MISSING, "unavailable")]:
        for number in group:
            item = decisions[number]
            original = bank[number]
            require(item["status"] == status and item["reason"], number)
            require(item["license"] == original.get("license") and
                    item["license_url"] == original.get("license_url"), number)
            if status != "unavailable":
                require(item["author"] and item["url"] and item["license_url"], number)
    receipts = json.loads((DOC / "bake.json").read_text())
    used, files = set(), set()
    for name, material in receipts.items():
        path = OUT / (name+".tres")
        mat = path.read_text()
        require(len(material["size"]) == 2 and 0 < min(material["size"]) <= max(material["size"]) <= 2048, name)
        x, y = material["metres"]
        scale = f"uv1_scale = Vector3({1/x:.9f}, {1/y:.9f}, 1)"
        require(scale in mat and f'normal_scale = {material["normal"]}' in mat, name)
        require(set(material["maps"]) == {"color", "nor_gl", "arm"}, name)
        for key in ["roughness_texture_channel = 1", "ao_texture_channel = 0", "normal_enabled = true",
                    "ao_enabled = true", "roughness = 1.0"]:
            require(key in mat.splitlines(), (name,key))
        for source, (number, role, digest) in material["inputs"].items():
            require(number in LIVE and role in {"color","gl","r","ao","arm","mask"}, source)
            require(any(f["path"] == source and f["sha256"] == digest
                        for f in bank[number]["files"]), source)
            used.add(number)
        for role, record in material["maps"].items():
            file = OUT / name / (name+"_"+role+".jpg")
            require(file == ROOT / record["file"] and sha(file) == record["sha256"], file)
            require("res://"+record["file"] in mat, name)
            files.add(file)
    for number, item in decisions.items():
        derivatives = {k for k,d in receipts.items() if any(v[0]==number for v in d["inputs"].values())}
        require(derivatives == set(item["derivatives"]), number)
    require(used == LIVE, used ^ LIVE)
    for filename, digest in info["glazing"].items():
        scene = OUT / "glazing" / filename
        require(sha(scene) == digest and filename in ("glass.jpg","glow.jpg"), filename)
        files.add(scene)
    require(len(files) == 38 and set(OUT.rglob("*.jpg")) == files, "runtime maps")
    require(len({sha(p) for p in files}) == len(files), "duplicate runtime map")
    for path in sorted(files):
        sidecar = Path(str(path)+".import").read_text().splitlines()
        for setting in ["compress/mode=2","mipmaps/generate=true","process/normal_map_invert_y=false",
                        "compress/normal_map="+("1" if "_nor_gl." in path.name else "0")]:
            require(setting in sidecar, (setting,path.name))
        require(any(s.startswith("path.etc2=") for s in sidecar), path)
    require(len(info["interior_sha256"]) == 117, "Part 01/02 asset inventory")
    for path, digest in info["interior_sha256"].items():
        require(sha(ROOT/path) == digest, path)
    print("NBZ_PART03_SOURCES_PASS")
    return files


def check_package(apk, files):
    with zipfile.ZipFile(apk) as z:
        require(z.testzip() is None, "corrupt APK")
        entries = set(z.namelist())
        require(len(entries)==len(z.namelist()), "duplicate archive entry")
        require("assets/scenes/main.tscn.remap" in entries, "game entry")
        require({f.split("/")[1] for f in entries if f.startswith("lib/") and f.endswith(".so")}
                == {"arm64-v8a"}, "ABI")
        for path in entries:
            require(not re.search(r"(?i)asset_inbox|(^|/)staging/|^assets/(docs|tools|tests)/|"
                                  r"\.(zip|keystore|jks|pem|pfx|p12|apk|glb|gltf|jpg|hdr)$", path),path)
        for file in files:
            meta = Path(str(file)+".import").read_text()
            target = re.search(r'^path\.etc2="res://([^"]+)"',meta,re.M)[1]
            require("assets/"+target in entries, target)
            require(z.getinfo("assets/"+target).file_size > 64, target)
        for file in (ROOT / "assets/third_party/polyhaven").rglob("*.jpg"):
            require(any("/"+file.name+"-" in n and n.endswith(".etc2.ctex") for n in entries), file)
        require("assets/assets/fonts/OFL.txt" in entries and "assets/assets/GODOT_LICENSE.txt" in entries
                and "assets/assets/EXTERIOR_CC0.txt" in entries, "licenses")
        require(z.read("assets/assets/EXTERIOR_CC0.txt") == (ROOT/"assets/EXTERIOR_CC0.txt").read_bytes(),
                "CC0 notice content")
        require(sum(".gltf-" in n and n.endswith(".scn") for n in entries)==18, "Parts 01–02")
        require(not any(re.search("grass_medium_02|bush_dry_a|industrial_caged_sconce|modular_pipes|birchwood|winter_evening",p,re.I) for p in entries),"staged content")
    print("NBZ_PART03_APK_PASS")


if __name__ == "__main__":
    maps = check()
    if len(sys.argv)>1:
        check_package(sys.argv[1],maps)
