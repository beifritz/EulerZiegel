# Ablage als Verwaltung von Aussagen

**Ziel**

Die Entscheidungen F1, F3 und F6 aus dem [Entwurf Paketraster](../../Entwuerfe/Paketraster.md)
im Schema umsetzen: Die Paketgröße eines Laufs hinterlässt keine Spuren in der Ablage.
Zweig `experiment/ablage-aussagen`, M3 Schritt 1.

**Voraussetzungen**

Schemaänderung, daher eigene Ablage (`--store <Datei>`) oder eine Kopie der Dev-Ablage:

```sh
sqlite3 -readonly Daten/dev.sqlite ".backup /tmp/ez-migration/kopie.sqlite"
```

**Vorgehen**

1. Schema 5: Reihe eindeutig über `path`, `options`, `lower_edge`, der Name wird abgeleitet.
   Funde ohne `range_start`, Prüfungen ohne Fremdschlüssel auf einen Bereich. Verhalten unverändert.
2. Angrenzende Bereiche desselben Laufs vereinigen.
3. Prüfergebnisse mit eigenen Grenzen; „bestätigt“ zählt in Kanten.

**Prüfung**

- Tests der Ablage und Prüfläufe grün, Migrationstest 4 → 5.
- Kopie der Dev-Ablage migriert ohne Verlust, `PRAGMA foreign_key_check` leer.
- Paketgröße 1 und 10.000 ergeben dieselben Bereiche und Funde (`packageSizeLeavesNoTrace`).
- [Dauertest](../Dauerlauf/README.md) besteht.

## Ergebnisse

22.12.2026, Schritt 1: Kopie der Dev-Ablage (Schema 4, 10 Reihen, 83.929 Bereiche,
13.998 Funde, 4.000 Prüfungen) migriert in 1,5 s (Debug-CLI, `--series`) auf Schema 5.
Alle Zahlen unverändert, keine verwaisten Verweise. Reihe 10
(`brute-force/side-pairs … ab 1`) hat 75.832 Bereiche für 75.838 Kanten, das Beispiel
für Schritt 2.

22.12.2026, Schritte 2 und 3: Vereinigen beim Ablegen und in der Migration, Prüfpakete
des Prüfers, Prüfstand in Kanten. Frische Kopie der Dev-Ablage migriert in 0,6 s auf
36 Bereiche (vorher 83.929) mit denselben 4.138.258.935 Kanten, 13.998 Funden und
4.000 Prüfungen; `foreign_key_check` leer. Alle 575 Tests grün, Dauertest (Release-CLI)
bestanden: Pause bei 60.000 Kanten, Abbrüche bei 188.000 und 260.000, am Ende 400.000
Kanten und 138 Funde wie im Kontrolllauf.

Offen: Die GUI-Prüfauswahl zählt weiter nach Bereichsnummer. Seit dem Vereinigen ergibt
ein Lauf meist nur einen Bereich, die Auswahl wird grob. Vorschlag [CA]: Auswahl in
Kanten wie beim Scan (`EdgeRangeEditor` ohne `storedRanges`).
