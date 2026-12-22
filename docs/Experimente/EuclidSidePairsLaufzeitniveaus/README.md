# Laufzeitniveaus Euklid SidePairs (2026-12-14)

## Beobachtung

Euklid SidePairs (10 Mio., ein Worker, Add-ons aus, Release-CLI) liegt je Build
auf einem von zwei stabilen Niveaus, ohne dass sich der Suchcode ändert:

| Build | Median (5 Läufe) |
|---|---|
| Stand Schritt 2 / 3 von `experiment/search-structure` | ≈ 2,35–2,43 s |
| `develop` vor und nach dem Experiment, Stand nach Ordnerumbau | ≈ 2,56–2,64 s |

Gauß und Brute Force SidePairs sind in allen Builds gleich schnell. Die
Ergebnisse (Ziegel, Tripel) sind überall identisch.

## Ursache

Vergleich des Maschinencodes der heißen Funktion
(`EuclidSidePairSearch.searchSidePairs` mit `NoHooks`, darin eingebettet
`EuclidScaledPairs.collect` und `SidePairTable.add`):

- Schneller Build: Basiszeiger und Länge der Seitenpaartabelle sowie der
  Index über die primitiven Paare bleiben in Registern; das Anlegen der
  Tabelle (`Rows(repeating: [], count:)`) ist als Schleife eingebettet.
- Langsamer Build: Das Anlegen ist ein Aufruf; danach liegen Index und
  Tabellenzeiger auf dem Stack und werden je primitivem Paar bzw. je Skalierung
  neu geladen (`ldr x8, [sp, …]; ldr x8, [x8, …]`). Das sind zusätzliche
  Speicherzugriffe im Hotpath.

Die Entscheidung trifft der Optimierer je Build unterschiedlich; schon reine
Dateiverschiebungen ändern sie. Es ist kein Ausrichtungseffekt.

## Gegenprobe

`SidePairTable.init` mit `@inline(__always)` bzw. `@inline(never)`:
2,617 s bzw. 2,632 s gegenüber 2,640 s (`develop`) und 2,354 s (schneller Build).
Das Einbetten des Anlegens allein bestimmt das Niveau also nicht; maßgeblich ist
die Registerbelegung der äußeren Skalierschleife.

## Folgerung

- Kein Fehler und kein Rückschritt des aktuellen Stands; Euklid SidePairs
  vergleichen nur vorher/nachher unter gleichen Bedingungen.
- Ein gezieltes Festhalten des schnelleren Niveaus wäre Feinoptimierung
  (z. B. schleifeninvariante Werte vor der Schleife in lokale Konstanten,
  Zugriff über `withUnsafeMutableBufferPointer`) und bleibt ein optionaler
  Backlog-Punkt.
