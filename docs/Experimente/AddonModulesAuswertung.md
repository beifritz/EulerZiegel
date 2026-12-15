# Auswertung: Lernübung `experiment/addon-modules`

Stand 2026-12-13. Ziel [VI]: Gemeinsamkeiten der Suchwege an einer Stelle nutzbar
machen, Eigenheiten bei den Suchwegen belassen. Diese Datei sammelt Vorarbeit,
Schritte und Messungen.

## Vorarbeit: Kennzahlen je Suchweg

Quelle: Hook-Aufrufe in `Sources/Core/Search/*Search.swift` (Stand `374de4c`).
Legende: **fällt an** = wird ohnehin berechnet; **ableitbar** = günstig aus
vorhandenen Werten; **Messung** = braucht eigenen Zähler im Hotpath;
**–** = aus dem Ablauf nicht ermittelbar.

| Kennzahl | euclid/direct | euclid/side-pairs | brute-force/direct | brute-force/side-pairs | gaussian/direct | gaussian/side-pairs |
| --- | --- | --- | --- | --- | --- | --- |
| Ziegel je Bereich | fällt an | fällt an | fällt an | fällt an | fällt an | fällt an |
| Abgeschlossene Bereiche | fällt an | fällt an | fällt an | fällt an | fällt an | fällt an |
| Tripel (Seitenpaare) | fällt an (`connected.count`) | ableitbar (Zeilenlängen) | – | ableitbar (Zeilenlängen) | fällt an (Partnerzahl) | ableitbar (Zeilenlängen) |
| Kandidaten | Messung | Messung | Messung (`countFilter`) | Messung (`countFilter`) | Messung | Messung |
| Filter-Ablehnungen | – (keine Filter) | – (keine Filter) | Messung | Messung | – (strukturell, s. u.) | – (strukturell, s. u.) |
| Quadratprüfungen | – (Graph-Lookup) | Messung | Messung | Messung | Messung | Messung |
| Fortschritt | `step` je verbundener Kathete | `step` je primitivem Paar | `step` je `a` | `step` je `a` | `step` je `a` | `step` je `a` |

Beobachtungen:

- Fortschritt zählt je Suchweg andere Einheiten; nur „abgeschlossene Bereiche“
  ist für GUI und CLI überall gleich bedeutsam.
- Die Tripelzahl ist bei Brute Force/Direkt nicht ermittelbar, weil dort keine
  Seitenpaare entstehen.
- Gauß verwirft Kandidaten strukturell (Sieb, Masken je Komplementpaar,
  `low < a`, `low >= minimum`). Zähler dafür wären neue Messungen in
  `forEachPartner` und gehören zu Schritt 3.

## Begriff „Kandidat“ je Suchweg

| Suchweg | Kandidat |
| --- | --- |
| euclid/direct | Paar `(b, c)` verbundener Partner von `a` vor dem Graph-Lookup `b–c` |
| euclid/side-pairs | Skaliertes Paar `(a, b)` vor dem Eintrag, dazu jedes Partnerpaar beim Eintrag |
| brute-force/direct | Flächenpaar vor Residuenfilter und Quadratprüfung (Parität per Schrittweite) |
| brute-force/side-pairs | Ungeprüftes Kathetenpaar `(a, b)` vor Parität, Residuen und Quadratprüfung |
| gaussian/direct | Paar bereits gültiger Partner `(b, c)` einer Kante vor der Prüfung von `b² + c²` |
| gaussian/side-pairs | wie gaussian/direct, beim Eintrag in die Seitenpaartabelle |

Folgerung: Eine gemeinsame Kennzahl „Kandidaten“ ist nur mit Definition je
Suchweg vergleichbar; Schnittstellen sollen sie als wegabhängig führen.

## Schritte

1. Add-on-Katalog (`Sources/Configuration/AddOnCatalog.swift`) – umgesetzt.
   Je Add-on: Core-Fall, CLI-Option, GUI-Beschriftung, Kurzname, GUI-Sichtbarkeit,
   Art (Schalter/Zahl) mit `WritableKeyPath`; JSON-Schlüssel, Standard und
   allgemein/wegabhängig werden abgeleitet. CLI-Einlesen, `--help`,
   Einstellungsübersicht und GUI-Abschnitte nutzen den Katalog; Profilformat
   und Ausgabe unverändert. Ein weiteres Add-on braucht jetzt: Core-Fall,
   Profilfeld, Katalogeintrag (statt fünf verstreuter Stellen). Core unverändert,
   daher kein Hotpath-Einfluss; 243 Tests grün.
2. Add-ons je Datei – umgesetzt. `Sources/Core/Search/AddOns/`:
   `CancellationAddOn`, `ProgressAddOn`, `TripletCountAddOn`,
   `SidePairCapacityAddOn`, `RuntimeHooks` (zusammengesetzt),
   `FilterStatisticsAddOn` (`FilterCountingHooks`, `FilterCounter`).
   `SearchHooks.swift` enthält nur noch Protokoll, `FilterEvent` und `NoHooks`.
   Verhalten unverändert (gleicher Takt 256/4096, gleiche Reihenfolge);
   nicht eingebettete Methoden bleiben als eigene Symbole erhalten
   (`checkCancellation`, `send`, `countRows`, `reserveRow`, `record`).

   Performance-Schema (XCTest, 10 Iterationen, Mittelwert in s), vorher → nachher:

   | Test | vorher | nachher |
   | --- | --- | --- |
   | EuclidDirect | 0,542 | 0,537 |
   | EuclidSidePairs | 0,198 | 0,192 |
   | GaussianDirect | 0,245 | 0,244 |
   | GaussianSidePairs | 0,295 | 0,295 |
   | BruteForceDirect | 1,258 | 1,259 |
   | BruteForceSidePairs | 0,716 | 0,718 |
   | EuclidDirectAddOns | 0,540 | 0,522 |
   | EuclidSidePairsAddOns | 0,196 | 0,191 |
   | GaussianDirectAddOns | 0,242 | 0,244 |
   | GaussianSidePairsAddOns | 0,295 | 0,292 |
   | BruteForceDirectAddOns | 1,261 | 1,275 |
   | BruteForceSidePairsAddOns | 0,717 | 0,710 |
   | BruteForceSidePairsFilterStatistics | 1,713 | 1,697 |

   Alle Abweichungen innerhalb von ±3 %, also im Rauschen; der Schritt bleibt.
   Unabhängig davon liegen `testEuclidSidePairs` und `…AddOns` 31–33 % über
   der gespeicherten Baseline; Klärung siehe unten.

## Euklid/SidePairs gegenüber der Baseline

Die Baseline 0,149 s (`…AddOns` 0,150 s) wurde in `5a6e37d` (2026-12-08) gesetzt
und seitdem nur mitgeführt; die Testgrenzen (1…600.000) sind in allen Ständen
gleich. Gemessen mit `xcodebuild test-without-building`, je Stand eigener
Worktree, drei abwechselnde Läufe (Mittel in s):

| Stand | testEuclidSidePairs | testEuclidSidePairsAddOns |
| --- | --- | --- |
| `ff86fb3` (Schritt 2) | 0,193 | 0,195 |
| `17bd82f` | 0,193 | 0,202 |
| `6258a8b` | 0,191 | 0,193 |
| `69bd064` | 0,192 | 0,194 |
| `dc8f5e6` | 0,191 | – |
| `5a6e37d` (Baseline gesetzt) | 0,190 | – |

Alle Stände liegen gleichauf, auch der Stand, in dem die Baseline entstand.
Es gibt also keine Code-Regression; die Abweichung kommt aus den
Messbedingungen (Baseline vermutlich in Xcode bei anderer Last/Energielage,
hier `xcodebuild`). Die Baseline neu zu setzen entscheidet [VI].
3. Filtertypen je Algorithmus – Brute Force, Gauß und Euklid umgesetzt.

   **3e Euklid** (`Sources/Core/Search/Filters/EuclidGenerators.swift`): eine
   Achse `PrimitiveLegPairSource` mit `EuclidAllN` (bisher: alle n, Parität und
   ggT geprüft), `EuclidOddStep` (n in Zweierschritten, nur ggT) und
   `BerggrenTree` (drei Matrizen ab (3, 4, 5), ohne ggT, Äste ab
   `c > √2 · maxEdge` abgeschnitten). Die Achse wirkt nur in der Vorbereitung,
   nicht in der innersten Schleife. Tests: gleiche Paarmengen bis 30.000 und
   gleiche skalierte Paare. Wahl und Messung folgen mit den Optionen in Schritt 4.

   **3a Brute Force** (`Sources/Core/Search/Filters/BruteForceFilters.swift`):
   zwei Achsen als Protokolle (`ParityRule`: `AnyParity`/`NoOddPairs`,
   `ResidueRule`: `AnyResidue`/`SquareResidues`), Kombination generisch
   `CombinedFilter<P, R>`; die vier Namen `NoFilter` … `ParityResidueFilter`
   sind nur Typaliase. Auswahl über `BrickSearchFilters.withBruteForceFilter`
   (eine Verzweigung für die Achse) mit einer kleinen `BruteForceFilterWork`
   je Suchweg.

   Lehre: Ein geöffnetes Existential (`any BruteForceFilter.Type` an eine
   generische Funktion) erzeugt **keine** Spezialisierung; es lief nur die
   unspezialisierte Fassung mit Witness-Tabellen. Erst der statische Aufruf
   je Typ in der Verzweigung spezialisiert.

   Release-CLI, 1…30.000, Add-ons aus, je ein Lauf (alt → neu), Ziegel und
   Hash in allen 16 Läufen identisch (492, `f201d4c5ca40`):

   | Filter | direct | side-pairs |
   | --- | --- | --- |
   | none | 1,295 → 0,690 s | 0,743 → 0,513 s |
   | parity | 0,967 → 0,651 s | 0,687 → 0,492 s |
   | residues | 1,432 → 0,820 s | 0,787 → 0,550 s |
   | parity, residues | 1,085 → 0,961 s | 0,880 → 0,554 s |

   Performance-Schema: BruteForceDirect 1,259 → 0,681 s (−46 %),
   BruteForceSidePairs 0,718 → 0,503 s (−30 %), …FilterStatistics
   1,697 → 1,429 s (−16 %); Euklid und Gauß unverändert (±2 %).
   Der Gewinn entsteht auch ohne Filter, weil die Laufzeitabfrage
   `filters.contains(_:)` aus der innersten Schleife verschwindet.
   Beobachtung: `residues` kostet nach dem Umbau mehr, als er spart
   (direct 0,820 gegenüber 0,690 s ohne Filter).

   **3b/3c Gauß** (`Sources/Core/Search/Filters/GaussianStrategies.swift`):
   zwei Achsen als Protokolle (`GaussianMaskRule`: `HalfMasks`/`AllMasks`,
   `GaussianFactorSource`: `SieveFactors`/`TrialFactors`), Kombination
   `CombinedGaussian<M, F>`, Auswahl über `GaussianVariant.withStrategy`
   (eine Verzweigung je Achse, verschachtelt). Wahl von außen nur über die
   SPI-Gruppe `@_spi(Experiments)` (`BrickSearchConfiguration.gaussianVariant`);
   öffentliche API, CLI, GUI und Profilformat unverändert. Beide Achsen in einem
   Commit, weil sie dieselben Funktionen betreffen.

   Performance-Schema (s), alle Varianten mit gleicher Ziegelzahl (10.655):

   | Variante | direct | side-pairs |
   | --- | --- | --- |
   | HalfMasks + Sieb (Standard) | 0,239 | 0,286 |
   | AllMasks + Sieb | 0,313 (+31 %) | 0,369 (+29 %) |
   | HalfMasks + Probedivision | 0,382 (+60 %) | 0,429 (+50 %) |

   Standardwege vorher 0,244/0,295 s, also unverändert. Die Maskenhalbierung
   bestätigt den Gewinn von `gauss-bounds`; das Sieb spart gegenüber
   Probedivision je Kante ein Drittel. Tests: beide Maskenregeln gegen die
   unabhängige Aufzählung, alle vier Varianten × 2 Modi gegen Euklid bis 20.000.

## Explosionsmaß

Clean Build `EulerZiegelCore` Release; Zeilen und Typen in `Sources/Core/Search`;
Spezialisierungen = Symbole „generic specialization“ der Suchfunktionen.

| Stand | Zeilen | Typen | Spezialisierungen | Binary (Byte) | Build (s) |
| --- | --- | --- | --- | --- | --- |
| nach Schritt 2 (`a913187`) | 1.084 | 24 | 20 | 333.776 | 10 |
| 3a Brute Force | 1.211 (+12 %) | 33 | 38 | 381.712 (+14 %) | 8 |
| 3b/3c Gauß | 1.352 (+25 %) | 42 | 50 | 459.424 (+38 %) | 10 |
| 3e Euklid + 4 | 1.586 (+46 %) | 55 | 52 | 531.008 (+59 %) | 12 |

Prozente gegenüber dem Stand nach Schritt 2. Je neue Achse mit zwei Werten
verdoppelt die Spezialisierungen der betroffenen Suchwege (Gauß: 4 Strategien ×
2 Suchwege × 2 Hook-Varianten = 16); Zeilen wachsen dagegen nur um die
Achsendatei und eine `…Work`-Struktur je Suchweg. Schwelle (+50 % Binary/Build)
noch nicht erreicht; der Binärzuwachs ist der Wert, der am schnellsten steigt.

Nach Schritt 4 ist die Binärschwelle (+50 %) mit +59 % überschritten. Schritt 4
selbst bringt +16 % Binary und +17 % Zeilen, aber kaum neue Spezialisierungen
(50 → 52): Der Zuwachs kommt aus neuen Funktionen (Suchvertrag, Beschreibungen,
Euklid-Quellen) und Protokoll-Metadaten, nicht aus Kombinatorik. Die Front-Ends
blieben fast gleich groß (CLI, GUI, Konfiguration: 1.589 → 1.603 Zeilen), obwohl
sie jetzt alle Optionen aller Verfahren bedienen. Die Übernahme trotz
überschrittener Schwelle ist freigegeben [VI].

Nachmessung nach Integration der Sieb-Umbenennung: Zwei frische
`EulerZiegelCore`-Release-Builds für macOS arm64 mit denselben
`xcodebuild`-Einstellungen ergaben 333.168 Byte für `a913187` und 531.024 Byte
für den integrierten Stand, gemessen am Framework-Executable. Das entspricht
+59,4 % (+197.856 Byte). Die Überschreitung der 50-%-Schwelle ist damit bestätigt.
Der Wert beschreibt die Dateigröße des Core-Frameworks. Laufzeit und
Speicherbedarf der Suche werden getrennt gemessen.
4. Fähigkeitsprotokolle und Optionen – umgesetzt (öffentliche API, CLI, GUI und
   Profilformat bewusst gebrochen [VI]).

   - Core: Protokoll `SearchPath` (Verfahren, Modus, Beschreibung, Optionsachsen,
     `prepare`) und Fähigkeitsprotokolle `CountsTriplets`, `UsesSidePairTable`,
     `CountsFilterSteps`. `SearchPaths.all` ist die einzige Liste; der
     Dispatcher sucht darin. Öffentlich: `BrickSearchPath` (Kennung, Optionsachsen,
     Add-ons aus den Konformitäten), `BrickSearchOptionAxis`, `BrickSearchOptions`,
     `BrickSearchContract`. Entfallen: `BrickSearchCapabilities`,
     `BrickSearchFilters`, die SPI `GaussianVariant` und drei Filterfehler.
   - Ein weiterer Suchweg braucht: einen Typ mit `SearchPath` und passenden
     Fähigkeiten, optional eine Achsendatei, und einen Eintrag in
     `SearchPaths.all`. CLI, GUI, Profil, `--capabilities` und Hinweise folgen
     ohne weitere Änderung.
   - CLI `--option <Achse>=<Wert>`, GUI je Achse eine Auswahl, Profil
     `search.options`; alle 18 Profile konvertiert, altes `filters` gibt eine
     klare Meldung.
   - Suchvertrag je Lauf und Batch für die spätere Speicherung.

   Release-CLI 1…10 Mio.: alle Euklid-Quellen (side-pairs) und alle vier
   Gauß-Varianten (direct) sowie Gauß side-pairs mit `masks=all, factors=trial`
   liefern 180.953 Ziegel, 26.809.924 Tripel, Hash `d46e8fa4157ca9ec`.

   | Euklid `generator` | direct (Perf.-Schema) | side-pairs (Perf.-Schema) | side-pairs 1…10 Mio. |
   | --- | --- | --- | --- |
   | mn (Standard) | 0,546 s | 0,198 s | 2,45 s |
   | mn-step | 0,544 s | 0,196 s | 2,47 s |
   | berggren | 0,531 s | 0,220 s (+11 %) | 3,13 s (+28 %) |

   Die Schrittweite bringt bei Euklid nichts Messbares; Berggren ist bei
   side-pairs langsamer (andere Reihenfolge der primitiven Paare beim Skalieren).
   Standardwege aller Verfahren unverändert gegenüber Schritt 3.
