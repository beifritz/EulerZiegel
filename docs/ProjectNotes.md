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
- Einstellungen, Versionsstände und Laufzeiten für nachvollziehbare Vergleiche
  erfassen; Hotpath-Untersuchungen bleiben eigenständige Messungen. Unabhängige
  Ergebnisvergleiche und Prüfungen sollen Vertrauen in eine spätere Testreferenz
  schaffen. Beobachtungen und nachgewiesene Vollständigkeit unterscheiden.
- Speicherformat, Sortierreihenfolge und konkrete Speichertechnik sind offen.
  Der vorhandene Core bleibt unabhängig von der Speicherung.

## Gauß-Strategie

- Das Experiment `experiment/gauss` ist nach `develop` übernommen. `gaussian` ist
  die dritte wählbare Strategie (nur `side-pairs`, keine Filter; Euklid bleibt
  Standard): Partner je größter Kante aus ihrer per Sieb bestimmten Primfaktorzerlegung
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
- Lernbeispiel `docs/Experimente/ProtocolLesson.swift` (kein Target, eigenständig mit
  `swiftc` ausführbar): Pflicht-Eigenschaften und -Funktionen, Standardverhalten per
  Erweiterung, `associatedtype`, Zusammensetzen, generisch gegenüber `any`
  (Filter zur Laufzeit gewählt: ~1,8× langsamer).
- Option [VI, vorgemerkt, Lernübung]: Modulare Add-ons und Filter, später als
  `experiment/addon-modules` von `experiment/addons`. Schritte, je einzeln messen:
  1. Beschreibende Daten je Add-on (JSON-Schlüssel, CLI-Option, GUI-Beschriftung,
     Standard, allgemein/wegabhängig); JSON, CLI und GUI daraus ableiten, ohne
     Hotpath-Risiko.
  2. Je Add-on eine Datei; `RuntimeHooks` aus kleinen Typen zusammensetzen
     (nur äußere Add-ons mit Laufzeitschaltern).
  3. Filter als Typen für Brute Force, inklusive Schrittweite der Direktsuche.
  4. Protokoll `SearchPath`, das die Fähigkeiten zu den Suchwegen verlagert.
     Variante: Fähigkeitsprotokolle (`CountsTriplets`, `UsesSidePairTable`,
     `AcceptsFilters`) statt der handgeschriebenen Tabelle; die Tabelle entsteht aus
     den Konformitäten, und z. B. die Reservierung ist für Wege ohne Tabelle nicht
     aufrufbar. Lernbeispiel `docs/Experimente/CapabilityLesson.swift`.
  Leitregel aus den Messungen: außen Laufzeitschalter, in der innersten Schleife
  eigene Typen (sonst bis zu 50 % Mehrkosten).

## Gauß direkt

- Experiment `experiment/gauss-direct` am 2026-12-12 nach `develop` übernommen [VI]:
  `gaussian/direct` ohne Seitenpaartabelle,
  schneller und mit deutlich weniger Speicher als `gaussian/side-pairs`, siehe
  `docs/Experimente/GaussDirektAuswertung.md`. Standard bleibt
  Euklid/side-pairs; `gaussian/direct` ist explizit wählbar [VI]. Offen: Baselines
  der neuen Performance-Tests.

## Nächstes

### Geplant [VI, 2026-12-13]

**Teil A: `experiment/gauss-filter`** (von `develop`)

- Filter `parity`/`residues` und Filterstatistik für `gaussian/direct` und
  `gaussian/side-pairs`. Bei Gauß sind alle Paare `(a, b)` schon pythagoräisch;
  die Filter wirken erst bei der dritten Fläche `b² + c²`:
  - Parität: Zwei ungerade Partner sind nur bei geradem `a` möglich, dann gilt
    `b² + c² ≡ 2 mod 4`.
  - Residuen: unmöglicher Rest modulo 16.
  - Euklid bleibt filterlos.
- Umsetzung:
  - In `GaussianDirectSearch` in der Paarschleife.
  - Für Gauß-SidePairs über eine eigene Variante von `SidePairCollector.addPair`,
    nur von Gauß aufgerufen; Euklid und Brute Force bleiben unverändert.
- Variante einmal je Lauf in `prepare` wählen (Vorlage: `BruteForceSidePairSearch`
  mit `FilterCountingHooks`). Ohne Filter und Statistik bleibt der bisherige Pfad.
- `BrickSearchCapabilities`: beide Gauß-Wege mit Filtern und `filterStatistics`;
  Fehlertext und DocC anpassen.
- Statistik: Kandidaten = Partnerpaare `(b, c)`, Treffer = Ziegel,
  `candidates = parityRejected + residueRejected + squareChecks`.
- Tests:
  - 4 Filterkombinationen × 2 Gauß-Modi liefern dieselben Ziegel und Tripelzahlen
    wie Euklid;
  - Statistik-Invarianten;
  - Hook-Tests;
  - zwei neue Performance-Tests (Baselines setzt [VI]).
- Messung: Release-Build, 1…10 Mio., 1 Worker, Median aus 3, alle Filter × beide
  Modi; Euklid als Kontrolle; Hash-Vergleich der Ziegellisten.
- Doku: `docs/Experimente/GaussFilterAuswertung.md`, README, Glossar, beide
  Diagramme (AGENTS.md), CHANGELOG. Danach entscheidet [VI] über die Übernahme.

**Teil B: `experiment/addon-modules`** (von `develop`, nach Teil A; Lernübung)

Alle vier Schritte der Option „Modulare Add-ons und Filter“ (oben). Je Schritt
Performance-Tests gegen die Baselines und ein eigener Commit; verlangsamt ein
Schritt die Suche, kommt er nicht durch.
1. Katalog `Sources/Configuration/AddOnCatalog.swift` mit beschreibenden Daten je
   Add-on (JSON-Schlüssel, CLI-Option, GUI-Beschriftung, Art, Standard,
   allgemein/wegabhängig, KeyPath). CLI-Einlesen, `--help` und GUI-Abschnitte
   daraus; ein Test gleicht die JSON-Schlüssel mit dem Katalog ab.
2. Add-ons je Datei unter `Sources/Core/Search/AddOns/`; `RuntimeHooks` setzt sich
   daraus zusammen (nur äußere Add-ons, Laufzeitschalter); Profiler-Frames prüfen.
3. Filter als Typen (`NoFilter`, `ParityFilter`, `ResidueFilter`,
   `ParityResidueFilter`, inklusive Schrittweite der Direktsuche); Brute Force
   und Gauß generisch darüber; die Zahl der Spezialisierungen dokumentieren.
4. Fähigkeitsprotokolle wie in `docs/Experimente/CapabilityLesson.swift`: Die
   Tabelle entsteht aus den Suchweg-Typen, der Dispatcher wird zur Liste; die
   öffentliche API bleibt gleich.

Danach `docs/Experimente/AddonModulesAuswertung.md` (Lesbarkeit, Laufzeit,
Spezialisierungen, Kompilierzeit) und Entscheidung [VI].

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
