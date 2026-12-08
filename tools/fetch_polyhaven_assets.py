#!/usr/bin/env python3
"""Download verified CC0 Poly Haven props and 1K PBR ground textures."""
from __future__ import annotations
import hashlib, json, urllib.error, urllib.request
from pathlib import Path
from urllib.parse import unquote, urlparse

API = "https://api.polyhaven.com"
USER_AGENT = "WildFrontier-AssetPipeline/1.1 (Godot Android game)"
ROOT = Path("assets/polyhaven")
MODELS = [
    "tree_stump_01", "tree_stump_02", "pine_roots", "fern_02",
    "grass_medium_01", "pine_sapling_medium", "fir_sapling_medium",
    "pine_sapling_small", "tree_small_02", "jacaranda_tree",
    "shrub_01", "shrub_02", "flower_gazania", "flower_ursinia",
    "flower_heliophila", "grass_medium_02",
]
BIOME_TERMS = {
    "forest": ("forest", "moss", "woodland", "ground"),
    "desert": ("sand", "desert", "dry soil", "dirt"),
    "snow": ("snow", "ice", "frost"),
    "autumn": ("forest", "leaf", "soil", "ground"),
    "swamp": ("mud", "wet", "marsh", "moss"),
}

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
    for resolution in ("1k", "2k", "4k", "8k"):
        formats = gltf.get(resolution)
        if isinstance(formats, dict) and isinstance(formats.get("gltf"), dict) and formats["gltf"].get("url"):
            return resolution, formats["gltf"]
    raise RuntimeError("No downloadable GLTF variant found")

def pick_texture_maps(files: dict):
    selected = {}
    for map_name in ("Diffuse", "Rough", "Normal"):
        variants = files.get(map_name)
        if not isinstance(variants, dict):
            continue
        resolution_data = variants.get("1k") or variants.get("2k")
        if not isinstance(resolution_data, dict):
            continue
        for fmt in ("jpg", "png", "exr"):
            record = resolution_data.get(fmt)
            if isinstance(record, dict) and record.get("url"):
                selected[map_name] = (fmt, record)
                break
    return selected

def choose_texture_assets():
    records = request_json(f"{API}/assets?t=textures")
    if not isinstance(records, dict):
        raise RuntimeError("Poly Haven texture catalog returned an invalid response")
    chosen = {}
    used = set()
    for biome, terms in BIOME_TERMS.items():
        ranked = []
        for asset_id, info in records.items():
            if asset_id in used or not isinstance(info, dict):
                continue
            searchable = " ".join([
                str(asset_id), str(info.get("name", "")),
                str(info.get("category", "")),
                " ".join(str(tag) for tag in info.get("tags", [])),
            ]).lower()
            score = sum(1 for term in terms if term in searchable)
            if score:
                ranked.append((score, str(asset_id)))
        ranked.sort(key=lambda item: (-item[0], item[1]))
        if ranked:
            asset_id = ranked[0][1]
            chosen[biome] = asset_id
            used.add(asset_id)
    return chosen

def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    manifest = {"provider": "Poly Haven", "license": "CC0", "assets": {}, "textures": {}}
    total = 0
    for slug in MODELS:
        try:
            files = request_json(f"{API}/files/{slug}")
            resolution, model_record = pick_model(files)
            folder = ROOT / slug
            model_name = Path(unquote(urlparse(model_record["url"]).path)).name or f"{slug}.gltf"
            model_path = folder / model_name
            total += download_file(model_record, model_path)
            for relative_name, record in model_record.get("include", {}).items():
                if isinstance(record, dict) and record.get("url"):
                    total += download_file(record, folder / safe_relative(relative_name))
            info = request_json(f"{API}/info/{slug}")
            manifest["assets"][slug] = {
                "name": info.get("name", slug), "resolution": resolution,
                "scene": f"res://{model_path.as_posix()}", "license": "CC0",
                "authors": info.get("authors", {}),
                "source": f"https://polyhaven.com/a/{slug}",
            }
            print(f"Downloaded model {slug} ({resolution})")
        except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, KeyError, ValueError) as error:
            print(f"Skipping model {slug}: {error}")

    try:
        for biome, slug in choose_texture_assets().items():
            try:
                files = request_json(f"{API}/files/{slug}")
                maps = pick_texture_maps(files)
                if "Diffuse" not in maps:
                    print(f"Skipping texture {slug}: no 1K diffuse map")
                    continue
                entry = {"name": slug, "biome": biome, "license": "CC0", "maps": {},
                         "source": f"https://polyhaven.com/a/{slug}"}
                for map_name, (fmt, record) in maps.items():
                    suffix = "normal" if map_name == "Normal" else map_name.lower()
                    destination = ROOT / "textures" / slug / f"{suffix}.{fmt}"
                    total += download_file(record, destination)
                    entry["maps"][map_name] = f"res://{destination.as_posix()}"
                manifest["textures"][slug] = entry
                print(f"Downloaded {biome} PBR texture {slug}: {', '.join(maps.keys())}")
            except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, KeyError, ValueError) as error:
                print(f"Skipping {biome} texture {slug}: {error}")
    except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, ValueError) as error:
        print(f"Texture catalog unavailable: {error}")

    if len(manifest["assets"]) < 3:
        raise SystemExit("Fewer than three Poly Haven models downloaded; refusing an incomplete pack.")
    manifest_path = ROOT / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Asset pack ready: {len(manifest['assets'])} models, {len(manifest['textures'])} PBR textures, {total / (1024 * 1024):.1f} MiB.")

if __name__ == "__main__":
    main()
