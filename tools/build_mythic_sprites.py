"""Aufruf: python tools/build_mythic_sprites.py

Baut aus den Elementals-Paketen (chierit, chierit.itch.io, CC BY 4.0) je ein Bild pro mythischem Helden.
Quelle: AwakenedHunters/raw/Mythic, Ausgabe: AwakenedHunters/out/Mythic_<Held>.png,
dazu die Luau-Tabelle für SpriteData auf der Konsole.
"""
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW, OUT = ROOT / "raw/Mythic", ROOT / "out"
SIZE, PAD = 1024, 2
# Held: (Paket, Bilderordner je Animation)
HEROES = {
    "Fire": ("fire-knight", {"Idle": "01_idle", "Run": "02_run", "Attack1": "05_1_atk", "Attack2": "08_sp_atk", "Hit": "10_take_hit"}),
    "Crystal": ("crystal-mauler", {"Idle": "idle", "Run": "run", "Attack1": "1_atk", "Attack2": "sp_atk", "Hit": "take_hit"}),
    "Tide": ("water-priestess", {"Idle": "01_idle", "Run": "03_surf", "Attack1": "07_1_atk", "Attack2": "10_sp_atk", "Hit": "13_take_hit"}),
}
MAX_FRAMES = 16


def load(pack, folder):
    dirs = [d for d in (RAW / pack).rglob(folder) if d.is_dir()]
    assert len(dirs) == 1, (pack, folder, dirs)
    files = sorted(dirs[0].glob("*.png"), key=lambda p: int(re.search(r"(\d+)\.png$", p.name)[1]))
    if len(files) > MAX_FRAMES:  # lange Animationen gleichmäßig ausdünnen
        files = [files[round(i * (len(files) - 1) / (MAX_FRAMES - 1))] for i in range(MAX_FRAMES)]
    return [Image.open(f).convert("RGBA") for f in files]


for hero, (pack, anims) in HEROES.items():
    frames = {name: load(pack, folder) for name, folder in anims.items()}
    box = frames["Idle"][0].getbbox()
    center, feet = 144, box[3]  # alle Bilder sind 288 breit, die Figur steht in der Mitte
    atlas = Image.new("RGBA", (SIZE, SIZE))
    x = y = row = bottom = 0
    lines = []
    for name, images in frames.items():
        cells = []
        for img in images:
            b = img.getbbox()
            w, h = b[2] - b[0], b[3] - b[1]
            if x + w > SIZE:
                x, y, row = 0, y + row + PAD, 0
            assert y + h <= SIZE, hero + ": zu viele Bilder"
            atlas.paste(img.crop(b), (x, y))
            cells.append(f"{{ {x}, {y}, {w}, {h}, {center - b[0]}, {feet - b[1]} }}")
            x, row, bottom = x + w + PAD, max(row, h), max(bottom, y + h)
        lines.append(f"\t\t\t{name} = {{ {', '.join(cells)} }},")
    atlas.crop((0, 0, SIZE, bottom)).save(OUT / f"Mythic_{hero}.png")
    print(f"\t{hero} = {{\n\t\tStudsPerPixel = {7 / (feet - box[1]):.4f},\n\t\tAnims = {{\n" + "\n".join(lines) + "\n\t\t},\n\t},")
