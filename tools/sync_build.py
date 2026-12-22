"""Aufruf: python tools/sync_build.py [Ordner für .rbxmx-Pakete]

Schreibt alle Skripte aus src/ in build/AwakenedHunters.rbxlx (ersetzt Rojo, falls es nicht installiert ist).
Mit Ordner-Angabe entstehen zusätzlich Shared.rbxmx, GameServer.rbxmx und GameClient.rbxmx,
die man in Studio per Rechtsklick > "Aus Datei einfügen" laden kann.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLACE = ROOT / "build/AwakenedHunters.rbxlx"
PARTS = {  # Name -> (Klasse, Ordner, Hauptdatei)
    "Shared": ("Folder", ROOT / "src/shared", None),
    "GameServer": ("Script", ROOT / "src/server/GameServer", "init.server.luau"),
    "GameClient": ("LocalScript", ROOT / "src/client/GameClient", "init.client.luau"),
}


def item(cls, name, source, ref, children=""):
    src = ""
    if source is not None:
        assert "]]>" not in source
        src = f'<string name="Source"><![CDATA[{source}]]></string>'
    return f'<Item class="{cls}" referent="{ref}"><Properties><string name="Name">{name}</string>{src}</Properties>{children}</Item>'


def subtree(name):
    cls, folder, main = PARTS[name]
    read = lambda p: p.read_text(encoding="utf-8-sig").replace("\r\n", "\n")
    kids = "".join(
        item("ModuleScript", p.stem, read(p), f"{name}_{p.stem}") for p in sorted(folder.glob("*.luau")) if p.name != main
    )
    return item(cls, name, read(folder / main) if main else None, name, kids)


def replace_item(text, name):
    """Findet das Item mit diesem Namen und tauscht es samt Kindern aus."""
    # CDATA ausblenden, damit Text in Skripten nicht mitgezählt wird
    masked = re.sub(r"<!\[CDATA\[.*?\]\]>", lambda m: " " * len(m.group()), text, flags=re.S)
    cls = PARTS[name][0]
    hits = list(re.finditer(rf'<Item class="{cls}"[^>]*>\s*<Properties>(?:(?!</Properties>).)*?<string name="Name">{name}</string>', masked, re.S))
    assert len(hits) == 1, (name, len(hits))
    start, depth = hits[0].start(), 0
    for m in re.finditer(r"<Item\b|</Item>", masked[start:]):
        depth += 1 if m.group() == "<Item" else -1
        if depth == 0:
            return text[:start] + subtree(name) + text[start + m.end() :]
    raise ValueError(name)


place = PLACE.read_text(encoding="utf-8")
for part in PARTS:
    place = replace_item(place, part)
PLACE.write_text(place, encoding="utf-8", newline="\n")
print("aktualisiert:", PLACE.name)
if len(sys.argv) > 1:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for part in PARTS:
        (out / f"{part}.rbxmx").write_text(f'<roblox version="4">{subtree(part)}</roblox>', encoding="utf-8", newline="\n")
        print("erzeugt:", out / f"{part}.rbxmx")
