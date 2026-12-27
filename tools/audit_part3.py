"""Offline audit of the five v0.1.4 Stage 01 source packs. No network or game import.

Archive checks use the standard library. The full audit additionally needs Pillow
with WebP and the pinned Godot editor. See docs/part03/source_audit.md.
"""
import argparse
import hashlib
import io
import json
import math
import os
from pathlib import Path
import re
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import zipfile


# Independent owner registry, specification 1.0 §4. Never learn these from the ZIP.
PACKS = {
    "03_SNOW_ROADS_ICE": (42716981, "8ed1df542348d76477f2ae143a114f3d98d3a961c5aece9ea984d8ef670aa2ec"),
    "04_ARCHITECTURE_PBR": (49088684, "95618d389a4fbc081ab33c1e28b79aeea9ffc75dcd66dff6fba19eab5a2d6a36"),
    "05_VEGETATION_FOREST": (10805186, "b252dd63367094d3ac18ea214bc6a49ebdce1b24526150b5b8850d33bf01aa38"),
    "07_BUILDINGS_UTILITIES": (7660840, "13495a370170a20da4fc40420b9bbb132ec6a9cdd02e3cb6065b4b74a1d00f84"),
    "08_HDRI_PROCEDURAL": (8467139, "8c88fd4c94b4f32ebaf79dc05e12b4905fb797e793b4e501c8124a1bdf42ad15"),
}
DOCUMENTS = {
    "README_RU.txt", "MANIFEST.json", "MASTER_MANIFEST.json", "SOURCES.txt",
    "LICENSES/LICENSES.txt", "LICENSES/CC0-1.0.txt", "PROCEDURAL_79-85_RU.txt",
    "QA_GODOT.txt", "SHA256SUMS.txt",
}
PAYLOAD = {".jpg", ".png", ".gltf", ".glb", ".bin", ".hdr"}
ROOT = Path(__file__).resolve().parents[1]


def require(ok, label):
    if not ok:
        raise ValueError(label)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def local(name):
    require(re.fullmatch(r"[\w./-]+", name, re.ASCII) and
            all(part not in ("", ".", "..") for part in name.split("/")), f"Unsafe path {name!r}")
    return name


def read_zip(raw):
    """Check the complete central directory before opening even a manifest."""
    with zipfile.ZipFile(io.BytesIO(raw)) as pack:
        entries = pack.infolist()
        require(len(entries) <= 80 and sum(i.file_size for i in entries) < 50_000_000, "ZIP limits")
        names = set()
        for i in entries:
            name = local(i.filename)
            mode = i.external_attr >> 16
            require(name == i.orig_filename and name.casefold() not in names, name)
            names.add(name.casefold())
            require(name in DOCUMENTS or (name.startswith("assets/") and Path(name).suffix in PAYLOAD), name)
            require(stat.S_IFMT(mode) in (0, stat.S_IFREG) and not mode & 0o111, name)
            require(0 < i.file_size < 10_000_000 and not i.flag_bits & 1, name)
        bad = pack.testzip()
        require(bad is None, f"CRC {bad}")
        files = {i.filename: pack.read(i) for i in entries}
    require(DOCUMENTS <= files.keys(), "Incomplete pack documentation")
    lines = files["SHA256SUMS.txt"].decode().splitlines()
    listed = {name: digest for digest, name in (line.split("  ", 1) for line in lines)}
    require(len(lines) == len(listed) and listed.keys() == files.keys() - {"SHA256SUMS.txt"}, "SHA list")
    for name, digest in listed.items():
        data = files[name]
        require(not zipfile.is_zipfile(io.BytesIO(data)), f"Nested ZIP {name}")
        actual = sha(data)
        require(actual == digest, f"{name}: expected {digest}, got {actual}")
    return files


def read_pack(path, part, size, digest):
    require(path.is_file() and not path.is_symlink() and path.stat().st_size < 50_000_000,
            f"{path.name}: missing, symlink or too large")
    raw = path.read_bytes()
    actual = sha(raw)
    require(len(raw) == size and actual == digest,
            f"{path.name}: expected {size} bytes / {digest}, got {len(raw)} bytes / {actual}")
    files = read_zip(raw)
    manifest = json.loads(files["MANIFEST.json"])
    master = json.loads(files["MASTER_MANIFEST.json"])
    require(manifest["part"] == part and manifest["payload_root"] == "assets/", part)
    require(manifest["assets"] == [a for a in master["assets"] if a["part"] == part], part)
    assets = [a for a in manifest["assets"] if a["files"]]
    require(manifest["asset_count"] == len(assets), part)
    expected = set()
    for asset in assets:
        require(asset["license"] == "CC0-1.0" and asset["authors"] and asset["license_url"], asset["id"])
        for item in asset["files"]:
            name = "assets/" + local(item["path"])
            data = files[name]
            require(name not in expected and len(data) == item["bytes"] and sha(data) == item["sha256"], name)
            if "source_md5" in item:
                require(hashlib.md5(data, usedforsecurity=False).hexdigest() == item["source_md5"], name)
            expected.add(name)
    require(expected == files.keys() - DOCUMENTS, part + " payload")
    info = {"part": part, "name": path.name, "bytes": size, "sha256": actual, "entries": len(files),
            "uncompressed_bytes": sum(map(len, files.values())),
            "documents": {n: sha(files[n]) for n in sorted(DOCUMENTS)}}
    print(part, len(files), "entries,", len(assets), "assets")
    return info, files, master


def audit_archives(inbox):
    packs, raw, master = [], {}, None
    for suffix, (size, digest) in PACKS.items():
        path = inbox / f"NOWHERE_BELOW_ZERO_v0.1.4_PART_{suffix}.zip"
        part = "PART_" + suffix[:2]
        info, raw[part], records = read_pack(path, part, size, digest)
        require(master is None or master == records, part + " inconsistent master")
        packs.append(info)
        master = records
    assets = master["assets"]
    require(len(assets) == len({a["number"] for a in assets}) == 40, "Master inventory")
    missing = {a["number"] for a in assets if not a.get("files")}
    require(missing == {51, 56, 58, 60, 62, 65, 66, 68, 69, 71, 72, 73}, "Availability mismatch")
    for a in assets:
        if a["number"] == 65:
            require(a["status"] == "not_downloadable" and not a["license"], a["id"])
        elif a["number"] in missing:
            require(a["status"] == "authentication_required" and a["license"] == "CC-BY-4.0", a["id"])
        else:
            require(a["status"] == "downloaded" and a["part"] in raw, a["id"])
    master["archives"] = packs
    return master, raw


def write_source(raw, out):
    """Use only a new directory outside the project and never rewrite existing files."""
    out = out.resolve()
    require(not ROOT.is_relative_to(out) and not out.is_relative_to(ROOT), "Extract outside game tree")
    out.mkdir(mode=0o700, exist_ok=False)
    for part, files in raw.items():
        for name, data in files.items():
            target = out / part[-2:] / name
            target.parent.mkdir(parents=True, exist_ok=True)
            with target.open("xb") as writer:
                writer.write(data)


def decode(data, fmt):
    from PIL import Image
    with Image.open(io.BytesIO(data), formats=(fmt,)) as image:
        require(max(image.size) <= 2048, "Oversized image")
        image.load()
        return {"dimensions": list(image.size), "channels": image.mode, "extrema": image.getextrema()}


def unpack_gltf(files, entry):
    data = files[entry]
    refs = {entry}

    def local_file(uri):
        path = str(Path(entry).parent.joinpath(local(uri)).as_posix())
        refs.add(path)
        return files[path]

    if entry.endswith(".glb"):
        magic, version, length, size, kind = struct.unpack_from("<4sIII4s", data)
        require((magic, version, length, kind) == (b"glTF", 2, len(data), b"JSON"), entry)
        scene = json.loads(data[20:20+size])
        size_bin, tag = struct.unpack_from("<I4s", data, 20+size)
        blob = data[28+size:]
        require(tag == b"BIN\0" and len(blob) == size_bin and "uri" not in scene["buffers"][0], entry)
    else:
        scene = json.loads(data)
        blob = local_file(scene["buffers"][0]["uri"])

    require(scene["asset"]["version"] == "2.0" and len(scene["buffers"]) == 1 and
            len(blob) == scene["buffers"][0]["byteLength"], entry)
    for view in scene["bufferViews"]:
        start = view.get("byteOffset", 0)
        require(view["buffer"] == 0 and 0 <= start < start + view["byteLength"] <= len(blob), entry)
    images = []
    for image in scene["images"]:
        if "uri" in image:
            data = local_file(image["uri"])
            require(image["mimeType"] == "image/jpeg", image)
            images.append(decode(data, "JPEG"))
        else:
            require(image["mimeType"] == "image/webp" and image["bufferView"] >= 0, image)
            view = scene["bufferViews"][image["bufferView"]]
            start = view.get("byteOffset", 0)
            data = blob[start:start + view["byteLength"]]
            images.append({**decode(data, "WEBP"), "sha256": sha(data), "name": image["name"]})
    require(files.keys() == refs, f"{entry} missing or orphaned dependency")
    return scene, blob, images


def read_accessor(accessor, views, blob):
    # Deliberately restricted to the formats used by this pinned delivery.
    require(accessor["bufferView"] >= 0 and "sparse" not in accessor and
            not accessor.get("normalized", False), "Unexpected accessor")
    view = views[accessor["bufferView"]]
    fmt = {(5126, "VEC3"): "<3f", (5126, "VEC2"): "<2f", (5123, "SCALAR"): "<H"}
    unpacker = struct.Struct(fmt[accessor["componentType"], accessor["type"]])
    stride = view.get("byteStride", unpacker.size)
    start = accessor.get("byteOffset", 0)
    count = accessor["count"]
    require(count > 0 and stride >= unpacker.size and start >= 0 and
            start + stride * (count - 1) + unpacker.size <= view["byteLength"], "Accessor overrun")
    base = view.get("byteOffset", 0) + start
    values = [unpacker.unpack_from(blob, base + i*stride) for i in range(count)]
    require(all(math.isfinite(v) for row in values for v in row), "Non-finite vertex")
    for key, bound in (("min", min), ("max", max)):
        if key in accessor:
            actual = [bound(column) for column in zip(*values)]
            require(math.dist(actual, accessor[key]) < 1e-5, f"Accessor {key}")
    return values


def inspect_model(files, entry):
    scene, blob, images = unpack_gltf(files, entry)
    # Each source has one flat scene with a separate node for each mesh.
    require(scene["scene"] == 0 and len(scene["scenes"]) == 1 and
            sorted(scene["scenes"][0]["nodes"]) == list(range(len(scene["nodes"]))) and
            sorted(node["mesh"] for node in scene["nodes"]) == list(range(len(scene["meshes"]))), entry)
    arrays = [read_accessor(a, scene["bufferViews"], blob) for a in scene["accessors"]]
    maps = []
    for texture in scene["textures"]:
        source = texture.get("source")
        if source is None:
            source = texture["extensions"]["EXT_texture_webp"]["source"]
        require(0 <= source < len(images) and 0 <= texture["sampler"] < len(scene["samplers"]), entry)
        maps.append(images[source])
    issues = []
    for mat in scene["materials"]:
        pbr = mat["pbrMetallicRoughness"]
        bindings = [pbr["baseColorTexture"], mat["normalTexture"], pbr["metallicRoughnessTexture"]]
        if "emissiveTexture" in mat:
            bindings.append(mat["emissiveTexture"])
        require(all(0 <= b["index"] < len(maps) and b.get("texCoord", 0) == 0 for b in bindings), mat)
        if mat.get("alphaMode", "OPAQUE") != "OPAQUE" and "A" not in maps[bindings[0]["index"]]["channels"]:
            issues.append(mat["name"])
    triangles = flat = 0
    for mesh in scene["meshes"]:
        for prim in mesh["primitives"]:
            attrs = prim["attributes"]
            require(set(attrs) == {"POSITION", "NORMAL", "TEXCOORD_0"} and prim.get("mode", 4) == 4 and
                    all(0 <= k < len(arrays) for k in [*attrs.values(), prim["indices"]]) and
                    0 <= prim["material"] < len(scene["materials"]), mesh)
            vertices, normals, uv = (arrays[attrs[k]] for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
            require(len(vertices) == len(normals) == len(uv) and
                    all(abs(math.hypot(*n) - 1) < 1e-4 for n in normals), mesh["name"])
            indices = [i for i, in arrays[prim["indices"]]]
            require(len(indices) % 3 == 0 and max(indices) < len(vertices), mesh["name"])
            triangles += len(indices) // 3
            for i in range(0, len(indices), 3):
                (ax, ay), (bx, by), (cx, cy) = (uv[j] for j in indices[i:i+3])
                flat += abs((bx-ax)*(cy-ay) - (by-ay)*(cx-ax)) < 1e-12
    return {"triangles": triangles, "flat_uv_faces": flat, "accessors": len(arrays),
            "views": len(scene["bufferViews"]), "embedded": [im for im in images if "sha256" in im],
            "blend_without_alpha": issues}


def check_payload(inventory, raw, project):
    probes = {}
    for asset in inventory["assets"]:
        if not asset.get("files"):
            continue
        files = {item["path"]: raw[asset["part"]]["assets/" + item["path"]] for item in asset["files"]}
        for item in asset["files"]:
            path = item["path"]
            ext = Path(path).suffix
            if ext in {".jpg", ".png"}:
                texture = decode(files[path], "JPEG" if ext == ".jpg" else "PNG")
                require(texture["dimensions"] == item["dimensions"], path)
                item.update(texture)
            if ext not in {".glb", ".gltf", ".hdr"}:
                continue
            if ext == ".hdr":
                require(files[path].startswith(b"#?RADIANCE\n") and item["dimensions"] == [2048, 1024], path)
            else:
                model = inspect_model(files, path)
                require(asset["triangles"] == model["triangles"], path)
                asset["mesh_audit"] = model
            probes["res://assets/" + path] = asset
            # Copy only four complete models and two HDRIs into the isolated project.
            for name, data in files.items():
                target = project / "assets" / name
                target.parent.mkdir(parents=True, exist_ok=True)
                with target.open("xb") as writer:
                    writer.write(data)
    return probes


PROJECT = """config_version=5
[application]
config/name="NBZ isolate EX01"
config/features=PackedStringArray("4.8", "Mobile")
[rendering]
renderer/rendering_method="mobile"
renderer/rendering_method.mobile="mobile"
textures/vram_compression/import_etc2_astc=true
"""


def inspect_imports(inventory, raw, binary):
    version = subprocess.check_output([binary, "--version"], text=True, timeout=15).strip()
    pin = (ROOT / ".godot-version").read_text().strip().replace("-stable", ".stable")
    require(version == pin or version.startswith(pin + "."), version)
    require(not Path(tempfile.gettempdir()).resolve().is_relative_to(ROOT), "Choose TMPDIR outside project")
    with tempfile.TemporaryDirectory(prefix="nbz-ex01-") as tmp:
        project = Path(tmp) / "probe"
        project.mkdir()
        (project / "project.godot").write_text(PROJECT)
        shutil.copyfile(Path(__file__).with_suffix(".gd"), project / "audit_part3.gd")
        probes = check_payload(inventory, raw, project)
        environment = os.environ.copy()
        for key in ("XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME"):
            environment[key] = str(Path(tmp) / key)

        def run(*args):
            result = subprocess.run([binary, "--headless", "--path", str(project), *args], cwd=project,
                                    env=environment, text=True, stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT, timeout=300)
            for line in result.stdout.splitlines():
                if "WARNING:" in line:
                    print(line)
            require(result.returncode == 0 and not re.search(r"(?m)^\s*(SCRIPT ERROR|ERROR|Parse Error):",
                                                             result.stdout), result.stdout)
            return result.stdout

        run("--import")
        output = run("--script", "res://audit_part3.gd", "--", *probes)
        require("NBZ_PART03_SOURCE_IMPORT_PASS" in output.splitlines(), output)
        rows = json.loads(output.split("NBZ_SOURCE_RESULT ", 1)[1].splitlines()[0])
        require(probes.keys() == rows.keys(), "Godot probe list")
        for path, asset in probes.items():
            stats = rows[path]
            if "mesh_audit" in asset:
                model = asset["mesh_audit"]
                require(stats["triangles"] == model["triangles"] and stats["materials"], path)
                if model["blend_without_alpha"] or model["flat_uv_faces"] or stats["flat_uv_faces"] or stats["nonorthogonal"]:
                    print(f"STAGED quality issue #{asset['number']}:",
                          "blend without alpha", model["blend_without_alpha"],
                          "flat UV raw/imported", model["flat_uv_faces"], stats["flat_uv_faces"],
                          "nonorthogonal", stats["nonorthogonal"])
            asset["godot"] = stats
        inventory["engine"] = version
        print("NBZ_PART03_SOURCE_IMPORT_PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inbox", type=Path)
    parser.add_argument("--archives-only", action="store_true", help="Skip image, model and Godot checks")
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--extract-to", type=Path, help="New directory outside project")
    parser.add_argument("--inventory", type=Path, help="Write a new JSON file after a full audit")
    args = parser.parse_args()
    if args.archives_only and args.inventory:
        parser.error("--inventory requires full audit")
    inventory, raw = audit_archives(args.inbox)
    print("NBZ_PART03_ARCHIVES_PASS")
    if not args.archives_only:
        binary = shutil.which(args.godot)
        require(binary, "Godot editor not found")
        inspect_imports(inventory, raw, str(Path(binary).resolve()))
    if args.extract_to:
        write_source(raw, args.extract_to)
    if args.inventory:
        with args.inventory.open("x", encoding="utf-8") as output:
            json.dump(inventory, output, indent=2, ensure_ascii=False, allow_nan=False)
            output.write("\n")


if __name__ == "__main__":
    try:
        main()
    except (ImportError, ValueError, KeyError, OSError, IndexError, zipfile.BadZipFile, subprocess.SubprocessError) as exc:
        sys.exit(f"FAIL: {exc}")
