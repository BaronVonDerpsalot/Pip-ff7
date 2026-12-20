#!/usr/bin/env python3
"""Pack Quaternius Medieval Village MegaKit .gltf pieces (CC0) into small .glb files for the game.

Usage: pack_glb.py <MegaKit glTF folder> <out folder> Piece1 Piece2 ...

Each piece's .gltf and .bin become one .glb. Textures are dropped (the toon shader paints walls, roofs and timber
itself, picked by the material names MI_Plaster, MI_RoundTiles, MI_WoodTrim ...), so the files stay small.
Only the Python standard library is used. THE-218.
"""
import json, struct, sys, os


def pack(src_dir: str, name: str, out_dir: str) -> int:
    g = json.load(open(os.path.join(src_dir, name + ".gltf")))
    binary = open(os.path.join(src_dir, g["buffers"][0]["uri"]), "rb").read()
    g.pop("images", None)
    g.pop("textures", None)
    g.pop("samplers", None)
    for m in g.get("materials", []):
        pbr = m.get("pbrMetallicRoughness", {})
        pbr.pop("baseColorTexture", None)
        pbr.pop("metallicRoughnessTexture", None)
        m.pop("normalTexture", None)
        m.pop("occlusionTexture", None)
        m.pop("emissiveTexture", None)
    g["buffers"] = [{"byteLength": len(binary)}]
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    binary += b"\0" * (-len(binary) % 4)
    total = 12 + 8 + len(js) + 8 + len(binary)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(binary), 0x004E4942) + binary
    open(os.path.join(out_dir, name + ".glb"), "wb").write(out)
    return total


if __name__ == "__main__":
    src, dst, names = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(dst, exist_ok=True)
    for n in names:
        print(n, pack(src, n, dst))
