# Roadmap

## Alpha 0.1 abnehmen

- [x] iPhone 13: Start, Bluetooth-Freigabe, Suche und Auswahl der TAB5109 sowie Off → On → Nightmode erfolgreich getestet.
- [x] Nach App-Neustart automatisch verbunden und beide Abfragen beantwortet (Night, Dialogue 0002).
- [x] Nach Aus- und Einschalten der TAB5109 automatisch wieder verbunden. Night blieb aktiv.
- [x] Beide Statusabfragen nach Wiederverbindung im Log bestätigt (Night 0004, Dialogue 0002).
- [x] RX-Pakete der Moduswechsel und Abfragen erfasst. TXT-Export bestätigt.
- [ ] Firmware-Version ergänzen.
- [x] Dialogue Enhancement mit Philips-App abgeglichen: On 0002 → Off 0001 → On 0002.
- [x] iPhone 13: Tone zeigt nach dem Start für Dialogue Enhancement korrekt On an.
- [x] Test Off (8): Soundbar meldet 0001 per Notification (11).
- [x] Philips Entertainment App bestätigt Off nach Test Off in Tone.
- [x] Test On (9): Soundbar meldet 0002 per Notification (12).
- [x] Philips-App bestätigt On. Schalter auf der Hauptseite ergänzt.
- [x] Dialogue-Schalter am iPhone mit Off und On bestätigt.

## Klangsteuerung erweitern

- [x] Bass und Treble per Fernbedienung erfasst, je elf Rohwerte (siehe PROTOCOL.md).
- [x] Bass und Treble am Gerät abgefragt und in die automatische Aktualisierung integriert.
- [x] Bass und Treble geschrieben und zurückgelesen. Beide Ausgangswerte wiederhergestellt.

Für Sound Profiles, Bass, Treble, DTS Virtual:X und Audio Sync zuerst Abfrage, Schreibpakete, Rückmeldungen und zulässige Werte verifizieren. Der generische Frame-Codec, die Befehlswarteschlange und das Zustandsmodell bilden dafür die Grundlage. Individuelle Presets können später lokal gespeicherte Zielwerte über dieselbe Warteschlange aufrufen.

Für bestätigte numerische Einstellungen eine vertikale Dot-Matrix-Skala als zusätzliche Geste erproben. Direkte Steuerelemente mit VoiceOver und Dynamic Type bleiben für dieselben Werte verfügbar. Moss und Dusk können über zusätzliche Design-Tokens ergänzt werden.

## Weitere Oberflächen

- iOS-Widget für lokal zwischengespeicherte Einstellungen. Aktualität und Möglichkeiten interaktiver Bluetooth-Aktionen gesondert prüfen.
- Native Android-TV-App mit Fernbedienungsnavigation. Ein optionales Quick-Settings-Overlay hängt von den Plattformmöglichkeiten ab. Die iPhone- und TV-App sind alternative Controller.
- Weitere Philips-Modelle erst nach separater Protokoll- und Geräteprüfung unterstützen.

- [ ] Equalizer nach BLE-Verifikation als Karussell wie Auto Volume umsetzen (Voice, Music, Movie, Stadium).

- [ ] Surround Sound (Off / DTS Virtual:X): Statusmeldung, Abfrage und Schreiben am Gerät verifizieren.

## Quelle und Beleuchtung

- [ ] Source Control als Eingangsauswahl mit bestätigter aktiver Quelle. HDMI ARC im Philips-Screenshot sichtbar.
- [ ] Light Control als LED-Light-Schalter. Ein- und Ausschalten per Fernbedienung aufzeichnen.
- [ ] AV-Sync für später zurückgestellt.
