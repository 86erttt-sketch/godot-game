"""Audit shipped assets or all 12 entries in an unpacked Part 02 pack."""
import hashlib
import json
from pathlib import Path
import sys

from check_part1 import ASSETS, ROOT

OPTIONAL = {"sofa_02", "cassette_player", "vintage_radio_transceiver"}
DOC = ROOT / "docs/part02"


def require(ok, value):
    if not ok:
        raise ValueError(f"Invalid Part 02 asset: {value}")


def check(pack=None):
    raw = (DOC / "manifest.json").read_bytes()
    records = json.loads(raw)
    ids = {a["id"] for a in records["assets"]}
    require(records["part"] == 2 and len(ids) == 12 and ids > OPTIONAL, "inventory")
    if pack:
        require(raw == (pack / "manifest.json").read_bytes(), "source manifest")
    total = 0
    for model in records["assets"]:
        key = model["id"]
        require(model["license"] == "CC0-1.0" and model["authors"] and
                model["source"] == "https://polyhaven.com/a/" + key, key)
        entry = Path(model["entry"])
        require(entry == Path("models", model["category"], key, key + ".gltf"), entry)
        if key in OPTIONAL and not pack:
            require(not (ASSETS / key).exists(), key)
            continue
        folder = pack / entry.parent if pack else ASSETS / key
        files = set()
        for f in model["files"]:
            path = Path(f["path"]).relative_to(entry.parent)
            require(".." not in path.parts and path not in files, path)
            data = (folder / path).read_bytes()
            require(len(data) == f["size"] and hashlib.sha256(data).hexdigest() == f["sha256"], path)
            files.add(path.as_posix())
        scene = json.loads((folder / entry.name).read_bytes())
        uris = {item["uri"] for item in scene["images"] + scene["buffers"]}
        require(files == {entry.name, *uris}, key)
        require(not any(scene.get(k) for k in ("animations", "skins", "cameras", "extensionsRequired")), key)
        for buf in scene["buffers"]:
            require((folder / buf["uri"]).stat().st_size == buf["byteLength"], key)
        for mat in scene["materials"]:
            idx = mat["pbrMetallicRoughness"]["metallicRoughnessTexture"]["index"]
            require("_arm_" in scene["images"][scene["textures"][idx]["source"]]["uri"], key)
            require(mat.get("occlusionTexture", {}).get("index", idx) == idx, key)
        tris = 0
        for mesh in scene["meshes"]:
            for p in mesh["primitives"]:
                require(p.get("mode", 4) == 4, key)
                tris += scene["accessors"][p["indices"]]["count"] // 3
        require(tris == model["mesh_triangle_count"], key)
        total += len(files)
    require(total == (66 if pack else 45), total)
    print(f"PASS Part 02: {total} files, license, SHA-256, packed maps, glTF references and triangles")


if __name__ == "__main__":
    check(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
