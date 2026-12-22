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
- **Waffen-Beschwörung mit Edelsteinen**: 17 Waffen in 6 Seltenheiten, mit Ausrüstungseffekt und Besitzeffekt. Duplikate erhöhen das Waffenlevel. Stärkere Waffen haben Buffs (Krit, Skill-Schaden, Boss-Schaden, Leben), ab Episch auch einen Passiv-Effekt.
- **7 Klassen mit Klassenaufstieg** und je einem neuen Skill:
  Novize-Jäger → Klingenläufer → Sturmjäger → Schattenschnitter → Flammenherrscher → Sternenklinge → Leerenkaiser
- **Animierte Pixel-Monster**: jede Welt hat eigene Gegner und einen eigenen Boss.
- **3 mythische Helden** (Robux): Ignar, Korund und Nerida, mit eigenem Aussehen und starkem Buff.
- **Tägliche Missionen** mit Edelsteinen als Belohnung (neu um 0 Uhr UTC).
- **Rangliste** (weltweit, nach höchster Stage) und **Spielerliste** des Servers mit Level, Macht und VIP-Stufe.
- **Macht**: eine Zahl für Schaden pro Sekunde und Leben. **VIP** richtet sich nach der Zahl gekaufter Pässe (1, 3, 6) und ist nur Anzeige.
- **Pixel-Hintergründe** mit Tiefenwirkung für alle 5 Welten.
- **Shop mit Robux**: Helden, 2x Gold, 2x EXP, 2x Edelsteine und Edelstein-Pakete.
- **Speichern** über DataStore, **Offline-Belohnung** (bis 8 Stunden).

## Ordnerstruktur

| Datei im Repo | Gehört in Roblox Studio nach | Typ |
|---|---|---|
| `src/shared/Config.luau` | ReplicatedStorage › **Shared** (Folder) › `Config` | ModuleScript |
| `src/shared/Stats.luau` | ReplicatedStorage › Shared › `Stats` | ModuleScript |
| `src/shared/NumberFormat.luau` | ReplicatedStorage › Shared › `NumberFormat` | ModuleScript |
| `src/shared/SpriteData.luau` | ReplicatedStorage › Shared › `SpriteData` | ModuleScript |
| `src/server/GameServer/init.server.luau` | ServerScriptService › **GameServer** | Script |
| `src/server/GameServer/DataService.luau` | ServerScriptService › GameServer › `DataService` | ModuleScript (Kind von GameServer) |
| `src/server/GameServer/Arena.luau` | ServerScriptService › GameServer › `Arena` | ModuleScript (Kind von GameServer) |
| `src/server/GameServer/Visuals.luau` | ServerScriptService › GameServer › `Visuals` | ModuleScript (Kind von GameServer) |
| `src/server/GameServer/Shop.luau` | ServerScriptService › GameServer › `Shop` | ModuleScript (Kind von GameServer) |
| `src/server/GameServer/Ranking.luau` | ServerScriptService › GameServer › `Ranking` | ModuleScript (Kind von GameServer) |
| `src/client/GameClient/init.client.luau` | StarterPlayer › StarterPlayerScripts › **GameClient** | LocalScript |
| `src/client/GameClient/Background.luau` | … › GameClient › `Background` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/CameraController.luau` | … › GameClient › `CameraController` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/Effects.luau` | … › GameClient › `Effects` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/Hud.luau` | … › GameClient › `Hud` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/SpriteController.luau` | … › GameClient › `SpriteController` | ModuleScript (Kind von GameClient) |
| `src/client/GameClient/EnemySprites.luau` | … › GameClient › `EnemySprites` | ModuleScript (Kind von GameClient) |

## Schnellstart
`build/AwakenedHunters.rbxlx` in Roblox Studio öffnen und **Play** drücken. Alle Skripte sind schon drin.

### 2D-Sprites
Die Bilder sind hochgeladen, die IDs stehen oben in `src/shared/SpriteData.luau` (7 Klassen, 3 Helden, Monster, Bosse, Hintergründe, Icons).

Grafiken: [LuizMelo](https://luizmelo.itch.io) (itch.io), CC0. Monster aus: Monsters Creatures Fantasy, Evil Wizard 1 bis 3, Medieval King Pack 2, teils umgefärbt.
- Mythische Helden: [chierit](https://chierit.itch.io), "Elementals" (Fire Knight, Crystal Mauler, Water Priestess), **CC BY 4.0**, angepasst. Die Nennung im Geschäft muss bleiben.
- Hintergründe (OpenGameArt, CC0): Forest of Illusion, Rocky Pass, GothicVania Church und Cemetery von ansimuz, Background Clouds And Mountains Parallax. Teils umgefärbt.
- Icons (OpenGameArt, CC0): 496 pixel art icons for medieval/fantasy RPG von 7Soul1

Bilder neu bauen: `build_monster_sprites.py`, `build_mythic_sprites.py`, `build_backgrounds.py`, `build_icons.py`, `build_promo.py` (Spiel-Icon und Titelbild) in `tools/`

Skripte in die Spieldatei übernehmen (ohne Rojo): `python tools/sync_build.py`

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

Ziel bis zum Endboss (Stage 10-10): kostenlos etwa 30 Stunden, mit allen drei Pässen und 3000 Edelsteinen etwa 6 Stunden, mit mythischem Helden dazu etwa 2,5 Stunden.
Nach Änderungen nachrechnen: `python tools/simulate_balance.py`. Das ist ein Rechenmodell (AUTO an, Upgrades laufend gekauft), echte Spieler weichen ab.

## Shop einrichten
Alle 9 Artikel sind auf create.roblox.com angelegt, die IDs stehen in `Config.Passes`, `Config.Heroes` und `Config.GemPacks`.

| Artikel | Robux |
|---|---|
| 2x Gold / 2x EXP / 2x Edelsteine | 199 / 199 / 299 |
| Ignar / Korund / Nerida | 639 / 559 / 719 |
| 500 / 1000 / 2500 Edelsteine | 99 / 179 / 399 |

Preise ändert man auf create.roblox.com (Monetarisierung), das Spiel zeigt sie automatisch. `Vorschlag` in der Config ist nur eine Notiz.

Solange eine ID 0 ist, zeigt das echte Spiel "Bald"; in Studio ist der Artikel zum Testen gratis.
Edelstein-Pakete sind gesperrt, wo Roblox bezahlte Zufallsgegenstände nicht erlaubt.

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

Die Modelle sind optional: Held und Gegner werden als Pixel-Sprites gezeigt.

### Modelle neu erzeugen
```
blender -b -P blender/build_hunters.py
blender -b -P blender/build_world.py
```
