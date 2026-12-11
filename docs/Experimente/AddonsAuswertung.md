# Auswertung: Experiment `experiment/addons`, Schritt 1 (Gauß/SidePairs)

Stand 2026-12-11. Fragestellung [VI]: a) Lesbarkeit, b) Laufzeitkosten,
c) spätere GUI-Visualisierung, d) Profiler/Flammendiagramm, e) Profile für Messungen.

## Aufbau

- `Sources/Core/Search/SearchHooks.swift`: Protokoll `SearchHooks` mit `step`,
  `reserve`, `finish`; `NoHooks` (Grundfunktion) und `RuntimeHooks` (alle Add-ons,
  Laufzeitschalter).
- `GaussianSidePairSearch.searchSidePairs<H: SearchHooks>` statt `progress`,
  `countTriplets`, `sidePairCapacity`; `prepare(_:addOns:)` wählt die Variante einmal.
- Abbruch zwischen Bereichen bleibt fest in `RangeExecutor`.

## a) Lesbarkeit

- Gauß: ein Parameter `hooks` statt drei; Takt (`& 255`), Fortschrittsumrechnung,
  Reservierung und Zählung stehen nur noch in `RuntimeHooks`.
- Die Schleife enthält genau einen Einhängepunkt je Kante (`hooks.step`).
- Übergangsweise doppelt: `SidePairCollector.addPair` mit `capacity` (Euklid/BF)
  und mit `hooks` (Gauß).

## b) Laufzeit

Release-CLI, Profil `Misc/Addons-Gauss.json` (1…10 Mio., 1 Worker, Bereiche zu
1 Mio.), Median aus 3 abwechselnden Läufen; Overrides per CLI.

| Variante | Median |
| --- | --- |
| develop, Add-ons aus | 8,74 s |
| develop, Add-ons an | 8,71 s |
| `NoHooks` (Add-ons aus) | 8,71 s |
| `RuntimeHooks`, alle an (Reservierung 4) | 8,68 s |
| `RuntimeHooks`, alle Schalter aus | 8,74 s |
| nur Abbruch | 8,75 s |
| nur Fortschritt | 8,73 s |
| nur Tripelzahl | 8,84 s |
| nur Reservierung 4 | 8,57 s |

- Keine messbaren Kosten der Hooks; Abbruch und Fortschritt liegen im Rauschen.
- Tripelzahl kostet ~1 % (Zählen über 10 Mio. Zeilen), Reservierung spart ~2 %.
- Alle Varianten: 180.953 Ziegel, sortierte Liste identisch mit develop und Euklid.
- Gilt für diese Eingabe; mehrere Worker noch nicht gemessen.

## c) GUI

- Ein weiterer Hook-Typ kann Statistiken sammeln, ohne die Suchwege zu ändern.
  Für die GUI wäre ein Ergebnisfeld je Bereich nötig (offen).

## d) Profiler

- Trace `misc/Profiler/Addons-Gauss.trace` (alle Add-ons an); Ausgangsstand
  `misc/Profiler/Addons-Ausgangsstand.trace` (lief versehentlich über Euklid, da
  `Profiling-WorkerOne.json` auf `euclid` steht).
- Unter `specialized GaussianSidePairSearch.searchSidePairs` erscheinen
  `RuntimeHooks.checkCancellation`, `reportProgress`, `reserveRow`, `countTriplets`.
- Das Binary enthält genau zwei Spezialisierungen (`NoHooks`, `RuntimeHooks`);
  bei `NoHooks` entfällt der Hook-Parameter (`Dead`).
- Die eingebetteten Taktprüfungen sind nur im A/B-Vergleich sichtbar.

## e) Profile

- Block `addOns` (`enabled`, `cancellation`, `progress`, `tripletCount`,
  `sidePairCapacity`); Einzelschalter per CLI überschreibbar, daher genügt ein
  Messprofil für die gesamte Matrix.

## Offen

- Übernahme auf Euklid und Brute Force; danach entfällt die doppelte `addPair`.
- Filterfrage bei Brute Force (Add-on oder Suchvertrag).
- Messung mit vielen Workern; Signposts je Bereich für Instruments.
