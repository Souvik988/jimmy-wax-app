"""Preserve supplied originals and encode full-composition runtime thumbnails."""
from pathlib import Path
from shutil import copy2
from PIL import Image

root = Path(__file__).resolve().parents[1]
source = Path(r"C:\Users\MSI\Downloads\prodoct")
master = root / "assets/master/discovery"
runtime = root / "assets/runtime/categories"
master.mkdir(parents=True, exist_ok=True)
runtime.mkdir(parents=True, exist_ok=True)
for original, semantic in {
    "polish.png": "category_polish_photo_v02",
    "care kit.png": "category_care_kit_photo_v02",
    "accesiorus.png": "category_accessories_photo_v02",
    "gift pack.png": "category_gift_pack_photo_v02",
}.items():
    copy2(source / original, master / f"{semantic}.png")
    with Image.open(source / original) as image:
        image.thumbnail((640, 640), Image.Resampling.LANCZOS)
        image.convert("RGB").save(runtime / f"{semantic}.webp", quality=88, method=6)
copy2(source / "mockup.png", master / "discovery_row_reference_v02.png")
print("Prepared four full-composition category images; preserved all five originals.")
