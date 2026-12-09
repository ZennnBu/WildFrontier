#!/usr/bin/env python3
"""Download a checksum-verified, expanded CC0 environment pack with verified assets and a mobile-safe 1K-first workflow."""
from __future__ import annotations
import hashlib
import json
import re
import shutil
import urllib.error
import urllib.request
from pathlib import Path
from urllib.parse import unquote, urlparse

API = "https://api.polyhaven.com"
USER_AGENT = "WildFrontier-AssetPipeline/1.2 (Godot Android)"
ROOT = Path("assets/polyhaven")
MODELS = ["tree_stump_01", "pine_roots", "fern_02", "grass_medium_01", "tree_small_02", "shrub_01", "flower_gazania", "boulder_01", "rock_moss_set_01", "rock_07", "dead_tree_trunk_02", "dead_quiver_trunk", "tree_stump_02", "shrub_02", "shrub_03", "shrub_04", "namaqualand_boulder_04", "namaqualand_boulder_06", "namaqualand_cliff_01", "rock_moss_set_02", "pine_sapling_medium", "pine_sapling_small", "fir_sapling_medium", "jacaranda_tree", "flower_ursinia", "flower_heliophila", "tree_small_01", "tree_stump_03", "rock_moss_set_03", "boulder_02", "shrub_05", "dead_tree_trunk_01"]
MAX_SINGLE_FILE_BYTES = 16 * 1024 * 1024
MAX_ENVIRONMENT_PACK_BYTES = 700 * 1024 * 1024
BIOME_TERMS = {
    "forest": ("forest", "moss", "woodland"),
    "desert": ("sand", "desert", "sandstone", "drysoil"),
    "snow": ("snow", "ice", "frost"),
    "autumn": ("autumn", "fallenleaves", "forest", "leaf"),
    "swamp": ("mud", "marsh", "wetland", "swamp"),
}

def request_json(url: str):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=60) as response:
        return json.loads(response.read().decode("utf-8"))

def download_file(record: dict, destination: Path) -> int:
    url = record.get("url")
    if not url:
        raise RuntimeError(f"Missing download URL for {destination}")
    declared_size = int(record.get("size", 0) or 0)
    if declared_size > MAX_SINGLE_FILE_BYTES:
        raise RuntimeError(f"File exceeds mobile size limit ({declared_size} bytes)")
    destination.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    digest = hashlib.md5()
    total = 0
    try:
        with urllib.request.urlopen(req, timeout=180) as response, destination.open("wb") as output:
            content_length = int(response.headers.get("Content-Length", "0") or 0)
            if content_length > MAX_SINGLE_FILE_BYTES:
                raise RuntimeError(f"File exceeds mobile size limit ({content_length} bytes)")
            while True:
                block = response.read(1024 * 1024)
                if not block:
                    break
                total += len(block)
                if total > MAX_SINGLE_FILE_BYTES:
                    raise RuntimeError("Downloaded file exceeds mobile size limit")
                output.write(block)
                digest.update(block)
    except Exception:
        destination.unlink(missing_ok=True)
        raise
    expected = record.get("md5")
    if expected and digest.hexdigest().lower() != expected.lower():
        destination.unlink(missing_ok=True)
        raise RuntimeError(f"MD5 mismatch for {destination}")
    return total

def safe_relative(value: str) -> Path:
    clean = unquote(value).replace("\\", "/")
    parts = [part for part in clean.split("/") if part not in ("", ".", "..")]
    if not parts:
        raise RuntimeError(f"Unsafe dependency path: {value}")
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
        if map_name == "Normal" and not isinstance(variants, dict):
            variants = files.get("Nor_gl") or files.get("nor_gl") or files.get("NormalGL")
        if not isinstance(variants, dict):
            continue
        data = variants.get("1k") or variants.get("2k")
        if not isinstance(data, dict):
            continue
        for fmt in ("jpg", "png"):
            record = data.get(fmt)
            if isinstance(record, dict) and record.get("url"):
                selected[map_name] = (fmt, record)
                break
    return selected

def choose_texture_assets():
    records = request_json(f"{API}/assets?t=textures")
    if not isinstance(records, dict):
        raise RuntimeError("Poly Haven texture catalog returned invalid data")
    chosen = {}
    used = set()
    for biome, terms in BIOME_TERMS.items():
        ranked = []
        for asset_id, info in records.items():
            if asset_id in used or not isinstance(info, dict):
                continue
            searchable = " ".join([str(asset_id), str(info.get("name", "")), str(info.get("category", "")), " ".join(map(str, info.get("tags", [])))])
            tokens = set(re.findall(r"[a-z0-9]+", searchable.lower()))
            score = sum(1 for term in terms if term in tokens or term in searchable.lower().replace(" ", ""))
            if score:
                ranked.append((score, str(asset_id)))
        ranked.sort(key=lambda item: (-item[0], item[1]))
        if ranked:
            chosen[biome] = [asset_id for _, asset_id in ranked[:4]]
            used.update(chosen[biome])
    return chosen

def choose_additional_models():
    """Discover more relevant CC0 nature and environment models from Poly Haven."""
    try:
        records = request_json(f"{API}/assets?t=models")
    except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, ValueError):
        return []
    if not isinstance(records, dict):
        return []
    terms = (
        "tree", "plant", "rock", "boulder", "shrub", "fern", "grass",
        "flower", "stump", "log", "cliff", "mushroom", "bush", "stone",
        "wood", "forest", "cave", "house", "building", "furniture",
        "chair", "table", "lantern", "barrel", "crate", "chest", "bench",
    )
    ranked = []
    existing = set(MODELS)
    for asset_id, info in records.items():
        if asset_id in existing or not isinstance(info, dict):
            continue
        searchable = " ".join([
            str(asset_id), str(info.get("name", "")),
            str(info.get("category", "")),
            " ".join(map(str, info.get("tags", []))),
        ]).lower()
        score = sum(1 for term in terms if term in searchable)
        if score:
            ranked.append((score, str(asset_id)))
    ranked.sort(key=lambda item: (-item[0], item[1]))
    return [asset_id for _, asset_id in ranked[:60]]

def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    manifest = {"provider": "Poly Haven", "license": "CC0", "assets": {}, "textures": {}}
    total = 0
    discovered_models = choose_additional_models()
    model_queue = MODELS + discovered_models
    print(f"Checking {len(model_queue)} curated and discovered environment models")
    for slug in model_queue:
        if total >= MAX_ENVIRONMENT_PACK_BYTES:
            break
        staging = ROOT / ".staging" / slug
        final_folder = ROOT / slug
        shutil.rmtree(staging, ignore_errors=True)
        try:
            files = request_json(f"{API}/files/{slug}")
            resolution, model_record = pick_model(files)
            model_name = Path(unquote(urlparse(model_record["url"]).path)).name or f"{slug}.gltf"
            staged_model = staging / model_name
            asset_bytes = download_file(model_record, staged_model)
            for relative_name, record in model_record.get("include", {}).items():
                if isinstance(record, dict) and record.get("url"):
                    asset_bytes += download_file(record, staging / safe_relative(relative_name))
            if total + asset_bytes > MAX_ENVIRONMENT_PACK_BYTES:
                raise RuntimeError("Mobile environment pack budget reached")
            shutil.rmtree(final_folder, ignore_errors=True)
            final_folder.parent.mkdir(parents=True, exist_ok=True)
            staging.rename(final_folder)
            info = request_json(f"{API}/info/{slug}")
            total += asset_bytes
            manifest["assets"][slug] = {
                "name": info.get("name", slug), "resolution": resolution,
                "scene": f"res://{(final_folder / model_name).as_posix()}",
                "license": "CC0", "authors": info.get("authors", {}),
                "source": f"https://polyhaven.com/a/{slug}",
            }
            print(f"Downloaded {slug} ({asset_bytes / 1048576:.1f} MiB)")
        except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, KeyError, ValueError) as error:
            shutil.rmtree(staging, ignore_errors=True)
            print(f"Skipping model {slug}: {error}")

    try:
        for biome, slugs in choose_texture_assets().items():
            for slug in slugs:
                if total >= MAX_ENVIRONMENT_PACK_BYTES:
                    break
                try:
                    files = request_json(f"{API}/files/{slug}")
                    maps = pick_texture_maps(files)
                    if "Diffuse" not in maps:
                        continue
                    entry = {"name": slug, "biome": biome, "license": "CC0", "maps": {}, "source": f"https://polyhaven.com/a/{slug}"}
                    for map_name, (fmt, record) in maps.items():
                        if total >= MAX_ENVIRONMENT_PACK_BYTES:
                            break
                        suffix = "normal" if map_name == "Normal" else map_name.lower()
                        destination = ROOT / "textures" / slug / f"{suffix}.{fmt}"
                        try:
                            size = download_file(record, destination)
                        except RuntimeError as error:
                            print(f"Skipping {map_name} map for {slug}: {error}")
                            continue
                        if total + size > MAX_ENVIRONMENT_PACK_BYTES:
                            destination.unlink(missing_ok=True)
                            continue
                        total += size
                        entry["maps"][map_name] = f"res://{destination.as_posix()}"
                    if entry["maps"].get("Diffuse"):
                        manifest["textures"][slug] = entry
                        print(f"Downloaded {biome} texture set {slug}")
                except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, KeyError, ValueError) as error:
                    print(f"Skipping {biome} texture {slug}: {error}")
    except (urllib.error.HTTPError, urllib.error.URLError, RuntimeError, ValueError) as error:
        print(f"Texture catalog unavailable: {error}")

    if len(manifest["assets"]) < 2:
        raise SystemExit("Fewer than two environment models downloaded; refusing incomplete pack.")
    (ROOT / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Mobile environment pack ready: {len(manifest['assets'])} models, {len(manifest['textures'])} texture sets, {total / 1048576:.1f} MiB.")

if __name__ == "__main__":
    main()
