#!/usr/bin/env python3
"""Fetch selected CC0 forest models from Poly Haven for Wild Frontier.

The downloader keeps GLTF dependencies beside each model, verifies MD5 hashes,
and writes a manifest consumed by the Godot runtime.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import urllib.error
import urllib.request
from pathlib import Path
from urllib.parse import unquote, urlparse

API = "https://api.polyhaven.com"
USER_AGENT = "WildFrontier-AssetPipeline/1.0 (Godot Android game)"
ROOT = Path("assets/polyhaven")
ASSETS = [
    "tree_stump_01",
    "tree_stump_02",
    "pine_roots",
    "fern_02",
    "grass_medium_01",
    "pine_sapling_medium",
    "fir_sapling_medium",
    "pine_sapling_small",
    "tree_small_02",
    "jacaranda_tree",
    "shrub_01",
    "shrub_02",
    "flower_gazania",
    "flower_ursinia",
    "flower_heliophila",
    "grass_medium_02",
]

def request_json(url: str):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=60) as response:
        return json.loads(response.read().decode("utf-8"))

def download_file(record: dict, destination: Path):
    url = record.get("url")
    if not url:
        raise RuntimeError(f"Missing download URL for {destination}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    digest = hashlib.md5()
    with urllib.request.urlopen(req, timeout=180) as response, destination.open("wb") as output:
        while True:
            block = response.read(1024 * 1024)
            if not block:
                break
            output.write(block)
            digest.update(block)
    expected = record.get("md5")
    if expected and digest.hexdigest().lower() != expected.lower():
        destination.unlink(missing_ok=True)
        raise RuntimeError(f"MD5 mismatch for {destination}")
    return destination.stat().st_size

def safe_relative(value: str) -> Path:
    clean = unquote(value).replace("\\", "/")
    parts = [part for part in clean.split("/") if part not in ("", ".", "..")]
    if not parts:
        raise RuntimeError(f"Unsafe/empty dependency path: {value}")
    return Path(*parts)

def pick_model(files: dict):
    gltf = files.get("gltf")
    if not isinstance(gltf, dict):
        raise RuntimeError("No GLTF files published for this model")
    for resolution in ("2k", "1k", "4k", "8k"):
        formats = gltf.get(resolution)
        if isinstance(formats, dict) and isinstance(formats.get("gltf"), dict) and formats["gltf"].get("url"):
            return resolution, formats["gltf"]
    raise RuntimeError("No downloadable GLTF variant found")

def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    manifest = {"provider": "Poly Haven", "license": "CC0", "assets": {}}
    total = 0
    for slug in ASSETS:
        try:
            files = request_json(f"{API}/files/{slug}")
            resolution, model_record = pick_model(files)
            folder = ROOT / slug
            model_name = Path(unquote(urlparse(model_record["url"]).path)).name or f"{slug}.gltf"
            model_path = folder / model_name
            total += download_file(model_record, model_path)
            dependencies = model_record.get("include", {})
            for relative_name, record in dependencies.items():
                if isinstance(record, dict) and record.get("url"):
                    total += download_file(record, folder / safe_relative(relative_name))
            info = request_json(f"{API}/info/{slug}")
            manifest["assets"][slug] = {
                "name": info.get("name", slug),
                "resolution": resolution,
                "scene": f"res://{model_path.as_posix()}",
                "license": "CC0",
                "authors": info.get("authors", {}),
                "source": f"https://polyhaven.com/a/{slug}",
            }
            print(f"Downloaded {slug} ({resolution})")
        except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, KeyError, ValueError) as error:
            print(f"Skipping {slug}: {error}")
    if len(manifest["assets"]) < 3:
        raise SystemExit("Fewer than three Poly Haven models downloaded; refusing to commit an incomplete pack.")
    manifest_path = ROOT / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Asset pack ready: {len(manifest['assets'])} models, {total / (1024 * 1024):.1f} MiB downloaded.")

if __name__ == "__main__":
    main()
