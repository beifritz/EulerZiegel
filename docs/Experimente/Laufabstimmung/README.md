# Laufabstimmung nach Suchweg – 17.12.2026

## Frage

Wie verändern kleinere Pakete und weniger Worker die Laufzeit gegenüber
`--tune`? Bei Brute Force ist zusätzlich die Lage eines gleich langen
Intervalls interessant, da die Schleifen mit der größten Kante wachsen.

## Aufbau

Stand `9b06fa6`, optimierte CLI aus EulerZiegelApp (Release), MacBookPro18,1,
10 aktive Kerne, macOS 27.2.1. Standardoptionen je Suchweg, Add-ons und
Fortschritt eingeschaltet, keine Datenbank. Das [Skript](Laufabstimmung.py)
startet je Variante einen Aufwärmlauf und fünf Messläufe in rotierender
Reihenfolge. Gemessen wird „Dauer“ der CLI in Millisekunden. Vollständige
sortierte Ziegellisten müssen für dieselbe Auswahl in allen Läufen übereinstimmen.

```sh
python3 docs/Experimente/Laufabstimmung/Laufabstimmung.py /Pfad/zur/Release-CLI/eulerziegel
```

Die festen Workerzahlen beziehen sich auf diesen Zehnkernrechner. Andere
Rechner können über `--tune` andere Vorschläge erhalten.

## Ergebnisse

Median in ms. Die Spalten nennen Worker und Paketgröße.

| Brute Force | Bereich | Ziegel | Automatik 2 × 10.000 | 10 × 500 | 5 × 500 | 10 × 2.000 |
|---|---|---:|---:|---:|---:|---:|
| Direkt | 1–20.000 | 29 | 227 | 50 | 69 | 67 |
| Direkt | 20.001–40.000 | 15 | 550 | 145 | 198 | 159 |
| SidePairs | 1–20.000 | 29 | 127 | 28 | 39 | 39 |
| SidePairs | 20.001–40.000 | 15 | 298 | 79 | 108 | 90 |

| Suchweg | Bereich | Ziegel | Automatik 10 × 50.000 | 10 × 12.500 | 5 × 12.500 | 10 × 50.000 |
|---|---|---:|---:|---:|---:|---:|
| Euklid SidePairs | 1–2.000.000 | 331 | 98 | 193 | 160 | 97 |
| Gauß direkt | 1–2.000.000 | 331 | 123 | 113 | 169 | 124 |

Alle 144 Aufrufe einschließlich Aufwärmen stimmten je Auswahl überein.
Die letzte Spalte der zweiten Tabelle wiederholt die Automatik explizit.

## Einordnung

Bei Brute Force begrenzt die Mindestgröße von 10.000 die parallele Arbeit
auf zwei Pakete. 40 Pakete auf zehn Workern waren in diesen vier Fällen
am schnellsten. Der höhere Bereich braucht bei gleicher Länge deutlich länger.
Die Messung trennt den Einfluss zusätzlicher Worker und kleinerer Pakete
nur teilweise. Bei Euklid kosteten kleinere Pakete deutlich mehr Zeit, bei
Gauß war der Gewinn gering. Ein Rechner und wenige Bereiche reichen für
keine allgemeine Vorgabe. Die reguläre Heuristik bleibt unverändert.
