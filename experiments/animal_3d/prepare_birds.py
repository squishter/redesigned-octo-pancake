"""Package Mesh2Motion's CC0 birds as single GLBs with their clips embedded.

Mesh2Motion ships each bird mesh and each animation as separate files, with
EXT_meshopt_compression and quantized attributes that Godot 4.7 rejects. Decode
every file first (`gltf-transform copy` then `gltf-transform dequantize`), then:

    python3 experiments/animal_3d/prepare_birds.py \
        --decoded DIR --out assets/animals/models

DIR holds the decoded `model.glb`, `variations/eagle.glb` and
`animations/<clip>.glb`, mirroring Mesh2Motion's `static/assets/bird/`.

Clips are copied into each mesh by bone name. Only rotation channels are kept,
plus the hips translation (flight height). The clips key every bone's
translation at the base gull's bone lengths; applied to the eagle they would
squash its longer wing bones away from its skin. Death and Rest Pose are left
out (a death clip and the spread T-pose).
"""

import argparse
import json
import struct
from pathlib import Path

CLIPS = {
    "idle": "Idle",
    "walk": "Walk",
    "hop": "Hop",
    "flap": "Flap",
    "glide": "Glide",
    "take-off": "Take_Off",
    "land": "Land",
}
MODELS = {"model.glb": "m2m_gull.glb", "variations/eagle.glb": "m2m_eagle.glb"}
KEEP_TRANSLATION = {"root", "hips"}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
BYTES = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}


def read_glb(path):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    document = json.loads(data[20:20 + length])
    binary = bytearray(data[28 + length:]) if len(data) > 28 + length else bytearray()
    return document, binary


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


def copy_accessor(source, source_binary, index, target, target_binary):
    accessor = dict(source["accessors"][index])
    view = source["bufferViews"][accessor["bufferView"]]
    element = SIZES[accessor["type"]] * BYTES[accessor["componentType"]]
    stride = view.get("byteStride") or element
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    packed = b"".join(
        source_binary[start + i * stride:start + i * stride + element] for i in range(accessor["count"])
    )
    target_binary.extend(b"\x00" * (-len(target_binary) % 4))
    target["bufferViews"].append(
        {"buffer": 0, "byteOffset": len(target_binary), "byteLength": len(packed)}
    )
    target_binary.extend(packed)
    accessor["bufferView"] = len(target["bufferViews"]) - 1
    accessor.pop("byteOffset", None)
    target["accessors"].append(accessor)
    return len(target["accessors"]) - 1


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--decoded", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    clips = {name: read_glb(args.decoded / "animations" / (name + ".glb")) for name in CLIPS}
    for source_name, out_name in MODELS.items():
        document, binary = read_glb(args.decoded / source_name)
        # The meshes need no extensions Godot lacks once decoded.
        for key in ("extensionsUsed", "extensionsRequired"):
            document.pop(key, None)
        for material in document.get("materials", []):
            material.pop("extensions", None)
        nodes = {node.get("name"): i for i, node in enumerate(document["nodes"])}
        document["animations"] = []
        for name, (clip, clip_binary) in clips.items():
            source_animation = clip["animations"][0]
            animation = {"name": CLIPS[name], "channels": [], "samplers": []}
            for channel in source_animation["channels"]:
                bone = clip["nodes"][channel["target"]["node"]].get("name")
                path = channel["target"]["path"]
                if bone not in nodes or path == "scale":
                    continue
                if path == "translation" and bone not in KEEP_TRANSLATION:
                    continue
                sampler = source_animation["samplers"][channel["sampler"]]
                animation["samplers"].append({
                    "input": copy_accessor(clip, clip_binary, sampler["input"], document, binary),
                    "output": copy_accessor(clip, clip_binary, sampler["output"], document, binary),
                    "interpolation": sampler.get("interpolation", "LINEAR"),
                })
                animation["channels"].append({
                    "sampler": len(animation["samplers"]) - 1,
                    "target": {"node": nodes[bone], "path": path},
                })
            document["animations"].append(animation)
        write_glb(args.out / out_name, document, binary)
        print(out_name, len(document["animations"]), "clips")


if __name__ == "__main__":
    main()
