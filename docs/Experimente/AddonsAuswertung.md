# Auswertung: Experiment `experiment/addons` (SidePairs)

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
- Schritt 2: Euklid und Brute Force folgen demselben Muster; `SidePairCollector`
  hat nur noch `addPair(..., hooks:)`, die Zählung liegt in `RuntimeHooks`.
  Alle drei `prepare` wählen die Variante gleich (`NoHooks`/`RuntimeHooks`).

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

### Schritt 2: alle SidePairs-Wege

Release-CLI, 1 Worker, Median aus 3 abwechselnden Läufen; Profile
`Misc/Addons-Euclid.json` (1…10 Mio.), `Misc/Addons-BruteForce.json` (1…20.000),
`Misc/Addons-Gauss.json`.

| Suchweg | develop aus | Experiment aus | develop an | Experiment an |
| --- | --- | --- | --- | --- |
| Euklid | 4,60 s | 4,55 s | 4,60 s | 4,69 s |
| Brute Force | 0,344 s | 0,344 s | 0,347 s | 0,343 s |
| Gauß | 8,78 s | 8,75 s | 8,72 s | 8,71 s |

Euklid-Nachmessung (Einzel-Add-ons):

| Variante | Median |
| --- | --- |
| develop an | 4,63 s |
| alle an | 4,62 s |
| alle Schalter aus | 4,64 s |
| nur Abbruch | 4,54 s |
| nur Fortschritt | 4,55 s |
| nur Tripelzahl | 4,89 s |
| nur Reservierung 4 | 4,35 s |
| alle an ohne Abbruch | 4,53 s |

- Euklid streut um etwa ±3 %; die 4,69 s der ersten Reihe ließen sich nicht
  bestätigen. Der häufigere Abbruchtakt (`& 255` statt `& 1023`) ist nicht messbar.
- Brute Force prüft den Abbruch nur noch alle 256 Kanten statt je Kante; die
  Laufzeit bleibt gleich, die Abbruchlatenz steigt mit der Kantengröße.
- Ziegellisten (sortiert, Hash) und Tripelzahlen aller drei Wege identisch mit develop.

## c) GUI

- Ein weiterer Hook-Typ kann Statistiken sammeln, ohne die Suchwege zu ändern.
  Für die GUI wäre ein Ergebnisfeld je Bereich nötig (offen).

## d) Profiler

- Trace `misc/Profiler/Addons-Gauss.trace` (alle Add-ons an); Ausgangsstand
  `misc/Profiler/Addons-Ausgangsstand.trace` (lief versehentlich über Euklid, da
  `Profiling-WorkerOne.json` auf `euclid` steht).
- Unter `specialized GaussianSidePairSearch.searchSidePairs` erscheinen
  `RuntimeHooks.checkCancellation`, `reportProgress`, `reserveRow`, `countTriplets`.
- Das Binary enthält je SidePairs-Suchweg genau zwei Spezialisierungen
  (`NoHooks`, `RuntimeHooks`); bei `NoHooks` entfällt der Hook-Parameter (`Dead`).
- Schritt 2: `misc/Profiler/Addons-Euclid.trace` zeigt dieselben Hook-Frames.
  `Addons-BruteForce.trace` hat nur 347 Samples (0,34 s); die seltenen Hook-Aufrufe
  werden dort nicht erfasst. Für BF wäre ein längerer Bereich nötig.
- Die eingebetteten Taktprüfungen sind nur im A/B-Vergleich sichtbar.

## e) Profile

- Block `addOns` (`enabled`, `cancellation`, `progress`, `tripletCount`,
  `sidePairCapacity`); Einzelschalter per CLI überschreibbar, daher genügt ein
  Messprofil für die gesamte Matrix.

## Offen

- Direktsuchen (Euklid, Brute Force) auf Hooks umstellen; mehrere Schleifen mit
  eigenen Takten.
- Filter bleiben Suchvertrag [VI]; optional ein Zähl-Hook für Filtertreffer (GUI).
- Messung mit vielen Workern; Signposts je Bereich für Instruments.
