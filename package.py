"""Builds dist/Sakuga.zip, the file that goes in the game's mods folder."""

from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).parent
SOURCE = ROOT / "src"
TARGET = ROOT / "dist" / "Sakuga.zip"

TARGET.parent.mkdir(exist_ok=True)
with ZipFile(TARGET, "w", ZIP_DEFLATED) as archive:
    for path in sorted(SOURCE.rglob("*")):
        if path.is_file():
            # A fixed date, so the same sources always give the same file.
            entry = ZipInfo(path.relative_to(SOURCE).as_posix(), (2026, 1, 1, 0, 0, 0))
            entry.compress_type = ZIP_DEFLATED
            archive.writestr(entry, path.read_bytes())
print(TARGET.relative_to(ROOT), TARGET.stat().st_size, "bytes")
