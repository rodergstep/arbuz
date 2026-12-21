#!/usr/bin/env python3
"""Find and download CC0 assets from Poly Haven (developer tool, never part of the game).

  python3 tools/fetch_cc0.py search textures bark
  python3 tools/fetch_cc0.py get textures <id> --res 2k
  python3 tools/fetch_cc0.py get models <id> --res 1k
  python3 tools/fetch_cc0.py get hdris <id> --res 2k

Files land in build/downloads/<id>/ and are checked against the published MD5.
Everything on Poly Haven is CC0; still add the asset to assets/models/CREDITS.md.
"""
import argparse
import hashlib
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://api.polyhaven.com"
HEADERS = {"User-Agent": "cc0-asset-fetch/1.0"}
OUT = Path(__file__).resolve().parent.parent / "build" / "downloads"
TEXTURE_MAPS = ("Diffuse", "nor_gl", "arm", "Displacement", "Alpha", "alpha", "Translucent", "translucent")


def fetch(url):
    if urllib.parse.urlparse(url).scheme != "https":
        sys.exit(f"refusing non-https URL: {url}")
    request = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def save(entry, folder, name):
    path = (folder / name).resolve()
    if not path.is_relative_to(folder.resolve()):
        sys.exit(f"refusing path outside the download folder: {name}")
    data = fetch(entry["url"])
    if entry.get("md5") and hashlib.md5(data).hexdigest() != entry["md5"]:
        sys.exit(f"checksum mismatch: {entry['url']}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    print(f"{len(data) // 1024:>7} KB  {path}")


def file_name(entry):
    return Path(urllib.parse.urlparse(entry["url"]).path).name


def search(kind, words):
    assets = json.loads(fetch(f"{API}/assets?type={kind}"))
    hits = []
    for asset_id, info in assets.items():
        text = " ".join([asset_id, info.get("name", ""), *info.get("tags", []), *info.get("categories", [])])
        if all(word.lower() in text.lower() for word in words):
            hits.append((info.get("download_count", 0), asset_id, info))
    for _, asset_id, info in sorted(hits, key=lambda hit: hit[0], reverse=True)[:40]:
        print(f"{asset_id:<36} {info.get('name', ''):<36} {', '.join(info.get('categories', []))}")
    print(f"{len(hits)} found")


def get(kind, asset_id, res):
    if not re.fullmatch(r"[A-Za-z0-9_\-]+", asset_id):
        sys.exit("bad asset id")
    files = json.loads(fetch(f"{API}/files/{asset_id}"))
    folder = OUT / asset_id
    try:
        if kind == "hdris":
            entry = files["hdri"][res]["hdr"]
            save(entry, folder, file_name(entry))
        elif kind == "models":
            entry = files["gltf"][res]["gltf"]
            save(entry, folder, file_name(entry))
            for name, part in entry.get("include", {}).items():
                save(part, folder, name)
        else:
            for role in TEXTURE_MAPS:
                formats = files.get(role, {}).get(res, {})
                entry = formats.get("jpg") or formats.get("png")
                if entry:
                    save(entry, folder, file_name(entry))
    except KeyError as missing:
        sys.exit(f"{asset_id}: no {missing} at {res}; try another --res")
    if not folder.exists():
        sys.exit(f"{asset_id}: nothing to download at {res}; try another --res")
    print(f"source: https://polyhaven.com/a/{asset_id} (CC0)")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("action", choices=["search", "get"])
    parser.add_argument("kind", choices=["textures", "models", "hdris"])
    parser.add_argument("terms", nargs="+", help="search words, or one asset id for get")
    parser.add_argument("--res", default="2k", choices=["1k", "2k", "4k"])
    args = parser.parse_args()
    if args.action == "search":
        search(args.kind, args.terms)
    else:
        get(args.kind, args.terms[0], args.res)


if __name__ == "__main__":
    main()
