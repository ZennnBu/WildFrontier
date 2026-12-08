#!/usr/bin/env python3
"""Import one rigged CC0 explorer and selected Quaternius wildlife GLBs."""
from __future__ import annotations
import json
import struct
import shutil
import zlib
import urllib.error
import urllib.request
import zipfile
from pathlib import Path
from urllib.parse import quote, unquote

BASE_CHARACTER_ZIP = "https://github.com/WaviestSun/atelier-packs/releases/download/packs-2/Universal-Base-Characters-Standard.zip"
ANIMAL_RAW = "https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/main/public/glb/animals_pack"
ROOT = Path("assets/imported_models")
USER_AGENT = "WildFrontier-CC0-Asset-Importer/1.4"
SAFE_CLIP_WORDS = ("idle", "walk", "run", "jog", "sprint", "jump", "swim", "fall", "land", "crouch", "crawl", "sit", "stand", "graze", "eat", "gallop")
BLOCKED_CLIP_WORDS = ("death", "hitreact", "attack", "kick", "bite", "strike", "combat")
ANIMAL_MODELS = {
    "deer": "Deer.glb",
    "fox": "Fox.glb",
    "wolf": "Wolf.glb",
    "elk": "Stag.glb",
    "alpaca": "Alpaca.glb",
    "bull": "Bull.glb",
    "cow": "Cow.glb",
    "donkey": "Donkey.glb",
    "horse": "Horse.glb",
    "husky": "Husky.glb",
    "shiba_inu": "ShibaInu.glb",
}

def fetch(url: str, destination: Path, max_bytes: int = 16 * 1024 * 1024) -> int:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    destination.parent.mkdir(parents=True, exist_ok=True)
    total = 0
    try:
        with urllib.request.urlopen(request, timeout=240) as response, destination.open("wb") as output:
            length = int(response.headers.get("Content-Length", "0") or 0)
            if length > max_bytes:
                raise RuntimeError(f"Asset exceeds configured limit ({length} bytes)")
            while True:
                block = response.read(1024 * 1024)
                if not block:
                    break
                total += len(block)
                if total > max_bytes:
                    raise RuntimeError("Asset exceeds configured limit while downloading")
                output.write(block)
    except Exception:
        destination.unlink(missing_ok=True)
        raise
    if total == 0:
        destination.unlink(missing_ok=True)
        raise RuntimeError(f"Empty asset download: {url}")
    return total

def glb_document(data: bytes) -> dict:
    if len(data) < 20 or data[:4] != b"glTF":
        raise RuntimeError("Invalid GLB header")
    _, version, declared_length = struct.unpack_from("<4sII", data, 0)
    if version != 2 or declared_length != len(data):
        raise RuntimeError("Unsupported or truncated GLB")
    offset = 12
    while offset < len(data):
        chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        payload = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == 0x4E4F534A:
            return json.loads(payload.decode("utf-8").rstrip(" \t\r\n\0"))
    raise RuntimeError("GLB JSON chunk missing")

def keep_locomotion_only(path: Path) -> list[str]:
    data = path.read_bytes()
    document = glb_document(data)
    offset = 12
    chunks = []
    kept_names = []
    while offset < len(data):
        chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        payload = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == 0x4E4F534A:
            parsed = json.loads(payload.decode("utf-8").rstrip(" \t\r\n\0"))
            safe = []
            for animation in parsed.get("animations", []):
                name = str(animation.get("name", ""))
                if not any(term in name.lower().replace("|", "_") for term in BLOCKED_CLIP_WORDS) and any(term in name.lower().replace("|", "_") for term in SAFE_CLIP_WORDS):
                    safe.append(animation)
                    kept_names.append(name)
            parsed["animations"] = safe
            payload = json.dumps(parsed, separators=(",", ":")).encode("utf-8")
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

def _png_chunk(kind: bytes, payload: bytes) -> bytes:
    import binascii
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", binascii.crc32(kind + payload) & 0xffffffff)

def write_fallback_png(path: Path, rgba: tuple[int, int, int, int]) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = b"\x00" + bytes(rgba)
    header = struct.pack(">IIBBBBB", 1, 1, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n"
    data += _png_chunk(b"IHDR", header)
    data += _png_chunk(b"IDAT", zlib.compress(raw))
    data += _png_chunk(b"IEND", b"")
    path.write_bytes(data)
    return len(data)

def import_base_character() -> tuple[Path, str, int]:
    zip_path = ROOT / "_base_characters.zip"
    fetch(BASE_CHARACTER_ZIP, zip_path, max_bytes=180 * 1024 * 1024)
    destination_dir = ROOT / "character" / "explorer"
    destination_dir.mkdir(parents=True, exist_ok=True)
    destination = destination_dir / "Explorer.glb"
    title = ""
    total = 0
    try:
        with zipfile.ZipFile(zip_path) as archive:
            names = [name for name in archive.namelist() if name.lower().endswith((".glb", ".gltf"))]
            excluded_parts = ("eyebrow", "hair", "eyes", "mouth", "nose", "shirt", "pants", "shoe", "boot", "glove", "accessory", "backpack", "helmet")
            full_body_names = [name for name in names if not any(part in Path(name).stem.lower() for part in excluded_parts)]
            full_body_names.sort(key=lambda name: (
                0 if name.lower().endswith(".glb") else 1,
                0 if "regular_male" in Path(name).stem.lower() else 1,
                0 if ("male" in Path(name).stem.lower() and "female" not in Path(name).stem.lower()) else 1,
                0 if "fullbody" in Path(name).stem.lower() else 1,
                name.lower(),
            ))
            print(f"Checking {len(full_body_names)} full-body character exports")
            archive_names = archive.namelist()
            for name in full_body_names:
                shutil.rmtree(destination_dir, ignore_errors=True)
                destination_dir.mkdir(parents=True, exist_ok=True)
                try:
                    data = archive.read(name)
                    document = glb_document(data) if name.lower().endswith(".glb") else json.loads(data.decode("utf-8"))
                    if not document.get("skins") or len(document.get("nodes", [])) < 10:
                        continue
                    title = Path(name).stem
                    if name.lower().endswith(".glb"):
                        destination.write_bytes(data)
                        total = len(data)
                    else:
                        destination = destination_dir / "Explorer.gltf"
                        destination.write_bytes(data)
                        total = len(data)
                        source_dir = Path(name).parent
                        copied = set()
                        resources = [(resource, True) for resource in document.get("buffers", [])]
                        resources += [(resource, False) for resource in document.get("images", [])]
                        for resource, required_buffer in resources:
                            uri = str(resource.get("uri", ""))
                            if not uri or uri.startswith("data:"):
                                continue
                            relative = Path(unquote(uri.replace("\\\\", "/")))
                            if ".." in relative.parts or relative.is_absolute():
                                raise RuntimeError("Unsafe external GLTF resource path")
                            expected = (source_dir / relative).as_posix()
                            source_name = expected if expected in archive_names else ""
                            if not source_name:
                                suffix = relative.as_posix().lower()
                                matches = [entry for entry in archive_names if entry.lower().endswith("/" + suffix)]
                                if not matches:
                                    matches = [entry for entry in archive_names if Path(entry).name.lower() == relative.name.lower()]
                                if matches:
                                    source_name = sorted(matches, key=lambda entry: (len(entry), entry.lower()))[0]
                            output_path = destination_dir / relative
                            output_path.parent.mkdir(parents=True, exist_ok=True)
                            if source_name:
                                if source_name not in copied:
                                    copied.add(source_name)
                                    payload = archive.read(source_name)
                                    output_path.write_bytes(payload)
                                    total += len(payload)
                            elif required_buffer:
                                raise RuntimeError(f"Missing GLTF buffer dependency: {expected}")
                            elif relative.suffix.lower() == ".png":
                                is_normal = "normal" in relative.name.lower()
                                total += write_fallback_png(output_path, (128, 128, 255, 255) if is_normal else (255, 255, 255, 255))
                                print(f"Created neutral fallback texture for missing image: {relative.name}")
                            else:
                                raise RuntimeError(f"Missing GLTF image dependency: {expected}")
                    break
                except (RuntimeError, KeyError, ValueError) as error:
                    print(f"Skipping character export {name}: {error}")
                    title = ""
                    total = 0
            if not title:
                raise RuntimeError("No complete rigged humanoid export found in base character pack")
            license_names = [name for name in archive_names if Path(name).name.lower() in {"license.txt", "license"}]
            if license_names:
                license_path = ROOT / "licenses" / "quaternius_base_characters_license.txt"
                license_path.parent.mkdir(parents=True, exist_ok=True)
                license_path.write_bytes(archive.read(license_names[0]))
    finally:
        zip_path.unlink(missing_ok=True)
    return destination, title, total

def main() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    character_path, character_title, character_bytes = import_base_character()
    manifest = {
        "provider": "Quaternius",
        "license": "CC0-1.0",
        "character": {
            "title": character_title,
            "scene": "res://" + character_path.as_posix(),
            "clips": ["idle", "walk", "run", "jump", "swim"],
            "rigged": True,
            "license": "CC0-1.0",
            "source": "https://quaternius.com/packs/universalbasecharacters.html",
        },
        "animals": {},
        "credits": "Quaternius 3D models, CC0 1.0",
    }
    total = character_bytes
    print(f"Imported rigged explorer base: {character_title} ({character_bytes / 1048576:.1f} MiB)")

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
