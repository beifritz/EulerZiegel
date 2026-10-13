# ProjectNotes

## Vorgaben

- Aufgaben von oben nach unten und in kleinen Schritten bearbeiten.
- Immer auf Deutsch und knapp antworten.
- Vor Änderungen README und verlinkte Projektdokumentation beachten.
- Aktive Core-Quellen liegen ausschließlich unter `Sources/Core/CoreAPI` und `Sources/Core/CoreImpl`.
- Nach jedem Schritt bauen oder testen.
- Erledigte Arbeiten und Entscheidungen stehen in `CHANGELOG.md`.

## Nächste Schritte

### 1. Performance-Check

Ziel: Keine groben Ausreißer im Hotpath.

- Optional mit Instruments die Allokationen von `EuclidBrickScanner` prüfen.
- Erst nach Messung über `@inlinable` oder weitere Optimierungen entscheiden.

Median aus fünf Release-Läufen:

| Bereich | Euklid | Brute Force Odd-Stride | Brute Force ohne Parität |
|---:|---:|---:|---:|
| 1.000 | 7,5 ms | 1,5 ms | 1,9 ms |
| 2.500 | 35,1 ms | 9,4 ms | 11,8 ms |
| 5.000 | 121,8 ms | 38,3 ms | 48,0 ms |

In diesem Bereich ist kein zusätzlicher Hotpath-Eingriff erforderlich. Eine
Speichermessung bleibt Instruments vorbehalten, da die isolierte Umgebung den
dafür von `time -l` benötigten Systemzugriff sperrt.
