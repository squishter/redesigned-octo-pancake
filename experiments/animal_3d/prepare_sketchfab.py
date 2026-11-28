"""Package CC-BY rigged animals downloaded from Sketchfab (glTF binary export).

Downloads need a Sketchfab account's API token: GET
https://api.sketchfab.com/v3/models/<uid>/download returns a signed `glb` URL.
Save each file as DIR/<uid>.glb, then:

    python3 experiments/animal_3d/prepare_sketchfab.py --downloads DIR --out assets/animals/models

The unlit projector reads only base color, so normal, occlusion, emissive and
metallic-roughness textures are dropped, and the binary is compacted to the
buffer views still in use. Ground-shadow cards are removed. Geometry, skins
and clips are unchanged. Credits for each model are in assets/animals/CREDITS.md.
"""

import argparse
import json
import struct
from pathlib import Path

MODELS = {
    # out name: (uid, nodes to drop)
    "sketchfab_african_penguin.glb": ("9e59070815fe451d93398e2ebdb9bb92", []),
    "sketchfab_flamingo.glb": ("1e3177972173413c9533f59395bd4910", []),
    "sketchfab_giraffe.glb": ("522c042aad9f4348a74c2985ec3f99f9", ["Circle_0"]),
    "sketchfab_seahorse.glb": ("a803bd39df534becb587453c27a0a9a9", []),
}


def read_glb(path):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + length]), data[28 + length:]


def write_glb(path, document, binary):
    binary.extend(b"\x00" * (-len(binary) % 4))
    document["buffers"] = [{"byteLength": len(binary)}]
    payload = json.dumps(document, separators=(",", ":")).encode()
    payload += b" " * (-len(payload) % 4)
    path.write_bytes(
        struct.pack("<4sII", b"glTF", 2, 28 + len(payload) + len(binary))
        + struct.pack("<II", len(payload), 0x4E4F534A) + payload
        + struct.pack("<II", len(binary), 0x004E4942) + bytes(binary)
    )


def strip_textures(document):
    for material in document.get("materials", []):
        for key in ("normalTexture", "occlusionTexture", "emissiveTexture"):
            material.pop(key, None)
        material.get("pbrMetallicRoughness", {}).pop("metallicRoughnessTexture", None)
        material.pop("extensions", None)
    used = sorted({m["pbrMetallicRoughness"]["baseColorTexture"]["index"]
                   for m in document.get("materials", [])
                   if "baseColorTexture" in m.get("pbrMetallicRoughness", {})})
    texture_map = {old: new for new, old in enumerate(used)}
    textures = [document["textures"][i] for i in used]
    image_ids = sorted({t["source"] for t in textures})
    image_map = {old: new for new, old in enumerate(image_ids)}
    for texture in textures:
        texture["source"] = image_map[texture["source"]]
    document["textures"] = textures
    document["images"] = [document["images"][i] for i in image_ids]
    for material in document.get("materials", []):
        pbr = material.get("pbrMetallicRoughness", {})
        if "baseColorTexture" in pbr:
            pbr["baseColorTexture"]["index"] = texture_map[pbr["baseColorTexture"]["index"]]
    for key in ("textures", "images"):
        if not document[key]:
            document.pop(key)


def compact(document, binary):
    """Keep only buffer views that accessors or images still use."""
    used = sorted({a["bufferView"] for a in document["accessors"] if "bufferView" in a}
                  | {i["bufferView"] for i in document.get("images", []) if "bufferView" in i})
    view_map = {}
    views = []
    out = bytearray()
    for old in used:
        view = dict(document["bufferViews"][old])
        start = view.get("byteOffset", 0)
        chunk = binary[start:start + view["byteLength"]]
        out.extend(b"\x00" * (-len(out) % 4))
        view["byteOffset"] = len(out)
        view["buffer"] = 0
        out.extend(chunk)
        view_map[old] = len(views)
        views.append(view)
    for item in document["accessors"] + document.get("images", []):
        if "bufferView" in item:
            item["bufferView"] = view_map[item["bufferView"]]
    document["bufferViews"] = views
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--downloads", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    for out_name, (uid, drop) in MODELS.items():
        document, binary = read_glb(args.downloads / (uid + ".glb"))
        for node in document["nodes"]:
            if node.get("name") in drop:
                node.pop("mesh", None)
                node.pop("skin", None)
                node["name"] += "_dropped"
        strip_textures(document)
        binary = compact(document, binary)
        write_glb(args.out / out_name, document, binary)
        print(out_name, len(binary) // 1024, "KiB")


if __name__ == "__main__":
    main()
