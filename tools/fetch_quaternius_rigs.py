#!/usr/bin/env python3
"""Import one rigged CC0 explorer and selected Quaternius wildlife GLBs."""
from __future__ import annotations
import json
import struct
import urllib.error
import urllib.request
from pathlib import Path
from urllib.parse import quote

HF_DATASET = "https://huggingface.co/datasets/codepawl/quaternius-glb/resolve/main"
ANIMAL_RAW = "https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/main/public/glb/animals_pack"
ROOT = Path("assets/imported_models")
USER_AGENT = "WildFrontier-CC0-Asset-Importer/1.3"
SAFE_CLIP_WORDS = ("idle", "walk", "run", "jog", "sprint", "jump", "swim", "fall", "land", "crouch", "crawl", "sit", "stand", "graze", "eat")
ANIMAL_MODELS = {
    "deer": "Deer.glb",
    "fox": "Fox.glb",
    "wolf": "Wolf.glb",
    "elk": "Stag.glb",
}

def fetch(url: str, destination: Path, max_bytes: int = 16 * 1024 * 1024) -> int:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    destination.parent.mkdir(parents=True, exist_ok=True)
    total = 0
    try:
        with urllib.request.urlopen(request, timeout=180) as response, destination.open("wb") as output:
            length = int(response.headers.get("Content-Length", "0") or 0)
            if length > max_bytes:
                raise RuntimeError(f"Asset exceeds mobile limit ({length} bytes)")
            while True:
                block = response.read(1024 * 1024)
                if not block:
                    break
                total += len(block)
                if total > max_bytes:
                    raise RuntimeError("Asset exceeds mobile limit while downloading")
                output.write(block)
    except Exception:
        destination.unlink(missing_ok=True)
        raise
    if total == 0:
        destination.unlink(missing_ok=True)
        raise RuntimeError(f"Empty asset download: {url}")
    return total

def keep_locomotion_only(path: Path) -> list[str]:
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        raise RuntimeError(f"Invalid GLB: {path}")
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
            safe = []
            for animation in document.get("animations", []):
                name = str(animation.get("name", ""))
                if any(term in name.lower() for term in SAFE_CLIP_WORDS):
                    safe.append(animation)
                    kept_names.append(name)
            document["animations"] = safe
            payload = json.dumps(document, separators=(",", ":")).encode("utf-8")
            payload += b" " * ((4 - len(payload) % 4) % 4)
        chunks.append((chunk_type, payload))
    output = bytearray(struct.pack("<4sII", b"glTF", 2, 0))
    for chunk_type, payload in chunks:
        output.extend(struct.pack("<II", len(payload), chunk_type))
        output.extend(payload)
    struct.pack_into("<I", output, 8, len(output))
    path.write_bytes(output)
    if not kept_names:
        raise RuntimeError(f"No idle or locomotion clips in {path.name}")
    return kept_names

def load_character_row(metadata_path: Path) -> dict:
    candidates = []
    with metadata_path.open(encoding="utf-8") as source:
        for line in source:
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            license_name = str(row.get("license", "")).upper()
            if license_name not in {"CC0", "CC0-1.0"} or not row.get("rigged"):
                continue
            pack = str(row.get("kit_slug", "")).lower()
            source_url = str(row.get("source_url", "")).lower()
            if pack == "universalbasecharacters" or "universalbasecharacters" in source_url:
                engine_path = row.get("files", {}).get("engine")
                if engine_path:
                    row["_engine_path"] = engine_path
                    candidates.append(row)
    if not candidates:
        raise RuntimeError("No rigged CC0 base explorer model found in model metadata")
    candidates.sort(key=lambda row: (
        0 if "regular" in str(row.get("title", "")).lower() else 1,
        0 if "male" in str(row.get("title", "")).lower() else 1,
        int(row.get("engine_bytes", 10**12)),
        str(row.get("title", "")),
    ))
    return candidates[0]

def main() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    metadata_path = ROOT / "_metadata.jsonl"
    fetch(f"{HF_DATASET}/metadata.jsonl", metadata_path, max_bytes=2 * 1024 * 1024)
    character_row = load_character_row(metadata_path)
    character_path = ROOT / "character" / "explorer" / "Explorer.glb"
    engine_path = str(character_row["_engine_path"])
    character_bytes = fetch(f"{HF_DATASET}/{quote(engine_path, safe='/')}", character_path)
    metadata_path.unlink(missing_ok=True)

    manifest = {
        "provider": "Quaternius",
        "license": "CC0-1.0",
        "character": {
            "title": str(character_row.get("title", "Explorer")),
            "scene": "res://" + character_path.as_posix(),
            "clips": ["idle", "walk", "run", "jump", "swim"],
            "rigged": True,
            "license": "CC0-1.0",
            "source": str(character_row.get("source_url", "https://quaternius.com/packs/universalbasecharacters.html")),
        },
        "animals": {},
        "credits": "Quaternius 3D models, CC0 1.0",
    }
    total = character_bytes
    print(f"Imported explorer base model: {manifest['character']['title']} ({character_bytes / 1048576:.1f} MiB)")

    for species, filename in ANIMAL_MODELS.items():
        destination = ROOT / "animals" / species / filename
        try:
            size = fetch(f"{ANIMAL_RAW}/{quote(filename)}", destination)
            clips = keep_locomotion_only(destination)
            manifest["animals"][species] = {
                "title": filename.removesuffix(".glb"),
                "scene": "res://" + destination.as_posix(),
                "clips": clips,
                "rigged": True,
                "license": "CC0-1.0",
                "source": "https://quaternius.com/packs/ultimateanimatedanimals.html",
            }
            total += size
            print(f"Imported {species}: {len(clips)} idle/locomotion clips retained ({size / 1048576:.2f} MiB)")
        except (urllib.error.URLError, RuntimeError, ValueError, KeyError) as error:
            print(f"Skipping {species}: {error}")

    if len(manifest["animals"]) < 3:
        raise SystemExit("Fewer than three animated wildlife models were imported.")
    (ROOT / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Rigged asset pack ready: 1 explorer, {len(manifest['animals'])} animals, {total / 1048576:.1f} MiB.")

if __name__ == "__main__":
    main()
