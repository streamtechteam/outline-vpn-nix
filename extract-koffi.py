import json
import struct
import sys
from pathlib import Path

resources = Path(sys.argv[1])
platform, filename = sys.argv[2:]

with (resources / "app.asar").open("rb") as archive:
    # ASAR prefixes its JSON header with two Chromium Pickle headers.
    _, header_size, _, json_size = struct.unpack("<4I", archive.read(16))
    entry = json.loads(archive.read(json_size))
    for component in ("output", "client", "electron", filename):
        entry = entry["files"][component]

    archive.seek(8 + header_size + int(entry["offset"]))
    addon = archive.read(entry["size"])
    if len(addon) != entry["size"] or not addon.startswith(b"\x7fELF"):
        raise ValueError(f"{filename} is not a complete ELF binary")

destination = resources / "koffi" / platform / "koffi.node"
destination.parent.mkdir(parents=True, exist_ok=True)
destination.write_bytes(addon)
