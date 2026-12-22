# Awakened Hunters (Roblox Idle-RPG)

Ein Idle-Action-RPG für Roblox in Seitenansicht (Sidescroller-Kamera):
Dein Hunter kämpft automatisch gegen Gegnerwellen, sammelt Gold, besiegt Bosse,
beschwört Waffen und steigt in stärkere Klassen auf (Verwandlung mit Aura).

## Features
- **Seitliche 2D-Kamera**: Der Held läuft nur links/rechts und kann springen.
- **Auto-Kampf**: Grundangriff + Skills werden automatisch eingesetzt (AUTO-Knopf).
- **Riesige Schadenszahlen** (1.23K, 4.56M, 7.89B, 1.00T, 2.50aa ...), Krits in Rot.
- **Stages + Bosse**: 10 Gegner, danach ein Boss mit 30-Sekunden-Timer.
- **5 Welten**: Grasland, Lavahöhle, Kerker, Schattenreich, Himmelsthron (Wechsel alle 10 Stages).
- **Upgrades mit Gold**: Angriff, Leben, Krit-Chance, Krit-Schaden, Angriffstempo (Knopf gedrückt halten = mehrfach kaufen).
- **Waffen-Beschwörung mit Edelsteinen**: 17 Waffen in 6 Seltenheiten, mit Ausrüstungseffekt und Besitzeffekt. Duplikate erhöhen das Waffenlevel.
- **7 Klassen mit Klassenaufstieg** und je einem neuen Skill:
  Novize-Jäger → Klingenläufer → Sturmjäger → Schattenschnitter → Flammenherrscher → Sternenklinge → Leerenkaiser
- **Speichern** über DataStore, **Offline-Belohnung** (bis 8 Stunden).

## Ordnerstruktur

| Datei im Repo | Gehört in Roblox Studio nach | Typ |
|---|---|---|
| `src/shared/Config.luau` | ReplicatedStorage › **Shared** (Folder) › `Config` | ModuleScript |
| `src/shared/Stats.luau` | ReplicatedStorage › Shared › `Stats` | ModuleScript |
| `src/shared/NumberFormat.luau` | ReplicatedStorage › Shared › `NumberFormat` | ModuleScript |
| `src/server/GameServer/init.server.luau` | ServerScriptService › **GameServer** | Script |
| `src/server/GameServer/DataService.luau` | ServerScriptService › GameServer › `DataService` | ModuleScript (Kind von GameServer) |
| `src/server/GameServer/Arena.luau` | ServerScriptService › GameServer › `Arena` | ModuleScript (Kind von GameServer) |
| `src/server/GameServer/Visuals.luau` | ServerScriptService › GameServer › `Visuals` | ModuleScript (Kind von GameServer) |
| `src/client/GameClient/init.client.luau` | StarterPlayer › StarterPlayerScripts › **GameClient** | LocalScript |
| `src/client/GameClient/CameraController.luau` | … › GameClient › `CameraController` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/Effects.luau` | … › GameClient › `Effects` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/Hud.luau` | … › GameClient › `Hud` | ModuleScript (Kind von GameClient) |

## Schnellstart
`build/AwakenedHunters.rbxlx` in Roblox Studio öffnen und **Play** drücken. Alle Skripte sind schon drin.

### 2D-Sprites aktivieren
1. Spiel einmal in Studio speichern/veröffentlichen, dann im **Asset Manager** die 7 Bilder `Class1.png` … `Class7.png` hochladen.
2. Bei jedem Bild Rechtsklick › ID kopieren und in `ReplicatedStorage/Shared/SpriteData` oben eintragen.

Grafiken: LuizMelo (itch.io), CC0.

Datei neu bauen: `rojo build -o build/AwakenedHunters.rbxlx`

## Installation

### Weg A: Rojo (empfohlen, automatisch)
1. [Rojo](https://rojo.space) installieren (z. B. über Aftman/Rokit oder die VS-Code-Erweiterung) und das Rojo-Plugin in Roblox Studio installieren.
2. Im Repo-Ordner: `rojo serve`
3. In Roblox Studio ein neues **Baseplate**-Spiel öffnen → Rojo-Plugin → **Connect**.

### Weg B: Von Hand kopieren
1. Roblox Studio → neues **Baseplate**-Spiel.
2. Die Objekte wie in der Tabelle oben anlegen (Namen müssen **genau** stimmen) und den Inhalt der Dateien hineinkopieren.

### Danach
- **Speichern aktivieren**: Game Settings › Security › *Enable Studio Access to API Services* (dafür muss das Spiel einmal veröffentlicht sein).
- **Play** drücken.

## Balancing anpassen
Alle Zahlen (Gegner-HP, Gold, Kosten, Klassen, Skills, Waffen, Welten) stehen in `src/shared/Config.luau`.

## 3D-Modelle (Anime-Skins, Gegner, Deko)

Die Modelle werden mit Blender per Skript erzeugt (`blender/`), fertige Dateien liegen in `assets/`:
- `assets/hunters/Class1.fbx` … `Class7.fbx` – Anime-Skins der 7 Klassen
- `assets/world/Enemies_<Welt>.fbx` – Gegner + Boss pro Welt
- `assets/world/Decor_<Welt>.fbx` – Deko pro Welt
- `assets/previews/` – Vorschaubilder

### In Roblox Studio einbauen
1. Game Settings › Avatar › **R15** einstellen.
2. In ReplicatedStorage einen Ordner **Assets** anlegen, darin die Ordner **Hunters**, **Enemies**, **Decor**.
3. Jede FBX mit **Datei › 3D importieren** laden und das erzeugte Modell verschieben und umbenennen:
   - `Class1.fbx` → `Assets/Hunters/Class1` (usw. bis Class7)
   - `Enemies_Grasland.fbx` → `Assets/Enemies/Grasland`
   - `Decor_Grasland.fbx` → `Assets/Decor/Grasland`
   - Weltnamen: `Grasland`, `Lavahoehle`, `Kerker`, `Schattenreich`, `Himmelsthron`
4. Wenn Skins oder Gegner falsch herum stehen: am Ordner **Assets** das Attribut `RotationFixY` (Zahl) auf `180` setzen.

Fehlen die Modelle, nutzt das Spiel automatisch einfache Blöcke.

### Modelle neu erzeugen
```
blender -b -P blender/build_hunters.py
blender -b -P blender/build_world.py
```
