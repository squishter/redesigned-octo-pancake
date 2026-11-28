"""Derive an albatross from the packaged Mesh2Motion gull (CC0).

No free rigged albatross was found, but the gull's rig and clips fit one: an
albatross is a gull-shaped seabird with much longer, narrower wings and dark
upper wings. The gull's bind pose is a flat T-pose with the wings along +-x,
so the wings can be reshaped in bind space without touching the clips:

- every vertex and wing bone beyond the shoulder (|x| > SHOULDER) moves out
  along x by STRETCH, and wing vertices move toward the wing-bone line in z
  by CHORD (narrower wings);
- wing bones' rest translations and every inverse bind matrix are rebuilt from
  the new bind positions, so skinning stays exact;
- wing vertices that used the gull's pale greys point at the darkest wing
  cell of the palette, which becomes a dark brown; the orange bill/legs and
  feet become the albatross' pinkish tones.

    python3 experiments/animal_3d/make_albatross.py \
        --gull assets/animals/models/m2m_gull.glb --out assets/animals/models/m2m_albatross.glb
"""

import argparse
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image

SHOULDER = 0.39
STRETCH = 1.7
CHORD = 0.7
DARK_WING = (58, 50, 46)
PALETTE = {(97, 97, 97): DARK_WING, (248, 184, 60): (236, 178, 160), (243, 110, 53): (214, 150, 140)}
PALE = {(229, 229, 229), (191, 191, 191), (227, 227, 227), (212, 212, 212), (255, 255, 255)}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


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


def accessor_rows(document, binary, index):
    """Float32 accessor as an (count, n) array plus a writer back into binary."""
    accessor = document["accessors"][index]
    assert accessor["componentType"] == 5126
    view = document["bufferViews"][accessor["bufferView"]]
    n = SIZES[accessor["type"]]
    stride = view.get("byteStride") or n * 4
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    rows = np.array([
        struct.unpack_from("<%df" % n, binary, start + i * stride) for i in range(accessor["count"])
    ])

    def write(values):
        for i, row in enumerate(values):
            struct.pack_into("<%df" % n, binary, start + i * stride, *row)
        if "min" in accessor:
            accessor["min"] = values.min(axis=0).tolist()
            accessor["max"] = values.max(axis=0).tolist()

    return rows, write


def reshape(points, wing_line):
    """Stretch wing points along x and pull them toward the wing-bone line in z."""
    out = points.copy()
    side = np.abs(points[:, 0]) > SHOULDER
    sign = np.sign(points[:, 0])
    out[side, 0] = sign[side] * (SHOULDER + (np.abs(points[side, 0]) - SHOULDER) * STRETCH)
    line_z = np.interp(np.abs(points[side, 0]), wing_line[:, 0], wing_line[:, 1])
    out[side, 2] = line_z + (points[side, 2] - line_z) * CHORD
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--gull", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    document, binary = read_glb(args.gull)
    skin = document["skins"][0]
    joints = skin["joints"]
    names = [document["nodes"][j]["name"] for j in joints]
    ibm, write_ibm = accessor_rows(document, binary, skin["inverseBindMatrices"])
    bind = np.array([np.linalg.inv(m.reshape(4, 4).T) for m in ibm])  # mesh-space bind globals
    chain = ["wing_2_L", "wing_3_L", "wing_4_L", "wing_5_L", "wing_tip_L"]
    wing_line = np.array([[bind[names.index(k)][0, 3], bind[names.index(k)][2, 3]] for k in chain])
    wing_line = wing_line[np.argsort(wing_line[:, 0])]
    new_bind = bind.copy()
    new_bind[:, :3, 3] = reshape(bind[:, :3, 3], wing_line)
    write_ibm(np.array([np.linalg.inv(m).T.reshape(16) for m in new_bind]))
    parents = {child: index for index, node in enumerate(document["nodes"]) for child in node.get("children", [])}
    for k, node_index in enumerate(joints):
        parent = parents.get(node_index)
        if parent not in joints or not names[k].startswith("wing"):
            continue
        local = np.linalg.inv(new_bind[joints.index(parent)]) @ new_bind[k]
        document["nodes"][node_index]["translation"] = local[:3, 3].tolist()
    primitive = document["meshes"][0]["primitives"][0]
    positions, write_positions = accessor_rows(document, binary, primitive["attributes"]["POSITION"])
    uvs, write_uvs = accessor_rows(document, binary, primitive["attributes"]["TEXCOORD_0"])
    image_info = document["images"][0]
    view = document["bufferViews"][image_info["bufferView"]]
    start = view.get("byteOffset", 0)
    palette = Image.open(io.BytesIO(bytes(binary[start:start + view["byteLength"]]))).convert("RGB")
    pixels = np.array(palette)
    height, width = pixels.shape[:2]

    def color_at(uv):
        return tuple(int(c) for c in pixels[min(height - 1, int(uv[1] * height)), min(width - 1, int(uv[0] * width))])

    dark_uv = next(uv for uv in uvs if color_at(uv) == (97, 97, 97))
    for i, (point, uv) in enumerate(zip(positions, uvs)):
        if abs(point[0]) > SHOULDER and color_at(uv) in PALE and point[1] > 0.45:
            uvs[i] = dark_uv
    write_uvs(uvs)
    write_positions(reshape(positions, wing_line))
    for old, new in PALETTE.items():
        pixels[np.all(pixels == old, axis=-1)] = new
    png = io.BytesIO()
    Image.fromarray(pixels).save(png, "PNG", optimize=True)
    binary.extend(b"\x00" * (-len(binary) % 4))
    document["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(png.getvalue())})
    binary.extend(png.getvalue())
    image_info["bufferView"] = len(document["bufferViews"]) - 1
    image_info["name"] = "albatross-palette"
    write_glb(args.out, document, binary)
    span = reshape(positions, wing_line)[:, 0]
    print("wingspan", round(float(span.max() - span.min()), 2), "from", round(float(np.ptp(positions[:, 0])), 2))


if __name__ == "__main__":
    main()
