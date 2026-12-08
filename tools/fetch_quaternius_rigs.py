#!/usr/bin/env python3
"""Fetch a small, rigged Quaternius CC0 character/animal selection as engine-ready GLB."""
from __future__ import annotations
import json
import re
import struct
import urllib.request
from pathlib import Path
from urllib.parse import quote

DATASET = "https://huggingface.co/datasets/codepawl/quaternius-glb/resolve/main"
ROOT = Path("assets/imported_models")
USER_AGENT = "WildFrontier-CC0-Asset-Importer/1.0"
SAFE_CLIP_WORDS = ("idle", "walk", "run", "jog", "sprint", "jump", "swim", "fall", "land", "crouch", "crawl", "sit", "stand", "turn", "look", "graze", "eat")
ANIMAL_PACKS = {"ultimateanimatedanimals", "ultimateanimatedanimal"}
CHARACTER_PACKS = {"universalbasecharacters"}

def fetch(url: str, destination: Path) -> int:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    destination.parent.mkdir(parents=True, exist_ok=True)
    total = 0
    with urllib.request.urlopen(request, timeout=180) as response, destination.open("wb") as output:
        while True:
            block = response.read(1024 * 1024)
            if not block:
                break
            output.write(block)
            total += len(block)
    if total == 0:
        destination.unlink(missing_ok=True)
        raise RuntimeError(f"Empty download: {url}")
    return total

def safe_name(value: str) -> str:
    return re.sub(r"[^a-z0-9_-]+", "_", value.lower()).strip("_") or "asset"

def safe_clips(row: dict) -> list[str]:
    return [str(name) for name in row.get("clips", [])
            if any(word in str(name).lower() for word in SAFE_CLIP_WORDS)]

def strip_non_locomotion_clips(path: Path, allowed_names: list[str]) -> list[str]:
    """Keep only idle and locomotion clips in the delivered GLB."""
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        raise RuntimeError(f"Invalid GLB file: {path}")
    _, version, declared_length = struct.unpack_from("<4sII", data, 0)
    if version != 2 or declared_length != len(data):
        raise RuntimeError(f"Unsupported or truncated GLB: {path}")
    offset = 12
    chunks = []
    kept_names = []
    while offset < len(data):
        chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        payload = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == 0x4E4F534A:
            document = json.loads(payload.decode("utf-8").rstrip(" \t\r\n\0"))
            allowed = set(allowed_names)
            animations = document.get("animations", [])
            document["animations"] = [animation for animation in animations
                                      if str(animation.get("name", "")) in allowed]
            kept_names = [str(animation.get("name", "")) for animation in document["animations"]]
            payload = json.dumps(document, separators=(",", ":")).encode("utf-8")
            payload += b" " * ((4 - len(payload) % 4) % 4)
        chunks.append((chunk_type, payload))
    output = bytearray(struct.pack("<4sII", b"glTF", 2, 0))
    for chunk_type, payload in chunks:
        output.extend(struct.pack("<II", len(payload), chunk_type))
        output.extend(payload)
    struct.pack_into("<I", output, 8, len(output))
    path.write_bytes(output)
    return kept_names

def species_for(title: str) -> str:
    value = title.lower()
    aliases = {
        "deer": ("deer", "stag", "doe"), "elk": ("elk",),
        "moose": ("moose",), "rabbit": ("rabbit", "hare", "bunny"),
        "fox": ("fox",), "boar": ("boar",), "wolf": ("wolf",),
        "bear": ("bear",), "mountain_goat": ("goat", "ibex"),
        "bison": ("bison", "buffalo"), "lynx": ("lynx",),
    }
    for species, words in aliases.items():
        if any(word in value for word in words):
            return species
    return ""

def main() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    metadata_path = ROOT / "_metadata.jsonl"
    fetch(f"{DATASET}/metadata.jsonl", metadata_path)
    rows = []
    with metadata_path.open(encoding="utf-8") as source:
        for line in source:
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            if str(row.get("license", "")).upper() not in {"CC0", "CC0-1.0"} or not row.get("rigged"):
                continue
            engine_path = row.get("files", {}).get("engine")
            if engine_path:
                row["_engine_path"] = engine_path
                rows.append(row)

    animals = [r for r in rows if r.get("animated") and safe_clips(r) and str(r.get("kit_slug", "")).lower() in ANIMAL_PACKS]
    if not animals:
        animals = [r for r in rows if r.get("animated") and safe_clips(r) and "animal" in str(r.get("source_url", "")).lower()]
    if not animals:
        animals = [r for r in rows if r.get("animated") and safe_clips(r) and species_for(str(r.get("title", "")))]
    # Keep only the existing wildlife species; no unrelated creature packs.
    animals = [r for r in animals if species_for(str(r.get("title", "")))]
    characters = [r for r in rows if str(r.get("kit_slug", "")).lower() in CHARACTER_PACKS]
    if not characters:
        characters = [r for r in rows if "universalbasecharacters" in str(r.get("source_url", "")).lower()]

    if not animals:
        raise SystemExit("No rigged CC0 animal models found in the selected Quaternius pack.")
    if not characters:
        raise SystemExit("No rigged CC0 base humanoid model found in the selected Quaternius pack.")

    # Prefer a regular humanoid base mesh with a small mobile-friendly GLB.
    characters.sort(key=lambda r: (
        0 if "regular" in str(r.get("title", "")).lower() else 1,
        0 if "male" in str(r.get("title", "")).lower() else 1,
        int(r.get("engine_bytes", 10**12)),
        str(r.get("title", "")),
    ))
    selected_character = characters[0]
    selected_animals = sorted(animals, key=lambda r: str(r.get("title", "")))

    manifest = {
        "provider": "Quaternius",
        "license": "CC0-1.0",
        "dataset": "https://huggingface.co/datasets/codepawl/quaternius-glb",
        "character": {},
        "animals": {},
        "credits": "3D models by Quaternius, CC0 1.0",
    }
    total = 0

    def install(row: dict, category: str, key: str) -> dict:
        nonlocal total
        source_path = str(row["_engine_path"])
        relative = Path(source_path)
        destination = ROOT / category / safe_name(key) / (safe_name(str(row.get("title", key))) + ".glb")
        total += fetch(f"{DATASET}/{quote(source_path, safe='/')}", destination)
        clips = safe_clips(row)
        if row.get("animated"):
            clips = strip_non_locomotion_clips(destination, clips)
        result = {
            "title": str(row.get("title", key)),
            "scene": "res://" + destination.as_posix(),
            "clips": clips,
            "rigged": True,
            "license": "CC0-1.0",
            "source": str(row.get("source_url", "https://quaternius.com/")),
            "triangles": int(row.get("triangles", 0)),
        }
        print(f"Imported {category}/{key}: {result['title']} ({len(result['clips'])} locomotion/idle clips)")
        return result

    manifest["character"] = install(selected_character, "character", "explorer")
    for row in selected_animals:
        species = species_for(str(row.get("title", "")))
        key = species or safe_name(str(row.get("title", "")))
        if key in manifest["animals"]:
            continue
        manifest["animals"][key] = install(row, "animals", key)

    manifest_path = ROOT / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    metadata_path.unlink(missing_ok=True)
    print(f"Rig pack ready: 1 playable humanoid, {len(manifest['animals'])} animated animals, {total / 1048576:.1f} MiB.")

if __name__ == "__main__":
    main()
