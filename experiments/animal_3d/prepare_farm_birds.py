"""Package CC0 OpenGameArt animals from the cc0-monsters mirror: the Kelgar
rooster and hen (by Cestmir Dammer) with their textures, and Snabisch's rabbit.

Sources are OpenGameArt's "Rooster (Animated)" and "Chicken (animated)",
mirrored with converted GLBs in https://github.com/oosawak/cc0-monsters
(`files/converted/rooster-animated/rooster.glb`,
`files/converted/chicken-animated/chickenv2.glb`, and the original zips under
`files/opengameart/`). The converted GLBs keep the rigs, clips and UVs but lost
the diffuse textures, so this re-attaches each zip's diffuse UV texture
(downscaled to 1024 px) as the base color of every UV-mapped material:

    python3 experiments/animal_3d/prepare_farm_birds.py --mirror DIR --out assets/animals/models

DIR is a checkout of the mirror. The hen's GLB also carries an unskinned
duplicate lower body (node "Cylinder", a hidden helper in the .blend) that
would stay behind when she moves; it is dropped.
"""

import argparse
import io
import json
import struct
import zipfile
from pathlib import Path

from PIL import Image

BIRDS = {
    "kelgar_rooster.glb": (
        "files/converted/rooster-animated/rooster.glb",
        "files/opengameart/rooster-animated/rooster.zip",
        "textures/Rooster-UV.png",
        [],
    ),
    "kelgar_hen.glb": (
        "files/converted/chicken-animated/chickenv2.glb",
        "files/opengameart/chicken-animated/chicken_0.zip",
        "textures/UV-Texture.png",
        ["Cylinder"],
    ),
    # Snabisch's CC0 rabbit (OpenGameArt "Rabbit"): colors come from its
    # materials, so no texture; drop its flat ground-shadow card.
    "snabisch_rabbit.glb": ("files/converted/rabbit-0/rabbit.glb", None, None, ["Plane"]),
}


def read_glb(path):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + length]), bytearray(data[28 + length:])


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


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--mirror", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    for out_name, (glb, archive, texture, drop) in BIRDS.items():
        document, binary = read_glb(args.mirror / glb)
        for index, node in enumerate(document["nodes"]):
            if node.get("name") in drop:
                node.pop("mesh", None)
                node["name"] = node["name"] + "_dropped"
        if archive is None:
            write_glb(args.out / out_name, document, binary)
            print(out_name, "untextured; dropped", drop)
            continue
        image = Image.open(io.BytesIO(zipfile.ZipFile(args.mirror / archive).read(texture))).convert("RGB")
        image.thumbnail((1024, 1024), Image.LANCZOS)
        png = io.BytesIO()
        image.save(png, "PNG", optimize=True)
        binary.extend(b"\x00" * (-len(binary) % 4))
        document["bufferViews"].append(
            {"buffer": 0, "byteOffset": len(binary), "byteLength": len(png.getvalue())}
        )
        binary.extend(png.getvalue())
        document["images"] = [
            {"bufferView": len(document["bufferViews"]) - 1, "mimeType": "image/png", "name": out_name[:-4]}
        ]
        document["samplers"] = [{"magFilter": 9729, "minFilter": 9987}]
        document["textures"] = [{"source": 0, "sampler": 0}]
        textured = set()
        for mesh in document["meshes"]:
            for primitive in mesh["primitives"]:
                if "TEXCOORD_0" in primitive["attributes"] and "JOINTS_0" in primitive["attributes"]:
                    textured.add(primitive.get("material", 0))
        for index in textured:
            pbr = document["materials"][index].setdefault("pbrMetallicRoughness", {})
            pbr["baseColorTexture"] = {"index": 0}
            pbr["baseColorFactor"] = [1, 1, 1, 1]
        write_glb(args.out / out_name, document, binary)
        print(out_name, "textured materials:", [document["materials"][i]["name"] for i in sorted(textured)])


if __name__ == "__main__":
    main()
