# Tests sichten [VI]

Befundliste für M25, Stand 28.12.2026 (App 0.48.0). Befunde und Empfehlungen sind
Vorschläge [CA]; [VI] entscheidet je Zeile in der letzten Spalte.

**Ziel**

Unit- und Performancetests haben einen angemessenen Umfang ohne Doppelungen und wirkungslose
Prüfungen; die volle Suite läuft stabil. Ein fremder Leser auf GitHub erkennt an jedem
Testnamen die geprüfte Aussage. Ergebnisse und Produktivcode ändern sich nicht, außer ein
Test deckt einen echten Fehler auf.

**Umfang**

- Grundlage: 20 Dateien in `Tests/UnitTests` (rund 6.900 Zeilen, 312 `@Test`, 650 Fälle mit
  Argumenten) und 7 Dateien in `Tests/PerformanceTests`; Regeln aus AGENTS.md „Testpflege“.
- Die Laufzeiten einzelner Tests sind in der parallelen Suite nicht aussagekräftig (fast alle
  60–80 s Wanduhrzeit unter Volllast); die Prüfung misst die ganze Suite.
- Der Kernvertrag „Bestehende Suchwege liefern für denselben Suchvertrag dieselben Ziegel“ ist
  mehrfach abgesichert. Zentral sind `AlgorithmSelectionTests` (`boundedAndNarrowRanges`,
  `algorithmsAgree`); eigene Aspekte prüfen `GaussianSearchTests` (Blockgrößen, Vielfache,
  Schnellpfade) und `DeliveryTickTests` (Teilstücke). Diese bleiben.
- Die Performancetests (30 Laufzeitwächter) bleiben unverändert; sie laufen nur im eigenen
  Scheme und gehören nicht zur Stabilitätsprüfung.

## Stabilität

| # | Ort | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| R1 | ScanLifecycleTests `restartBruteForce` | In der vollen Suite zeitweise rot, immer mit `model.activePackageCount → 0` (Vorbedingung „paralleler Lauf hat Pakete in Arbeit“). Die Zahl kommt aus einer Momentaufnahme, die die GUI im Anzeigetakt nur bei freier Sperre liest (`snapshotIfAvailable`); unter Volllast plausibel verpasst, aber noch unbelegt. **Klären**: Test 20-mal unter Last wiederholen, Ursache festhalten. Ist es nur der Takt, wartet der Test auf einen gestarteten Lauf statt auf die Anzeige; ist es ein Fehler der GUI, wird er behoben. || Wie empfohlen. |

## Doppelungen

| # | Ort | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| D1 | CoreTests `legPairsMatchIndependentEnumeration` | Prüft Kathetenpaare gegen eine unabhängige Aufzählung für drei kleine Bereiche; `legPairsAtParameterBoundaries` direkt darunter prüft dasselbe für viele Grenzen und Untergrenzen. **Raus.** || Wie empfohlen. |
| D2 | CoreTests `boundedBricks` | Euklid direkt gegen Brute Force für (1, 300), (44, 240), (45, 240), (88, 480); `algorithmsAgree` prüft diese Grenzen (bis 1.000) für alle Suchwege. **Raus.** || Wie empfohlen. |
| D3 | SidePairSearchTests `searchCounts` | Tripelzahl und Ziegel je Verfahren, seriell und mit 1 und 3 Workern bei Paketgröße 71; genau das prüft `algorithmsAgree` für alle sechs Suchwege. **Raus**, die drei fehlenden Grenzen (1…40, 20…80, 40…120) wandern in `algorithmsAgree`. || Wie empfohlen. |
| D4 | SidePairSearchTests `bruteForceFilterCombinations` | Alle Filterkombinationen von Brute Force gegen die Referenz, auch parallel; `algorithmsAgree` prüft alle Kombinationen in beiden Ausführungsarten mit 1 und 3 Workern. **Raus**, die Grenze 117…300 wandert in `algorithmsAgree`. || Wie empfohlen. |
| D5 | SidePairSearchTests `parallelAndBoundaries` | Lückenlose Bereiche und gleiche Ziegel bei Paketgröße 1, 71 und 1.000; `boundedAndNarrowRanges` prüft Lückenlosigkeit und Ziegel für alle Suchwege, aber nur mit einer Paketgröße. **Zusammenlegen**: Paketgrößen 1 und 1.000 in `boundedAndNarrowRanges`, Test raus. || Wie empfohlen. |

## Lesbarkeit

| # | Ort | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| L1 | 19 Tests ohne Anzeigenamen | `@Test func …` ohne Titel in `EdgeRangeEditorTests` (6), `SidePairSearchTests` (6, davon 3 entfallen mit D3–D5), `ProfileTests` (4), `AlgorithmSelectionTests` (2), `ScanLifecycleTests` (1). Der Testbericht zeigt nur den Funktionsnamen. **Titel ergänzen**, deutsch wie alle anderen. || Wie empfohlen. |
| L2 | Projektwurzel aus `#filePath` | Fünfmal dieselbe Kette `deletingLastPathComponent()` in `ProfileTests` (3), `CLICoverageTests`, `TestReferenceTests`. **Bündeln** (Dreierregel) als `let projectRoot` neben `searchAll` in `CoreTests.swift`. || Wie empfohlen. |
| L3 | Temporäre Dateien | Achtmal eine temporäre Datei aus `temporaryDirectory` und `UUID()` in `ProfileTests` (6, davon eine private Hilfe) und `ScanLifecycleTests` (2). **Bündeln** als `temporaryFileURL(extension:)` neben `temporaryStoreURL` in `StoreTests.swift`; `temporaryStoreURL` nutzt sie. || Wie empfohlen. |

## Behalten

| # | Ort | Befund [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| B1 | Bekannte Ziegel als Anker | `bruteForceFindsKnownEulerBrick`, `bruteForceGoldenCount`, `knownBrick` (GUI), Golden-Werte in mehreren Vergleichen: kurz und unabhängig, sie zeigen einen Fehler früh und verständlich. || Wie empfohlen. |
| B2 | Store-, Check- und GUI-Tests | `StoreTests` (32), `CheckTests` (19), `StoreViewModelTests` (26), `ScanLifecycleTests` (25): je Test eine eigene Aussage, Migrationen je Schemaschritt; keine Doppelung gefunden. || Wie empfohlen. |
| B3 | GaussianAnalysis.swift | Testhilfe (Zerlegung, Norm) als unabhängige Gegenprobe der Gauß-Suche; liegt bereits im Testtarget. || Wie empfohlen. |

## Prüfung

- Jede Zeile entschieden und umgesetzt.
- Volle Suite dreimal hintereinander grün; Dauer der Suite vorher und nachher festhalten.
- Debug und Release ohne Warnung; die Suchwege liefern auf den Referenzprofilen dieselben Ziegel.
