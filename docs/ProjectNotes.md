# ProjectNotes

Diese Datei hält das Zielbild und mögliche spätere Arbeiten fest.
Arbeitsregeln stehen in [AGENTS.md](../AGENTS.md), Nutzung und API in
[README.md](../README.md), Begriffe im [Glossar](Glossar.md).
Abgeschlossene Arbeiten und Entscheidungen stehen im [Changelog](../CHANGELOG.md);
frühere Planungsstände bleiben über Git nachvollziehbar.

## Zielbild [VI]

- Persönliche Neugier und Lernen stehen im Mittelpunkt; praktischer Nutzen oder
  wissenschaftliche Neuheit werden nicht vorausgesetzt. Der eigene Mac mit
  16 GB RAM bildet den Rahmen; Rechenzentrum und Zahlenrekorde sind kein Ziel.
- Verlässliche, vollständige Daten für klar definierte Suchbereiche schaffen.
  Die CLI dient zum Vergleichen und Kontrollieren, die GUI zum Erkunden der Daten
  und zum schrittweisen Lernen von SwiftUI.
- Vor allem primitive Euler-Ziegel betrachten; Skalierungen getrennt behandeln.
  Formen und Kantenverhältnisse vergleichen, unterschiedliche Sortierungen
  erkunden. Die Raumdiagonale ist eine optionale Eigenschaft.
- Die Anzahl primitiver Ziegel mit größter Kante höchstens X untersuchen:
  exakte Zählwerte, vermutetes Wachstum sowie obere und untere Schranken.
  Beobachtung, Vermutung und Beweis ausdrücklich unterscheiden.

## Übergang vom Core zu GUI und CLI [VI]

Der Core soll einen stabilen Stand erreichen, auf dem sich neue Suchideen wie
Gauß mit wenigen, klaren Änderungen einbinden lassen. Jeder Suchweg soll seine
Eigenheiten und Fähigkeiten nachvollziehbar beschreiben. Die gemeinsame
Bereichsausführung und Ergebnisübergabe sollen von weiteren Suchwegen nutzbar
sein. `experiment/addon-modules` erprobt, wie Swift-Typen und Protokolle dabei helfen.

Diese Core-Phase ist abgeschlossen, wenn der Einbau eines weiteren Suchwegs
einen klaren Weg hat und GUI sowie CLI sich auf die dokumentierten Ergebnisdaten
und Kennzahlen verlassen können. Danach gilt als Arbeitsfokus **60 % GUI,
30 % CLI und 10 % Core**. SQL-Speicherung ist ein eigener, zeitlich offener
Arbeitsblock außerhalb dieser Aufteilung.

## Zielbild: nachvollziehbare Datensammlung

- Primitive pythagoräische Tripel und Euler-Ziegel lokal und schrittweise
  sammeln. Ob skalierte Daten dauerhaft gespeichert oder bei Bedarf abgeleitet
  werden, bleibt zu untersuchen.
- Datensätze anhand ihrer kanonischen mathematischen Werte eindeutig erkennen.
  Jeder Datensatz verweist auf seinen Erzeugungslauf und dokumentierte Prüfungen;
  verfügbare Erzeugungsparameter können diese Herkunft ergänzen.
- Vollständigkeit gesondert vom einzelnen Fund festhalten: abgeschlossene
  Suchbereiche mit Grenzen, Suchvertrag, Verfahren und Laufkennung dokumentieren.
  Eine Sortierreihenfolge allein belegt keine lückenlose Abdeckung.
- Einen späteren Dauerlauf so gestalten, dass abgeschlossene Bereiche dauerhaft
  gesichert und nach Unterbrechungen fortgesetzt werden können. Der Bestand soll
  sich schrittweise der jeweils gültigen maximalen Suchkante nähern.
- Je Suchlauf Lauf-ID, Profilname, effektiv angewandte Konfiguration
  einschließlich Überschreibungen, Softwareversion und Git-Stand erfassen.
  Dauer und Abschlussstatus beim Ende des Laufs ergänzen. Funde und
  abgeschlossene Bereiche über die Lauf-ID zuordnen. Damit lassen sich Messungen
  vergleichen und später in SQL gespeicherte Ergebnisse nachvollziehen.
- Hotpath-Untersuchungen bleiben eigenständige Messungen. Unabhängige
  Ergebnisvergleiche und Prüfungen sollen Vertrauen in eine spätere
  Testreferenz schaffen. Beobachtungen und nachgewiesene Vollständigkeit
  unterscheiden.
- SQL-Schema und konkrete Speichertechnik bleiben offen. Der Core bleibt
  unabhängig von der Speicherung.

## Gauß-Strategie

- Das Experiment `experiment/gauss` ist nach `develop` übernommen. `gaussian` ist
  die dritte wählbare Strategie und startete im Modus `side-pairs` (Euklid
  bleibt Standard). Sie erzeugt Partner je größter Kante aus der per Sieb
  bestimmten Primfaktorzerlegung
  (unitäre Zerlegung), mit Erzeuger `(k, w)`. Ergebnisse stimmen in Tests mit
  Euklid und Brute Force überein. Die Laufzeit ist zweitrangig; eine Einordnung
  (`swiftc -O`, ein Worker) ergab bis 1 Mio. 0,69 s gegenüber 0,38 s für Euklid,
  bei identischen Ziegellisten (siehe Changelog).
- Das Speicherexperiment ist auf `experiment/datenspeicherung` pausiert.

Offen für die Fortsetzung:

- `Brick.gaussianFaceGenerators` liefert Erzeuger und Gaußsche Primzerlegung je Fläche;
  erste Beobachtungen in `docs/Experimente/GaussAuswertung.md`. Offen: faire,
  nach Erzeugernorm gewichtete Grundlinie, gehäufte Erzeuger wie `22+17i` mit
  bekannten Ziegelfamilien abgleichen, Nutzung für GUI und Speicherung.
- Ausblick: Die Raumdiagonale ist eine Summe dreier Quadrate; dafür wären
  Quaternionen statt Gaußscher Zahlen der passende Rahmen.

## Add-ons über Hooks

- Experiment `experiment/addons` am 2026-12-12 nach `develop` übernommen [VI]:
  alle fünf Suchwege über Hooks, Filterstatistik
  (Brute Force), Signposts je Bereich; gemessen mit einem und 100 Workern, siehe
  `docs/Experimente/AddonsAuswertung.md`. Filter bleiben Suchvertrag [VI].
  Fähigkeiten je Suchweg als Core-Tabelle, Profil in Blöcken search/run/addOns.
  Offen: Signposts in Instruments
  sichtprüfen; Filterstatistik in der GUI grafisch darstellen; Fortschrittskosten bei
  vielen Workern (Euklid ~12 %) unabhängig vom Experiment.
- Die Lernübung zur modularen Organisation folgt in `experiment/addon-modules`. Leitregel aus den
  Messungen: außen Laufzeitschalter, in der innersten Schleife eigene Typen
  (sonst bis zu 50 % Mehrkosten).

## Gauß direkt

- Experiment `experiment/gauss-direct` am 2026-12-12 nach `develop` übernommen [VI]:
  `gaussian/direct` ohne Seitenpaartabelle,
  schneller und mit deutlich weniger Speicher als `gaussian/side-pairs`, siehe
  `docs/Experimente/GaussDirektAuswertung.md`. Standard bleibt
  Euklid/side-pairs; `gaussian/direct` ist explizit wählbar [VI]. Offen: Baselines
  der neuen Performance-Tests.

## Gauß – unitäre Zerlegung

- Experiment `experiment/gauss-bounds` nach `develop` übernommen [VI]. In beiden Gauß-Wegen
  wird nur eine Maske pro Komplementpaar berechnet. Bis 10 Mio. stimmen die
  Ziegel und Seitenpaarzahlen mit `develop` überein. Im Release-Vergleich rund
  24 % kürzere Laufzeit direkt und 22 % für Seitenpaare (siehe Changelog).

## Nächstes

### Stand und Übergabe [VI, 2026-12-13]

**Teil B `experiment/addon-modules`** (nach `develop` übernommen [VI]).
Alle Schritte umgesetzt und einzeln committet; Auswertung mit Messungen und
Explosionsmaß in [AddonModulesAuswertung.md](Experimente/AddonModulesAuswertung.md).

1. Add-on-Katalog `Sources/Configuration/AddOnCatalog.swift` (CLI, `--help`, GUI daraus).
2. Add-ons je Datei unter `Sources/Core/Search/AddOns/`, `RuntimeHooks` zusammengesetzt.
3. Filter/Strategien als Typen je Verfahren unter `Sources/Core/Search/Filters/`:
   Brute Force `CombinedFilter<Parity, Residue>` (BF 30–46 % schneller),
   Gauß `CombinedGaussian<Masks, Factors>`, Euklid `PrimitiveLegPairSource`
   (`mn`, `mn-step`, `berggren`). Lehre: geöffnete Existentials spezialisieren nicht;
   Auswahl über `…Work`-Protokolle mit statischem Aufruf je Typ.
4. Suchwege als Typen (`SearchPath` + `CountsTriplets`, `UsesSidePairTable`,
   `CountsFilterSteps`), Liste `SearchPaths.all`. Öffentlich `BrickSearchPath`,
   `BrickSearchOptions` (CLI `--option key=value`, GUI je Achse, Profil
   `search.options`), Suchvertrag `BrickSearchContract` an jedem Batch.
   `BrickSearchFilters`/`BrickSearchCapabilities` entfallen; 18 Profile konvertiert.

Kontrollwerte: bis 10 Mio. 180.953 Ziegel, 26.809.924 Tripel, Hash der sortierten
Ziegelliste `d46e8fa4157ca9ec` (alle Varianten). Performance-Tests: Bereiche aus
`EulerZiegelPerformanceTests/MeasurementRange.swift`, je Test ≈ 0,2 s; Baselines
gesetzt [VI], Euklid-SidePairs mit 15 % Toleranz (streut 2–6 %). Unter
`xcodebuild` liegen Euklid-Tests 13–27 % über den in Xcode gesetzten Baselines;
nur vorher/nachher unter gleichen Bedingungen vergleichen.

- Explosionsmaß kumuliert Binary +59,4 % (nach Integration der Sieb-Umbenennung
  erneut gemessen; Schwelle +50 % überschritten). Übernahme freigegeben [VI].
- Diagramme, README und Glossar abgeglichen. Die Laufzeitanzeige in GUI und CLI
  nutzt Swifts lokalisierten Dauerformatstil mit Millisekunden.
  GUI-Optionszeilen für alle sechs Suchwege in der nativen `ScanView` gesichtet.
  Die einzelnen Auswahlwerte und das Öffnen der Menüs sind noch manuell
  in der App zu prüfen.

**Sieb-Umbenennung** (`0f31994` in `develop` übernommen und in Teil B integriert).
`GaussianFactorSieve` heißt `SegmentedFactorSieve`: Das Sieb ist ein segmentiertes
Sieb des Eratosthenes und hat mathematisch keinen Bezug zu Gaußschen Zahlen; der
`Gaussian`-Präfix ist dort irreführend. `GaussianFactorSource` wird zu `FactorSource`,
weil das Protokoll eine abstrakte Zerlegungsschnittstelle beschreibt, nicht etwas
spezifisch Gaußsches. `SieveFactors`, `TrialFactors`, `GaussInt`, `GaussianPrimePower`
sowie alle `Gaussian…`-Typen, die zum Gauß-*Suchweg* gehören
(`GaussianStrategy`, `GaussianMaskRule`, `CombinedGaussian`, `GaussianSidePairSearch`,
`GaussianDirectSearch`), behalten ihren Namen.
Prüfung: Core-Tests grün, CLI-Hash bis 10 Mio. unverändert, kein Einfluss auf Laufzeit.

**Branch `experiment/search-structure`** (Schritt 5.1 auf Basis von `develop`,
Referenz `9a4923e`). Ziel: Gemeinsamkeiten der sechs Suchwege nutzen.

1. Hook-Auswahl für Grundfunktion und Laufzeit-Add-ons zentralisieren.
   Die Filterstatistik bleibt auf `CountsFilterSteps` beschränkt. Damit hat
   Euklid direkt wieder zwei Hook-Spezialisierungen. Das Release-Framework
   wächst gegenüber `develop` von 530.336 auf 534.160 Byte (+0,7 %);
   im WIP waren es 580.064 Byte (+9,4 %).
   Core-Tests grün. Euklid direkt liefert bis 10 Mio. dieselben 180.953
   sortierten Ziegel (SHA-256 `fda231e8f8a77c92d03c006d9e43a55f560b71317c3a062cdaf66ac79161e5ba`)
   und 26.809.924 Tripel.
   Die Release-Performance-Suite ergibt für Euklid direkt im Standard
   −1,0 % ohne und +2,6 % mit Add-ons. `mn-step` liegt im ersten Durchlauf
   bei +6,6 %, in zwei gezielten XCTest-Nachmessungen im Mittel bei +3,7 %
   (0,215 → 0,223 s). Im abwechselnden CLI-Vergleich (neun Läufe je Stand,
   150.000, ein Worker und ein Bereich) für `mn-step` im Median +0,9 % ohne
   und −1,7 % mit Add-ons. Die Ursache der unterschiedlichen Messwerte bleibt
   offen. Im regulären XCTest-Vergleich lag `mn-step` damit über der
   Vergleichsschwelle von +3 %.
   Gezielte XCTest-Nachmessung mit `SWIFT_DETERMINISTIC_HASHING=1` in
   temporären Testkonfigurationen, je drei abwechselnde Läufe mit zehn
   Iterationen: 0,22036 → 0,22007 s im Mittel (−0,1 %). Unter dieser
   kontrollierten Bedingung ließ sich die Mehrlaufzeit nicht reproduzieren.
   Ein Experimentlauf lag weiterhin über seiner gespeicherten
   XCTest-Baseline (+11 % gegenüber erlaubten +10 %). Die Baseline-Dateien
   und Toleranzen blieben unverändert.
2. SidePairs-Gerüst generisch mit Paarquelle je Verfahren (`EuclidScaledPairs`,
   `BruteForcePairs<F>`, `GaussianPartners<S>`); `SidePairCollector` geht darin auf.
3. Ordner je Verfahren: `Search/Euclid/`, `Search/BruteForce/`, `Search/Gaussian/`
   (Direkt, SidePairs, Achsen); Gemeinsames bleibt in `Search/`.
   `project.pbxproj` (Core-Liste, CLI-Ausnahmen) nachziehen.

Prüfung je Schritt: Core-Tests (`xcodebuild test -scheme EulerZiegelCore`),
Performance-Schema vorher/nachher (Standardwege ±3 %, Euklid SidePairs ±5 %),
Release-CLI-Hash bis 10 Mio., Explosionsmaß (`/tmp`-Skript neu anlegen: Zeilen,
Typen, Spezialisierungen per `nm | swift demangle`, Binary, Clean Build).

**Archiv:** `archive/gauss-filter` (Brute-Force-Filter auf Gauß, 3–6 % langsamer, verworfen).

### Weitere Punkte

- Identität, Bereichsabdeckung und Wiederaufnahme zunächst an einem kleinen,
  überprüfbaren Beispiel untersuchen; danach einen ersten Umsetzungsschritt wählen.

- Fortschrittskosten bei vielen Workern mit dem vorhandenen Schalter erneut
  vergleichen und Möglichkeiten zur Verringerung prüfen. Bei Hotpath-Vergleichen
  bleibt Fortschritt standardmäßig eingeschaltet; Messungen ohne Fortschritt
  dienen zur Einordnung seines Anteils.
- Fortschrittsauswertung und Anzeige für CLI und GUI bei konkretem Bedarf
  weiterentwickeln; zusätzliche Core-Daten sind noch nicht festgelegt.
- Zusätzliche Eigenschaften oder Sortierungen zum Erkunden der Ziegel bei
  konkretem Bedarf auswählen.
- Eine exakte Raumdiagonalenprüfung für die Darstellung bei Bedarf ergänzen;
  die angezeigten Näherungswerte erlauben keine solche Klassifikation.
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen.
  Die GUI und die CLI sammeln derzeit sämtliche Ziegel im Speicher;
  die öffentliche Bereichsfolge allein beseitigt diese Speichergrenze nicht.

GPU-Ansätze und Rechenzentrumsbetrieb bleiben zurückgestellt. Performance wird
in optimierten Builds mit reproduzierbaren Eingaben verglichen; ältere
Experimentmessungen sind nicht automatisch Messwerte des aktuellen Core.
