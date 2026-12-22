# Brute Force – Paketzeiten aus der Kantenlage schätzen

## Ziel

Wie gut lässt sich aus einer kurzen Probe die Laufzeit anderer Pakete
vorhersagen? Und wie nahe kommt eine daraus abgeleitete Paketgröße an
zehn Sekunden? Der Versuch verändert weder den Core noch die Automatik.

## Voraussetzungen

- Python ab 3.10, Release-CLI, keine parallelen Benchmarks.
- Referenzmessung auf MacBookPro18,1 mit zehn Kernen, Anwendung 0.17.1
  (25), Core 0.14.0 (19), Standardoptionen, Fortschritt an.
- Pro Prozess eine frische temporäre SQLite-Datei. Als Messwert dient
  `ranges.seconds` ohne Vorbereitung oder Ablage. Das Skript kontrolliert
  die Paketgrenzen und die Vollständigkeit jeder Auswahl.

## Vorgehen

Die folgenden Befehle nacheinander aus dem Projektverzeichnis ausführen.
`ez` steht für die Release-CLI. Ohne `--repeat` wird nur die Probe gerechnet.

```sh
python3 docs/Experimente/PaketzeitKantenlage/paketzeit-kantenlage.py ez --repeat 2
python3 docs/Experimente/PaketzeitKantenlage/paketzeit-kantenlage.py ez --target-workers 4 --repeat 2
python3 docs/Experimente/PaketzeitKantenlage/paketzeit-kantenlage.py ez --target-workers 10 --repeat 2
```

1. Je Suchweg bei 1, 2, 4 und 6 Millionen plus eins jeweils 512 Kanten
   in 128er-Paketen rechnen. Als Arbeitsmaß entweder die Anzahl der Kanten
   oder die Summe ihrer a-Werte verwenden. Zeit und Arbeitsmaß getrennt
   summieren. Beim gewichteten Mittel vor jeder Addition beide Summen mit
   15/16 multiplizieren, in Einfügereihenfolge der Datenbank.
2. Die gemeinsame Länge der vier Testpakete so wählen, dass für die höchste
   Startkante etwa 60 Sekunden erwartet werden. Alle Prognosen vor dem ersten
   langen Lauf festschreiben. Zwei neue Prozesse verwenden die gleichen
   Startpunkte und Paketgrößen. Für den Vergleich die absoluten Zeitfehler
   über vier Pakete summieren und durch die Summe der Ist-Zeiten teilen.
3. In der Gegenprobe an jedem Startpunkt nur 128 Kanten in 32er-Paketen
   messen. Für zehn Worker beginnen die Intervalle bei 1.000.001 und steigen
   um jeweils 550.000. Die Summe der a-Werte pro Sekunde aus der Probe
   bestimmt das Arbeitsbudget für zehn Sekunden. Pro Startpunkt die passende
   Länge berechnen, auf ganze Kanten runden und vor dem Lauf als Intervall
   übergeben. Jedes Intervall ist genau ein Paket. Hier ist die Kennzahl
   die mittlere absolute Abweichung vom Zehn-Sekunden-Ziel, geteilt durch
   zehn Sekunden.

## Grenzen

Die Messprozesse sind unabhängig, die Kanten der Probe sind jeweils im
Testbereich enthalten. Es geht um die Übertragung auf größere Pakete an
bekannten Orten. Die Rechnung prüft weder neue Suchwege und Filter noch
eine unbekannte Kantenlage. Vier oder zehn Aufgaben in einer einzigen
Welle sind keine durchgehend konstante Last. Sobald die ersten Pakete
fertig sind, sinkt die Parallelität. Die Ergebnisse sind keine Prognose
der gesamten Laufzeit.

## Ergebnisse vom 19.12.2026

### Gleiche Paketgröße an vier Startpunkten

Alle Zeiten in Sekunden, je Zeile in der Reihenfolge 1, 2, 4 und 6 Millionen
plus eins. Die beiden Vergleichsmodelle geben wegen der gleichen Länge für
alle vier Pakete denselben Wert aus. Das einfache Mittel ergab direkt 32,502 s
und bei SidePairs 32,504 s, die Gewichtung 38,187 s und 37,972 s.

| Suchweg | Kanten je Paket | Messung | 1 Mio. | 2 Mio. | 4 Mio. | 6 Mio. | Fehler Lage | Fehler Mittel / 15/16 |
|---|---:|---|---:|---:|---:|---:|---:|---:|
| Direkt | 3.560 | Prognose | 10,018 | 20,018 | 40,018 | 60,018 | – | – |
| Direkt | 3.560 | Lauf 1 | 9,693 | 19,877 | 40,350 | 61,031 | 1,38 % | 54,84 / 54,84 % |
| Direkt | 3.560 | Lauf 2 | 9,711 | 19,959 | 40,364 | 61,067 | 1,34 % | 54,74 / 54,74 % |
| SidePairs | 8.654 | Prognose | 10,044 | 20,044 | 40,045 | 60,046 | – | – |
| SidePairs | 8.654 | Lauf 1 | 10,086 | 20,147 | 39,996 | 59,709 | 0,41 % | 53,47 / 53,47 % |
| SidePairs | 8.654 | Lauf 2 | 10,040 | 20,022 | 39,997 | 59,529 | 0,46 % | 53,60 / 53,60 % |

Beide konstanten Vorhersagen liegen zwischen der zweiten und dritten
Ist-Zeit. Darum ist die Summe der absoluten Fehler hier für beide gleich.

### Unterschiedliche Paketgrößen für zehn Sekunden

| Suchweg | Worker | Kanten je Paket in aufsteigender Lage | Zeitspanne Lauf 1 | Zeitspanne Lauf 2 | Mittlere Zielabweichung Lauf 1 / 2 |
|---|---:|---|---:|---:|---:|
| Direkt | 4 | 3637, 1821, 911, 607 | 9,810–10,285 s | 9,867–10,302 s | 1,78 / 1,83 % |
| SidePairs | 4 | 8631, 4330, 2167, 1445 | 9,997–10,041 s | 10,014–10,036 s | 0,20 / 0,29 % |
| Direkt | 10 | 2673, 1726, 1274, 1010, 836, 714, 623, 552, 496, 450 | 9,178–10,167 s | 9,165–10,141 s | 3,14 / 3,05 % |
| SidePairs | 10 | 6746, 4361, 3221, 2553, 2115, 1805, 1574, 1395, 1253, 1137 | 10,054–10,980 s | 10,328–10,677 s | 6,56 / 5,33 % |

Für die langen Brute-Force-Pakete an den gemessenen Startpunkten eignet
sich die Summe der a-Werte als Schätzung des Arbeitsumfangs. Bei zehn Workern
lagen alle 20 SidePairs-Zeiten über dem Ziel. Die Workerzahl beim Messen
und bei der Anwendung deshalb gleich halten und die Abweichung unter
mehreren aufeinanderfolgenden Wellen erneut prüfen. Aus den unterschiedlichen
Arbeitsmengen lässt sich keine optimale Workerzahl ableiten.
