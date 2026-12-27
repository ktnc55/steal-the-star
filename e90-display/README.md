# E90-Display

Ladedruck und Wassertemperatur mit Balken und Höchstwert in BMW-Orange, auf einem
ESP32-S3 mit 1,9"-Display (LilyGO T-Display-S3).

![Vorschau](vorschau.png)

**Stand:** kompiliert für das T-Display-S3, aber noch nicht auf echter Hardware oder im Auto getestet.

## Passt es zum Auto?

- Eingestellt für E90 318d, Motor N47D20A, Erstzulassung 11/2008. Er sollte D-CAN haben.
- Etwa ab März 2007 (D-CAN): dafür ist der Code geschrieben.
- Ältere E90 (K-Line): noch nicht unterstützt.
- Ladedruck gibt es nur bei Turbomotoren. Ob das Steuergerät den Saugrohrdruck über
  Standard-OBD liefert, zeigt erst der Versuch am Auto.
- Der Standardwert endet bei 255 kPa absolut, also rund 1,5 bar Ladedruck. Am Anschlag
  zeigt das Display ein `>` vor der Zahl.
- Wasser wird unter 70 °C blau und ab 110 °C rot. Das sind Richtwerte, keine BMW-Grenzwerte.
- Für den Ladedruck ist keine Warnung aktiv. Alles einstellbar in `src/config.h`.

## Anschluss

| Von | Nach |
|---|---|
| OBD Pin 6 (CAN-H) | Transceiver CANH |
| OBD Pin 14 (CAN-L) | Transceiver CANL |
| OBD Pin 4/5 (Masse) | Masse von Wandler, Transceiver und ESP32 |
| 12 V geschaltet (Klemme 15), 1 A Sicherung | Kfz-Wandler 12 V auf 5 V |
| Wandler 5 V | ESP32 5V |
| ESP32 3V3 | Transceiver VCC |
| ESP32 GPIO 2 | Transceiver TXD |
| ESP32 GPIO 1 | Transceiver RXD |

- Den 120-Ohm-Abschlusswiderstand auf dem Transceiver-Modul entfernen; der Bus im Auto
  ist schon abgeschlossen.
- OBD Pin 16 führt Dauerplus und kann die Batterie leeren. Deshalb geschaltetes Plus nehmen.
- USB und Bordnetz nicht gleichzeitig anschließen.

## Aufspielen

1. VS Code mit PlatformIO installieren und diesen Ordner öffnen.
2. Board per USB anschließen und "Upload" drücken. Es startet im Demo-Modus.
3. Fürs Auto in `src/config.h` `DEMO_AT_START` auf `false` stellen und neu aufspielen.

## Bedienung

- Taste GPIO 14: Höchstwerte löschen, weckt auch aus dem Schlaf.
- Taste BOOT 1 Sekunde halten: Demo an oder aus.
- Ohne Antwort vom Auto schläft das Display nach 2 Minuten ein.

## Rechenlogik testen

    g++ -std=c++17 -Ilib/gauge_core test/test_core/test_core.cpp -o test_core && ./test_core
