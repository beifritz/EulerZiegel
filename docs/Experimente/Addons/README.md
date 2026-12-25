# Auswertung: Experiment `experiment/addons`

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

### Schritt 3: alle fünf Suchwege, viele Worker

Release-CLI, Median aus 3 abwechselnden Läufen; develop gegen Experiment.
Brute Force mit dem Stand nach `FilterCountingHooks`.

| Suchweg (1 Worker) | develop aus | Exp. aus | develop an | Exp. an |
| --- | --- | --- | --- | --- |
| Euklid/SidePairs 1…10 Mio. | 4,64 s | 4,65 s | 4,69 s | 4,70 s |
| Gauß 1…10 Mio. | 8,76 s | 8,81 s | 8,81 s | 8,82 s |
| BF/SidePairs 1…20.000 | 0,340 s | 0,342 s | 0,337 s | 0,337 s |
| Euklid/Direkt 1…2 Mio. | 5,74 s | 5,62 s | 5,74 s | 5,73 s |
| BF/Direkt 1…20.000 | 0,574 s | 0,574 s | 0,572 s | 0,577 s |

| 100 Mio., 100 Worker | develop aus | Exp. aus | develop an | Exp. an |
| --- | --- | --- | --- | --- |
| Euklid | 12,00 s | 11,95 s | 13,38 s | 13,39 s |
| Gauß | 16,42 s | 16,32 s | 16,50 s | 16,79 s |

- Ziegellisten (Hash) aller fünf Wege identisch mit develop.
- Bei vielen Workern kosten Fortschritt und Tripelzahl bei Euklid ~12 %, in
  beiden Ständen gleich; Gauß „an“ +1,8 % bei ±0,5 s Streuung.
- Lehre aus der Filterstatistik: Eine nicht genommene Verzweigung je Kandidat in
  `RuntimeHooks` (Optional-Prüfung vor einem nicht eingebetteten Aufruf) machte
  BF/SidePairs mit Add-ons 50 % langsamer, auch mit ausgeschalteter Statistik;
  `mutating`/`inout` war nicht die Ursache. Abhilfe: eigener Typ
  `FilterCountingHooks` (Dekorator), dritte Spezialisierung nur für BF.
  Eingeschaltet kostet die Zählung das 2,4- bis 2,5-Fache
  (BF/SidePairs 0,80 s, BF/Direkt 1,45 s), weil jedes Ereignis bewusst als
  sichtbarer Aufruf zählt.
- Faustregel: Add-ons in äußeren Schleifen dürfen Laufzeitschalter haben; in der
  innersten Schleife braucht jedes Add-on einen eigenen Typ.

### Performance-Tests (XCTest, Release, 10 Iterationen)

Schema `EulerZiegelPerformance`, ein Worker, ganzer Bereich als ein Bereich.
Seit 2026-12-12 getrennt in `SearchPathPerformanceTests` (Grundfunktion, 5 Tests)
und `AddOnPerformanceTests` (Add-ons, 6 Tests) mit gemeinsamer Basis
`SearchPerformanceTestCase`; einzeln per
`-only-testing:EulerZiegelPerformanceTests/<Klasse>` ausführbar.
develop per Git-Worktree zweimal gemessen; Mittelwert (relative Standardabweichung).

| Test | develop Lauf 1 | develop Lauf 2 | Experiment Grundfunktion | Experiment Add-ons an |
| --- | --- | --- | --- | --- |
| Euklid/Direkt 1…300.000 | 0,528 s (1,5 %) | 0,526 s (2,0 %) | 0,519 s (2,0 %) | 0,528 s (1,8 %) |
| Euklid/SidePairs 1…600.000 | 0,154 s (2,7 %) | 0,158 s (3,1 %) | 0,154 s (2,8 %) | 0,154 s (2,1 %) |
| Gauß/SidePairs 1…600.000 | 0,372 s (1,0 %) | 0,372 s (0,8 %) | 0,374 s (0,8 %) | 0,372 s (0,3 %) |
| BF/Direkt 1…20.000 | 0,550 s (0,4 %) | 0,551 s (0,5 %) | 0,549 s (0,5 %) | 0,550 s (0,6 %) |
| BF/SidePairs 1…20.000 | 0,319 s (0,9 %) | 0,317 s (0,1 %) | 0,318 s (0,6 %) | 0,317 s (0,2 %) |
| BF/SidePairs + Filterstatistik | – | – | – | 0,760 s (0,4 %) |

Brute Force ab 2026-12-11 mit 1…30.000 (492 Ziegel) statt 1…20.000, weil die
kurzen Läufe zu stark schwankten [VI]; develop dafür lokal mit gleicher Grenze:

| Test (1…30.000) | develop | Experiment Grundfunktion | Experiment Add-ons an |
| --- | --- | --- | --- |
| BF/Direkt | 1,259 s (0,4 %) | 1,256 s (0,6 %) | 1,256 s (0,5 %) |
| BF/SidePairs | 0,714 s (0,2 %) | 0,715 s (0,7 %) | 0,714 s (0,6 %) |
| BF/SidePairs + Filterstatistik | – | – | 1,708 s (0,4 %) |

- Grundfunktion: Experiment und develop innerhalb der Streuung gleich.
- Add-ons an (Abbruch, Fortschritt, Tripelzahl, Reservierung 4): ohne messbare
  Mehrkosten gegenüber der Grundfunktion.
- Filterstatistik: das 2,4-Fache, wie in der CLI-Messung (bei 30.000: 1,708 / 0,714 s).

## c) GUI

- `BrickSearchBatch.filterStatistics` je Bereich. CLI: laufend in der Statuszeile,
  am Ende mit Anteilen. GUI: Schalter „Filterstatistik erfassen (Brute Force)“
  und Statuszeile „Filter: …“, je Bereich aufsummiert (`ScanViewModel.filterStatistics`).
  Gemeinsame Formatierung in `FilterStatisticsText`. Offen: grafische Darstellung.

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
- Schritt 3: `misc/Profiler/Addons-BruteForce-lang.trace` (BF 1…60.000, Filterstatistik
  an, 7.002 Samples) zeigt `FilterCounter.record` und `FilterCountingHooks.*`.
  Im Binary: je Suchweg `NoHooks`/`RuntimeHooks`, für beide BF-Wege zusätzlich
  `FilterCountingHooks<RuntimeHooks>`.
- Signposts (`--signposts on`, Add-ons an): `prepare` und `range` als Intervalle.
  Zuerst Kategorie `Search`; in Instruments ohne eigenes os_signpost-Instrument
  nicht sichtbar [VI]. Jetzt Kategorie „Points of Interest“, damit die Intervalle
  im Time-Profiler-Template direkt erscheinen. In dieser Umgebung nicht per
  xctrace verifizierbar (Log-Datenstrom-Fehler).
  Am 25.12.2026 in Instruments bestätigt: Mit Leserechten auf das Log-Archiv zeigt
  `Profiles/CLI-Release/Profiling.json` beide Intervalle unter Points of Interest.

## e) Profile

- Seit 2026-12-12 Blöcke `search`, `run`, `addOns.general`/`addOns.path`; die
  Fähigkeitstabelle im Core bestimmt, welche Filter und Add-ons ein Suchweg nutzt
  (`--capabilities`). Wirkungslose Add-ons bleiben im Profil, CLI und GUI zeigen
  einen Hinweis.

- Block `addOns` (`enabled`, `cancellation`, `progress`, `tripletCount`,
  `sidePairCapacity`); Einzelschalter per CLI überschreibbar, daher genügt ein
  Messprofil für die gesamte Matrix.

## Offen (Stand damals)

Übernommen nach `develop` (siehe `CHANGELOG.md`). Noch offene Punkte führt
`docs/ProjectNotes.md` (Signposts sichtprüfen, Filterstatistik grafisch).
