# Philips TAB5109 BLE-Protokoll

Die Angaben beschreiben Binärdaten und sind unabhängig von der Plattform. Der Verifikationsstand stammt aus den vorliegenden Gerätebeobachtungen und der Protokollspezifikation für Alpha 0.1.

## GATT

- Advertising Name `Philips TAB5109-LE`
- Service UUID `80727376-7380-8365-8665-658568737983`
- Characteristic UUID `80727376-7380-8365-8665-667669658073`
- Properties Read, Write, Notify

Nach dem Verbindungsaufbau Notifications abonnieren und den erfolgreichen Abschluss abwarten. Befehle als Bytes über Write with Response senden. Die GATT-Schreibbestätigung und die Anwendungsantwort sind getrennte Ereignisse. Eine Einstellung über Statusmeldungen oder eine erneute Statusabfrage bestätigen.

## Frame

Ein Standardframe besteht aus 13 Bytes. Indizes beginnen bei null.

| Index | Feld |
| --- | --- |
| 0–1 | Header `55 AA` |
| 2–3 | Länge `08 00` |
| 4 | Main Function |
| 5 | Sub Function |
| 6 | Command |
| 7–8 | Configuration Code, Little-Endian |
| 9–10 | Configuration Data, Little-Endian |
| 11 | BSD-Prüfsumme |
| 12 | Paketprüfsumme |

```text
bsd = 0
for byte in packet[4..10 inclusive]:
    bsd = (((bsd >> 1) | ((bsd & 1) << 7)) + byte) & 0xFF
packet[11] = bsd
packet[12] = (-sum(packet[2..11 inclusive])) & 0xFF
```

Zum Validieren Länge, Header und Längenfeld prüfen. BSD neu berechnen und mit Byte 11 vergleichen. Die Summe der Bytes 2 bis einschließlich 12 muss modulo 256 null ergeben.

Für die identifizierten AVL- und Dialogue-Control-Funktionen gilt Main `01`. AVL verwendet Sub `07`, Dialogue Sub `06`. Command `01` fragt ab, `11` setzt, `21` meldet Status und `51` kennzeichnet eine Antwort auf die Abfrage. Für andere Funktionen können andere Commands gelten. Die App akzeptiert für diese beiden Funktionen Statusframes mit `21` oder `51` und Configuration Data `0000`.

## Verifikation am Gerät

- Der AVL-Off-Schreibbefehl (Vektor 1) wurde auf der Philips TAB5109 ausgeführt. Die Soundbar sandte Vektor 5 direkt zurück. AVL Off wurde anschließend in der Philips Entertainment App überprüft.
- Die AVL-Notifications in den Vektoren 5 bis 7 wurden empfangen. Die Codes bedeuten `0001` Off, `0002` Auto Volume und `0004` Night Mode.
- Die Dialogue-Notifications in den Vektoren 11 und 12 wurden empfangen. Erster Abgleich mit der Philips-App: On → `0002`, danach Off → `0001` (10:34, RX `55AA0800010651010000006936` nach TX 10). Gegenprobe um 10:36 nach erneutem On: RX `55AA0800010651020000008915`. Damit ist On → Off → On als 0002 → 0001 → 0002 bestätigt.

## Alpha 0.1 · iPhone 13

Gerätetest mit der TAB5109: Off → Auto Volume → Night Mode erfolgreich. Tone-BLE.txt: 22 gültige Frames. Start Night und Dialogue On. Dialogue Off → On und AVL Off → Auto → Night jeweils mit RX 61 und anschließend RX 21 bestätigt. Bei allen drei AVL-Wechseln kam dazwischen zusätzlich `55AA080001022200000300B719` (Bedeutung offen). Firmware unbekannt.

Nach Aus- und Einschalten der TAB5109 verband sich tone. automatisch wieder und zeigte Night an. Der Log um 10:31 zeigt zwei identische Folgen für Start und Wiederverbindung: TX 4 → RX 07/51/0004, TX 10 → RX 06/51/0002. Die vollständigen Antworten stehen unten. Sub 07 gehört zu AVL, Sub 06 zu Dialogue. Command `51` als Abfrageantwort und `21` als Statusmeldung getrennt erfassen.

## Aus dem Protokoll abgeleitet

- AVL Auto Volume und Night Mode setzen (Vektoren 2 und 3). Beide Wechsel gelangen am Gerät. RX 61 für Auto `55AA080001076102000000820B`, Night `55AA080001076104000000C2C9`, Off `55AA080001076101000000622C`. RX 21 entspricht den Vektoren 5–7.
- AVL und Dialogue abfragen (Vektoren 4 und 10). Die App sendet beide Abfragen nach dem Abonnement und auf Anforderung. Beim Neustart am iPhone 13 ohne Änderung an der Soundbar bestätigt. TX 4 → RX Night `55AA080001075104000000C1DA`, danach TX 10 → RX Dialogue `55AA0800010651020000008915`. Beide Antworten haben Command 51 und gültige Prüfsummen. 0002 bedeutet On.
- Dialogue Off (10:39): Ausgangswert 0002. TX 8 `55AA080001061101000000657A` → RX `55AA0800010661010000006A25` (Bedeutung von 61 offen) → RX 11 `55AA0800010621010000006669` bestätigt Off ohne erneute Abfrage. Die Philips Entertainment App bestätigte anschließend Off.
- Dialogue On (10:41): Ausgangswert 0001. TX 9 `55AA0800010611020000008559` → RX `55AA0800010661020000008A04` → RX 12 `55AA0800010621020000008648` bestätigt On ohne erneute Abfrage. Die Philips Entertainment App bestätigte anschließend On.

## Prüfsummen-Testvektoren

Die Hex-Darstellung ist für Menschen lesbar. Auf der Leitung stehen 13 Bytes je Frame. Die Reihenfolge entspricht `PacketTests.swift`.

| # | Funktion | Hex-Frame |
| --- | --- | --- |
| 1 | AVL Off setzen | `55AA0800010711010000006D71` |
| 2 | Auto Volume setzen | `55AA0800010711020000008D50` |
| 3 | Night Mode setzen | `55AA080001071104000000CD0E` |
| 4 | AVL abfragen | `55AA0800010701000000004CA3` |
| 5 | AVL Off Notification | `55AA0800010721010000006E60` |
| 6 | Auto Volume Notification | `55AA0800010721020000008E3F` |
| 7 | Night Mode Notification | `55AA080001072104000000CEFD` |
| 8 | Dialogue 01 setzen | `55AA080001061101000000657A` |
| 9 | Dialogue 02 setzen | `55AA0800010611020000008559` |
| 10 | Dialogue abfragen | `55AA08000106010000000044AC` |
| 11 | Dialogue 01 Notification | `55AA0800010621010000006669` |
| 12 | Dialogue 02 Notification | `55AA0800010621020000008648` |

## Fernbedienung · Tone-BLE 2.txt

Acht RX-Frames mit gültigen Prüfsummen. Vor jeder Änderung kam `55AA080001022200000300B719`. Zuordnung nach vorgegebener Tastenfolge, Main 02, Sub 01, Code 0000. Der Rohwert steht in Data (Little Endian).

| Taste | RX | Data |
| --- | --- | --- |
| Bass + | `55AA08000201210000020023AF` | 2 |
| Bass − | `55AA080002012100000100A231` | 1 |
| Treble + | `55AA080002012200000700B517` | 7 |
| Treble − | `55AA0800020122000006003598` | 6 |

Command 21 für Bass und 22 für Treble beobachtet. Abgleich der letzten Meldungen mit Philips Entertainment → Sound Style (10:55, Music): Bass 0001 = −5 (linker Anschlag), Treble 0006 = 0 (Mitte).

## Skalentest · Tone-BLE 3.txt

80 gültige RX-Frames, davon 40 Begleitmeldungen 01/02/22 mit Data 3 und 40 Klangmeldungen. Alle Werte hier dezimal.

- Bass (02/01/21): von 1 auf 11 und zurück auf 1 in Einzelschritten.
- Treble (02/01/22): von 6 auf 1, dann auf 11 und zurück auf 6 in Einzelschritten.

Beide Regler durchliefen alle elf Rohwerte. Aus Philips-Anzeige und Tastenfolge ergibt sich Anzeige = Data − 6 (−5 bis +5). Die obere Grenze +5 ist abgeleitet. Unbekannte Werte außerhalb 1…11 separat behandeln. Der Mitschnitt enthält nur eingehende Meldungen. Schreibtest siehe unten.

## Statusabfrage · Tone-BLE 4.txt

Main 02, Sub 01, Code 0000. Die manuelle Abfrage am Gerät bestätigte beide Werte.

| Regler | TX | RX | Anzeige | Dauer |
| --- | --- | --- | --- | --- |
| Bass | `55AA08000201010000000020D4` | `55AA080002015100000100A5FE` | −5 | 67 ms |
| Treble | `55AA08000201020000000030C3` | `55AA0800020152000006003865` | 0 | 61 ms |

Tone fragt beide Werte nach Dialogue beim Verbindungsaufbau und bei manueller Aktualisierung ab. Nur die jeweils passende Antwort 51 bzw. 52 schließt die Abfrage ab.

## Schreibtest · Tone-BLE 5.txt

24 Pakete mit gültigen Prüfsummen. Main 02, Sub 01, Code 0000. Bass −5 → −4 → −5, Höhen 0 → +1 → 0. Jede Änderung wurde per Statusmeldung und separater Abfrage bestätigt. Die Stellung beim Start bestätigte der Nutzer.

| Regler | TX setzen | RX Status | RX Kontrollabfrage |
| --- | --- | --- | --- |
| Bass −4 | `55AA08000201110000020022C0` | `55AA08000201210000020023AF` | `55AA080002015100000200267C` |
| Bass −5 | `55AA080002011100000100A142` | `55AA080002012100000100A231` | `55AA080002015100000100A5FE` |
| Treble +1 | `55AA080002011200000700B428` | `55AA080002012200000700B517` | `55AA080002015200000700B8E4` |
| Treble 0 | `55AA08000201120000060034A9` | `55AA0800020122000006003598` | `55AA0800020152000006003865` |

Zwischen Schreibbefehl und Status traf auch 61 (Bass) bzw. 62 (Treble) ein. Tone verwendet 51 bzw. 52 zur Kontrolle des tatsächlich gemeldeten Werts.

## EQ · Tone-BLE 6.txt

Vier Fernbedienungswechsel. RX 01/01/23 mit Code in Hex, gefolgt von Dialogue, Bass und Treble. Philips-App und Fernbedienung bestätigen Music → Voice → Stadium → Movie → Music.

| Code | Profil | Dialogue | Bass | Treble |
| --- | --- | --- | --- | --- |
| 0002 | Voice | On | −5 | +5 |
| 0040 | Stadium | Off | 0 | 0 |
| 0004 | Movie | Off | −5 | 0 |
| 0001 | Music | On | −5 | 0 |

Tone-BLE 7.txt bestätigt 01/01/03 → 53 und Setzen per 01/01/13. Music → Voice → Music mit RX 23 und Kontrollabfrage 53 jeweils bestätigt. RX 63 ist keine Profilanzeige. Movie und Stadium sind als Fernbedienungsmeldungen bestätigt, direktes Schreiben noch offen. Beim Wechsel ändern sich auch die Klangwerte.

## Surround Sound · Tone-BLE 8.txt

Ausgangszustand laut Nutzer DTS Virtual:X. Zwei Tastendrücke im Abstand von 4,08 s. Jeweils vorangestellt 01/02/22 Data 3. Zuordnung nach Tastenfolge, Gegenprobe offen.

- Off: RX `55AA080002032110000000348E` (Code 0010).
- DTS Virtual:X: RX `55AA080002032100020000B21E` (Code 0200).

Tone-BLE 9.txt bestätigt TX 55AA08000203010000000030C2 → RX 55AA080002035100020000B5EB (0200, DTS Virtual:X) nach 61 ms. Schreiben offen.

## Tone-BLE 10.txt · LED und Quellen

Ein langer Tastendruck → 04/05/21 Code 0001. Wiederholt nach allen sechs Wechseln. Polarität offen.
Start HDMI ARC. 07/01/22 meldet 0008 → 0400 → 0010 → 0020 → 0040 → 0002. Annahme nach Philips-Menü: Bluetooth, LE Audio, Optical, USB Direct, Audio In, HDMI ARC. Reihenfolge der Fernbedienung separat prüfen. Diagnoseabfragen 07/01/02 und 04/05/01 noch offen.

## Tone-BLE 11.txt · Statusabfragen

- 07/01/02 → 07/01/52 Code 0002 (HDMI ARC bei unveränderter Quelle).
- 04/05/01 → 04/05/51 Code 0002 (LED).
- Nur eine Abfragerunde über 144 ms. Kein Tastendruck im Log. LED 0001 aus Log 10 und 0002 aus Log 11 müssen noch mit dem sichtbaren Zustand abgeglichen werden.

LED 0002 = On durch sichtbares Dauerlicht nach Abfrage bestätigt. 0001 = Off aus binärem Wechsel abgeleitet. TX 04/05/11 mit Kontrollabfrage ist am Gerät noch zu testen.
