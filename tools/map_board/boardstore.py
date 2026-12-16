#!/usr/bin/env python3
"""Map board storage: split a whole-board JSON into per-district database documents and back.

The board used to live in one db document, `board/main`, capped at 256 KiB by the artifact
platform. Since 2026-12-16 it is a collection `board`:

  board/index           {v: 2, seedv, props, updated}                  (small)
  board/r~<regionId>    {g, items, links, updated}   the region card, its district cards and every
                        link between districts or between scenes of different districts (gates)
  board/s~<parentId>    {g, items, links, updated}   the scenes of one district (or of a region card
                        directly, as in "Kept blockouts") and the links inside them
  board/<key>.2, .3 ... overflow parts of a group that grows past ~150 KiB (same `g`)

The same grouping is in board.html (`groupsOf`); keep the two in step.

Commands (all files are plain JSON; `docs` files are what `db_list board as_file` writes: one JSON
object per line with id, data, version):

  boardstore.py split   BOARD.json OUTDIR            write index.json and one <docid>.json per document
  boardstore.py join    DOCS.jsonl [OUT.json]        reassemble the whole board JSON from a db_list dump
  boardstore.py changed BOARD.json DOCS.jsonl OUTDIR write only the documents that differ from DOCS.jsonl,
                                                     plus manifest.json [{op, path, file, ifVersion}] for db_write_files
  boardstore.py counts  BOARD.json                   regions, districts, scenes, links, hand-set depth ranges
"""
import json, re, sys, os

MAXPART = 150_000  # bytes of JSON per document part; the platform cap is 262,144


def docid(key):
    return re.sub(r"[^A-Za-z0-9_\-.~:@+]", "_", key)


def groups_of(board):
    items = {i["id"]: i for i in board["items"]}

    def region_of(i):
        seen = 0
        while i.get("parent") and i["parent"] in items and seen < 10:
            i = items[i["parent"]]
            seen += 1
        return i["id"]

    def key_of_item(i):
        if i["type"] == "scene":
            return "s~" + (i.get("parent") or "none")
        return "r~" + region_of(i)

    g = {}

    def grp(k):
        return g.setdefault(k, {"items": [], "links": []})

    for i in board["items"]:
        grp(key_of_item(i))["items"].append(i)
    for l in board["links"]:
        a, b = items.get(l["a"]), items.get(l["b"])
        if not a or not b:
            k = "r~orphans"
        elif a["type"] == "scene" and b["type"] == "scene" and a.get("parent") == b.get("parent"):
            k = "s~" + (a.get("parent") or "none")
        else:
            k = "r~" + region_of(a)
        grp(k)["links"].append(l)
    return g


def pack(key, grp, updated):
    """Split one group into documents of at most MAXPART bytes. Returns {docid: body}."""
    parts, cur, size = [], {"items": [], "links": []}, 0
    for kind in ("items", "links"):
        for o in grp[kind]:
            n = len(json.dumps(o, separators=(",", ":")))
            if size + n > MAXPART and (cur["items"] or cur["links"]):
                parts.append(cur)
                cur, size = {"items": [], "links": []}, 0
            cur[kind].append(o)
            size += n
    parts.append(cur)
    out = {}
    for n, p in enumerate(parts):
        did = docid(key) if n == 0 else "%s.%d" % (docid(key), n + 1)
        out[did] = {"g": key, "items": p["items"], "links": p["links"], "updated": updated}
    return out


def split(board):
    docs = {}
    for k, grp in groups_of(board).items():
        docs.update(pack(k, grp, board.get("updated", 0)))
    docs["index"] = {"v": 2, "seedv": board.get("seedv", 1), "props": board.get("props", {}),
                     "updated": board.get("updated", 0)}
    return docs


def read_docs(path):
    out = {}
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if "id" in o and "data" in o:
            out[o["id"]] = o
    return out


def join(docs):
    """docs: {id: {data, version}} as from read_docs. Returns the whole board JSON."""
    idx = docs.get("index", {}).get("data", {})
    items, links, upd = {}, {}, idx.get("updated", 0)
    for did, o in sorted(docs.items()):
        d = o["data"]
        if "g" not in d:
            continue
        upd = max(upd, d.get("updated", 0))
        for i in d.get("items", []):
            items[i["id"]] = i
        for l in d.get("links", []):
            links[l["id"]] = l
    return {"v": 1, "seedv": idx.get("seedv", 1), "props": idx.get("props", {}), "updated": upd,
            "items": list(items.values()), "links": list(links.values())}


def canon(x):
    return json.dumps(x, sort_keys=True, separators=(",", ":"))


def counts(b):
    its = b["items"]
    sc = [i for i in its if i["type"] == "scene"]
    return {
        "regions": sum(i["type"] == "region" for i in its),
        "districts": sum(i["type"] == "district" for i in its),
        "scenes": len(sc),
        "links": len(b["links"]),
        "handSetDepth": sum(1 for i in sc if ((i.get("bo") or {}).get("depth") or {}).get("by") == "user"),
        "learnedDepth": sum(1 for i in sc if ((i.get("bo") or {}).get("depth") or {}).get("by") == "learned"),
        "lockedBlockouts": sum(1 for i in sc if (i.get("bo") or {}).get("lock")),
    }


def main(a):
    if len(a) < 2:
        print(__doc__)
        return 1
    cmd = a[0]
    if cmd == "split":
        board = json.load(open(a[1]))
        os.makedirs(a[2], exist_ok=True)
        docs = split(board)
        for did, body in docs.items():
            s = json.dumps(body, separators=(",", ":"))
            assert len(s) < 255_000, (did, len(s))
            open(os.path.join(a[2], did + ".json"), "w").write(s)
        print(len(docs), "documents,", max(len(json.dumps(b)) for b in docs.values()), "bytes largest")
    elif cmd == "join":
        b = join(read_docs(a[1]))
        if len(a) > 2:
            json.dump(b, open(a[2], "w"))
        print(counts(b))
    elif cmd == "changed":
        board = json.load(open(a[1]))
        have = read_docs(a[2])
        os.makedirs(a[3], exist_ok=True)
        man = []
        new = split(board)
        for did, body in new.items():
            old = have.get(did)
            strip = lambda d: {k: v for k, v in d.items() if k != "updated"}
            if old and canon(strip(old["data"])) == canon(strip(body)):
                continue
            f = did + ".json"
            open(os.path.join(a[3], f), "w").write(json.dumps(body, separators=(",", ":")))
            e = {"op": "set", "path": "board/" + did, "file": f}
            if old:
                e["ifVersion"] = old["version"]
            man.append(e)
        gone = [d for d in have if d not in new and d != "main"]
        json.dump({"write": man, "delete": ["board/" + d for d in gone]}, open(os.path.join(a[3], "manifest.json"), "w"), indent=1)
        print(len(man), "to write,", len(gone), "to delete")
    elif cmd == "counts":
        print(counts(json.load(open(a[1]))))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
