"""Verify the offline Poly Haven source inventory before import or export."""
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/third_party/polyhaven"
DOC = ROOT / "docs/part01"
IDS = {"covered_car", "dry_branches_medium_01", "industrial_wall_lamp",
       "metal_trash_can", "painted_wooden_bench", "cardboard_box_01",
       "metal_stool_02", "wooden_broom", "signal_flashlight"}


def require(ok, value):
    if not ok:
        raise ValueError(f"Invalid Part 01 asset: {value}")


def check(pack):
    manifest = json.loads((DOC / "manifest.json").read_text())
    require(manifest["part"] == 1 and len(manifest["assets"]) == 9, "inventory")
    require({a["id"] for a in manifest["assets"]} == IDS, "id")
    count = 0
    for a in manifest["assets"]:
        key = a["id"]
        require(a["license"] == "CC0-1.0" and a["authors"] and
                a["source"] == f"https://polyhaven.com/a/{key}", key)
        entry = Path(a["entry"])
        require(entry == Path("models", a["category"], key, key + ".gltf"), entry)
        base = pack / entry.parent if pack else ASSETS / key
        deps = set()
        for f in a["files"]:
            rel = Path(f["path"]).relative_to(entry.parent)
            require(".." not in rel.parts and rel not in deps, rel)
            data = (base / rel).read_bytes()
            require(len(data) == f["size"] and
                    hashlib.sha256(data).hexdigest() == f["sha256"], rel)
            deps.add(rel)
            count += 1
        g = json.loads((base / entry.name).read_text())
        uris = [item["uri"] for item in g["images"] + g["buffers"]]
        require(all(":" not in u and "\\" not in u for u in uris), key)
        require({Path(entry.name), *map(Path, uris)} == deps, key)
        for buf in g["buffers"]:
            require((base / buf["uri"]).stat().st_size == buf["byteLength"], key)
        tris = 0
        for mesh in g["meshes"]:
            for primitive in mesh["primitives"]:
                require(primitive.get("mode", 4) == 4, key)
                tris += g["accessors"][primitive["indices"]]["count"] // 3
        require(tris == a["mesh_triangle_count"], key)
        print(key, tris, "triangles", len(g["materials"]), "materials")
    print(f"PASS: {count} files, 9 models, SHA-256, license metadata, local glTF dependencies")


if __name__ == "__main__":
    check(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
