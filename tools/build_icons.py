"""Aufruf: python tools/build_icons.py

Baut das Icon-Blatt für Menü, Skills und Waffen.
Quelle: AwakenedHunters/raw/Icons ("496 pixel art icons for medieval/fantasy RPG" von 7Soul1, OpenGameArt, CC0)
Ausgabe: AwakenedHunters/out/Icons.png und die Luau-Tabelle für SpriteData.
"""
import colorsys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FILES = {p.stem.lower(): p for p in (ROOT / "raw/Icons").rglob("*.png")}
CELL, COLS = 36, 14
ICONS = {  # Name im Spiel: Datei oder (Datei, Farbton)
    "Upgrade": "S_Sword10", "Heroes": "S_Holy05", "Weapons": "W_Gold_Sword", "Ranking": "Ac_Medal01",
    "Shop": "I_Chest02", "Summon": "S_Light03", "Missions": "I_Scroll", "Players": "S_Buff10",
    "Gold": "I_GoldCoin", "Gem": "I_Sapphire", "Power": "S_Fire03", "Vip": "Ac_Medal04",
    "Atk": "S_Sword07", "Hp": "S_Holy01", "CritChance": "S_Bow09", "CritDmg": "S_Dagger04", "AtkSpeed": "S_Wind07",
    "slash": "S_Sword09", "whirl": "S_Water02", "thunder": "S_Thunder05", "rift": "S_Shadow05",
    "inferno": "S_Fire02", "starfall": "S_Light02", "void": "S_Shadow14",
    "PassGold": "I_GoldBar", "PassExp": "I_Book", "PassGems": "I_Diamond",
    "Pack1": "I_Sapphire", "Pack2": "I_Chest01", "Pack3": "I_Chest02",
    "Boss": "E_Bones03", "Kills": "W_Mace012",
    "rusty": "W_Sword013", "dagger": "W_Dagger003", "spear": "W_Spear001",
    "steel": "W_Sword011", "axe": "W_Axe001", "silver": "W_Spear006",
    "frost": "W_Sword018", "ember": "W_Sword020", "storm": "W_Spear011",
    "bloodmoon": "W_Axe011", "thunderfang": "W_Sword015", "ghost": "W_Sword019",
    "dragon": "W_Sword016", "starbreaker": "W_Gold_Sword", "hellfire": ("W_Sword014", 0.0),
    "voidfang": ("W_Sword021", 0.93), "eternity": ("W_Sword022", 0.5),
}


def tint(img, hue):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            v = max(r, g, b) / 255
            if a and v > 0.15:
                px[x, y] = tuple(int(c * 255) for c in colorsys.hsv_to_rgb(hue, 0.75 if v < 0.85 else 0.35, min(1, v * 1.25))) + (a,)
    return img


sheet = Image.new("RGBA", (COLS * CELL, -(-len(ICONS) // COLS) * CELL))
print("local ICON_COLS, ICON_CELL =", COLS, end=f", {CELL}\n")
print("local IconOrder = {\n\t" + ", ".join(f'"{n}"' for n in ICONS) + ",\n}")
for i, src in enumerate(ICONS.values()):
    name, hue = src if isinstance(src, tuple) else (src, None)
    img = Image.open(FILES[name.lower()]).convert("RGBA").crop((0, 0, 34, 34))
    if hue is not None:
        img = tint(img, hue)
    sheet.paste(img, (i % COLS * CELL + 1, i // COLS * CELL + 1))
sheet.save(ROOT / "out/Icons.png")
