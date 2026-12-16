# ProjectNotes

Offene Aufgaben und Prioritäten. Oben steht das Nächste, darunter der Backlog
nach Themen, am Ende das Zielbild als Referenz.

- Erledigtes und Entscheidungen: [Changelog](../CHANGELOG.md)
- Experimente, Messungen und mathematische Beobachtungen:
  [Forschungslog](Forschungslog.md), ausführlich unter `docs/Experimente/`
- Arbeitsregeln: [AGENTS.md](../AGENTS.md), Nutzung und API: [README.md](../README.md),
  Begriffe: [Glossar](Glossar.md)

Rückblicke gehören nicht hierher; frühere Planungsstände bleiben über Git nachvollziehbar.

## Nächstes

Reihenfolge und Auswahl legt [VI] fest; Vorschläge [CA].

### GUI-Umbau: NavigationSplitView-Cockpit [CA]

#### Schritt 2 – DB-Anbindung und Reihen-Liste

**Ziel**

Eine Datenbank auf Anfrage öffnen und ihre Reihen anzeigen.

**Voraussetzungen**

Vorab lesen – `BrickStoreSQLite.swift`, `StoreLocation.swift`, `BrickSearchStore.swift`,
`StoredSearch.swift`.

**Umfang**

Die App öffnet die Ablage nur auf Anfrage [VI].
Später folgen Läufe-Liste, Ziegel-Liste, DB-Stats, Scan-Anbindung an die Ablage.

**Vorgehen**

1. `StoreViewModel` als `@Observable final class` in `Sources/GUI` anlegen.
   - Hält optional ein geöffnetes `BrickStoreSQLite` (`var store: BrickStoreSQLite?`).
   - `open(url: URL) throws` öffnet oder ersetzt die Ablage.
   - `reload() throws` liest `store.series()` und `store.runs()` neu ein und speichert
     die Ergebnisse als `var series: [BrickStoreSQLite.Series]` und `var runs: [BrickSearchRun]`.
   - Fehler landen in `var errorMessage: String?`, analog zu `ScanViewModel`.
   - `StoreViewModel` kennt `ScanViewModel` nicht; beide bleiben unabhängig.
2. `EulerZiegelApp` erstellt ein `@State private var storeViewModel = StoreViewModel()`.
3. Sidebar erhält einen zweiten Eintrag „Reihen“ (neuer `AppDestination`-Case).
4. Neuer View `SeriesListView(viewModel: StoreViewModel)` in `Sources/GUI`:
   - Tabelle mit einer Zeile je `BrickStoreSQLite.Series`:
     Reihenname (`name`), Bereiche (`ranges`), größte abgedeckte Kante (`upperEdge`),
     Ziegel (`bricks`), geprüfte Bereiche (`checkedRanges`).
   - Leer-Zustand: „Keine Datenbank geöffnet“ bzw. „Keine Reihen vorhanden“.
   - Schaltfläche „Datenbank öffnen…“ ruft einen `fileImporter` für `.sqlite`-Dateien auf
     und übergibt die URL an `storeViewModel.open(url:)`.
   - Fehler des `StoreViewModel` als `.alert` anzeigen.

**Prüfung**

Die App bauen, `dev.sqlite` öffnen und die angezeigten Zahlen je Reihe mit der CLI-Ausgabe vergleichen.

#### Schritt 3 – Läufe-Liste

**Ziel**

Läufe der geöffneten Datenbank mit Status und Details anzeigen.

**Voraussetzungen**

Vorab lesen – `BrickSearchStore.swift` (`BrickSearchRun`, `BrickSearchRunStatus`),
`BrickStoreSQLite.swift` (`runs()`). Schritt 2 muss abgeschlossen sein.

**Umfang**

Später folgen Ziegel-Liste, DB-Stats, Scan-Anbindung.

**Vorgehen**

1. Sidebar erhält einen dritten Eintrag „Läufe“ (neuer `AppDestination`-Case).
2. Neuer View `RunsListView(viewModel: StoreViewModel)` in `Sources/GUI`:
   - Tabelle mit einer Zeile je `BrickSearchRun` aus `storeViewModel.runs`,
     neueste zuerst (nach `startedAt` absteigend):
     Start (`startedAt`, formatiert), Profilname (`profileName`), Reihe
     (aus `contract.series` gekürzt auf Suchweg und Optionen), Bereich
     (`contract.edges`), Dauer (`seconds`, formatiert als `m:ss` oder `–`),
     Status (`status`: `finished` ✓, `cancelled` ⚠, `failed` ✗, `running` …),
     Art (`checkedSeries == nil` → „Suche“, sonst „Prüfung“).
   - Leer-Zustand analog zu `SeriesListView`.
   - Auswahl einer Zeile zeigt in einem `GroupBox`-Bereich darunter die vollständigen
     Laufdetails: UUID, Core-Version, Git-Stand, vollständige Optionen.
3. `StoreViewModel.reload()` lädt bereits `runs`; keine weiteren Core-Änderungen nötig.

**Prüfung**

Die App bauen und manuell prüfen. Läufe aus `dev.sqlite` erscheinen mit korrekten Status-Symbolen.

#### Schritt 4 – Ziegel-Liste und DB-Stats

**Ziel**

Ziegel je Reihe untersuchen und Kennzahlen der Datenbank anzeigen.

**Voraussetzungen**

Vorab lesen – `BrickStoreSQLite.swift` (`bricks(series:)`, `series()`),
`ScanViewModel.swift` (`BrickRow`, `BrickDetails`). Schritt 3 muss abgeschlossen sein.

**Umfang**

Die Scan-Anbindung an die Ablage folgt später.

**Vorgehen**

1. Sidebar erhält zwei weitere Einträge „Ziegel“ und „DB-Stats“ (neue `AppDestination`-Cases).
2. Neuer View `BricksListView(viewModel: StoreViewModel)` in `Sources/GUI`:
   - Picker zur Reihenauswahl aus `storeViewModel.series`; ohne DB oder Reihen Leer-Zustand.
   - Tabelle der Ziegel der gewählten Reihe (`storeViewModel.bricks(series:)`);
     Spalten a, b, c wie in `ScanView`; numerisch sortierbar.
   - Auswahl zeigt `BrickDetails` (aus `ScanView` in eine eigene Datei auslagern,
     damit beide Views sie nutzen können).
   - `StoreViewModel` erhält `func bricks(series: String) throws -> [BrickRow]`,
     das `store.bricks(series:)` aufruft und in `BrickRow`-Werte umwandelt.
   - Paginierung analog zu `BrickResultsTable` in `ScanView` (ab 1.000 Einträgen).
3. Neuer View `StatsView(viewModel: StoreViewModel)` in `Sources/GUI`:
   - Kennzahlen der geöffneten Datenbank auf einen Blick:
     Datenbankpfad, Schemaversion (`BrickStoreSQLite.schemaVersion`),
     Reihenanzahl, Gesamtzahl primitiver Ziegel (`bricks`-Tabelle), Laufanzahl,
     Anzahl Prüfläufe, Anzahl übereinstimmender Prüfbereiche.
   - Alle Werte kommen aus `storeViewModel.series` und `storeViewModel.runs`;
     kein zusätzlicher SQL-Zugriff nötig.
   - Schaltfläche „Neu laden“ ruft `storeViewModel.reload()` auf.
4. `BrickDetails` aus `ScanView.swift` in eine eigene Datei `BrickDetails.swift`
   in `Sources/GUI` verschieben; `ScanView` importiert sie weiterhin.

**Prüfung**

Die App bauen und manuell prüfen. Ziegel einer Reihe erscheinen, Details klappen auf,
   Stats-Zahlen stimmen mit `--series`-Ausgabe der CLI überein.

#### Schritt 5 – Scan an DB anbinden

**Ziel**

GUI-Scans optional in der geöffneten Datenbank speichern und bereits abgedeckte Bereiche überspringen.

**Voraussetzungen**

Vorab lesen – `StoredSearch.swift`, `StoreLocation.swift`, `ScanViewModel.swift`,
`StoreViewModel.swift` (aus Schritt 2). Schritte 2–4 müssen abgeschlossen sein.

**Umfang**

[VI] `storesResults` gehört zum temporären GUI-Zustand in `ScanViewModel`.
Profilformat und `CodingKeys` bleiben unverändert.

**Vorgehen**

1. `ScanView` erhält im Abschnitt „Lauf“ einen Toggle „In Datenbank ablegen“
   (`viewModel.storesResults: Bool`), der nur aktiv ist, wenn
   `storeViewModel.store != nil`. Ist keine DB geöffnet, bleibt er ausgegraut mit
   Hinweis „Keine Datenbank geöffnet“.
2. `ScanViewModel` setzt `storesResults` beim App-Start und beim Profilwechsel auf `false`.
3. `ScanViewModel` erhält eine zweite `scan(store:)`-Variante, die intern `StoredSearch`
   nutzt: fehlende Bereiche bestimmen, nur diese rechnen, jeden Batch sofort ablegen.
   Die bestehende `scan()`-Variante (ohne DB) bleibt unverändert.
4. `EulerZiegelApp` übergibt `storeViewModel.store` an `ScanViewModel.scan(store:)`,
   wenn `scanViewModel.storesResults` gesetzt ist.
5. Nach Abschluss oder Abbruch eines Store-Scans ruft `ScanViewModel` intern
   `storeViewModel.reload()` auf, damit Reihen- und Läufe-Liste aktuell bleiben.

**Prüfung**

Die App bauen und folgende Fälle manuell prüfen.

- Scan ohne DB: Verhalten unverändert.
- Scan mit DB, vollständig abgedeckter Bereich: sofort fertig, keine neuen Einträge.
- Scan mit DB, neuer Bereich: Ziegel erscheinen in `SeriesListView` nach Abschluss.
- Abbruch: Lauf in DB als `cancelled`, bereits gelieferte Bereiche bleiben.
- Nach einem Profilwechsel oder Neustart ist „In Datenbank ablegen“ ausgeschaltet.

### Projektordnung gemeinsam erarbeiten [CA]

**Ziel**

Für neue und bestehende Dateien soll nachvollziehbar sein, wohin sie gehören,
wie sie heißen und welche Stilregeln gelten.

**Umfang**

Die vorläufigen Bereiche stehen in [AGENTS.md](../AGENTS.md#projektordnung).
Die Bestandsaufnahme lässt Code und Ordnerstruktur unverändert.

**Vorgehen**

1. Je Bereich an einem Beispiel Zuständigkeit, Ablage, Benennung und Stil beschreiben.
   Zugehörige Tests und Dokumentation einbeziehen.
2. Überschneidungen zuerst an Profilen, Daten/SQL und Configuration klären.
   Wo gehört etwa eine Änderung am JSON-Format hin, wo ein neues Laufprofil?
3. Gemeinsame Regeln und nötige Ausnahmen mit [VI] abstimmen. Vereinbarte Regeln
   in `AGENTS.md` festhalten und konkrete Aufräumarbeiten getrennt einplanen.

**Prüfung**

Für jeden Bereich eine typische Änderung anhand der Regeln zuordnen.
Offene Grenzfälle als Fragen festhalten.

## Backlog

### GUI

- Fensterhöhe nach dem GUI-Umbau erneut prüfen. Die Mindesthöhe von 1.320 Punkten
  ist vorläufig [VI]. Starthöhe und Mindesthöhe getrennt festlegen.
- Filterstatistik grafisch darstellen.
- Zusätzliche Eigenschaften oder Sortierungen zum Erkunden der Ziegel bei
  konkretem Bedarf auswählen.
- Exakte Raumdiagonalenprüfung für die Darstellung bei Bedarf ergänzen; die
  angezeigten Näherungswerte erlauben keine solche Klassifikation.

### CLI und Ausgabe

- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen. GUI und
  CLI sammeln derzeit sämtliche Ziegel im Speicher; die öffentliche
  Bereichsfolge allein beseitigt diese Speichergrenze nicht.

### Core und Performance

- Fortschrittskosten bei vielen Workern (Euklid ~12 %) mit dem vorhandenen
  Schalter erneut vergleichen und Verringerung prüfen. Bei Hotpath-Vergleichen
  bleibt Fortschritt eingeschaltet; Messungen ohne Fortschritt ordnen seinen
  Anteil ein.
- Fortschrittsauswertung und Anzeige für CLI und GUI bei konkretem Bedarf
  weiterentwickeln; zusätzliche Core-Daten sind noch nicht festgelegt.
- Signposts in Instruments sichtprüfen.
- Entscheidung [VI]: `gaussian/direct` als Standard für Gauß oder beide Modi
  gleichrangig behalten (`docs/Experimente/GaussDirektAuswertung.md`).
- Optional: schnelleres Laufzeitniveau von Euklid SidePairs gezielt festhalten
  (Registerbelegung der Skalierschleife, siehe
  `docs/Experimente/EuclidSidePairsLaufzeitniveaus.md`). Bis dahin Euklid
  SidePairs nur vorher/nachher unter gleichen Bedingungen vergleichen.

### Daten und Speicherung

- Ergebnisablage erweitern nach Bedarf [VI]: Profilfeld statt nur CLI `--store`,
  GUI-Anbindung (Bestand und Prüfstand erkunden, Lücken anzeigen); Umgang mit Tripeln
  und skalierten Ziegeln.
- Prüfläufe mit langsamen Verfahren (Brute Force) brauchen kleine Bereiche; Prüfung
  großer abgelegter Bereiche in Teilstücken bei Bedarf klären.
- Entscheidung [VI]: Bis auf Weiteres nur SQLite. MariaDB (läuft auf dem NAS) erst als
  zweite Umsetzung von `BrickSearchStore`, wenn das Schema zur Ruhe gekommen ist.
- Offen aus dem Speicherexperiment (`archive/datenspeicherung`): Handhabung großer
  Such- und Prüfbereiche, Dauerlauf, mehrere Schreiber, Stromausfall, verlässliche
  Testreferenz.

### Mathematik und Forschung

- Gauß-Erzeuger (`Brick.gaussianFaceGenerators` im Test-Target, erste Beobachtungen in
  `docs/Experimente/GaussAuswertung.md`): faire, nach Erzeugernorm gewichtete
  Grundlinie; gehäufte Erzeuger wie `22+17i` mit bekannten Ziegelfamilien
  abgleichen; Nutzung für GUI und Speicherung.
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- Ausblick: Die Raumdiagonale ist eine Summe dreier Quadrate; dafür wären
  Quaternionen statt Gaußscher Zahlen der passende Rahmen.

## Zurückgestellt

- GPU-Ansätze und Rechenzentrumsbetrieb.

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
- Performance wird in optimierten Builds mit reproduzierbaren Eingaben
  verglichen; ältere Experimentmessungen sind nicht automatisch Messwerte des
  aktuellen Core.

### Übergang vom Core zu GUI und CLI

Der Core soll einen stabilen Stand erreichen, auf dem sich neue Suchideen wie
Gauß mit wenigen, klaren Änderungen einbinden lassen. Jeder Suchweg soll seine
Eigenheiten und Fähigkeiten nachvollziehbar beschreiben. Die gemeinsame
Bereichsausführung und Ergebnisübergabe sollen von weiteren Suchwegen nutzbar
sein. Grundlage sind die Suchweg-Typen mit `SearchPath`, Fähigkeitsprotokollen
und dem gemeinsamen Gerüst `SidePairTable.scan` (siehe AGENTS.md, Architektur).

Diese Core-Phase ist abgeschlossen, wenn der Einbau eines weiteren Suchwegs
einen klaren Weg hat und GUI sowie CLI sich auf die dokumentierten Ergebnisdaten
und Kennzahlen verlassen können. Den Einbauweg beschreibt AGENTS.md; ob die
Phase abgeschlossen ist, entscheidet [VI]. Danach gilt als Arbeitsfokus **60 % GUI,
30 % CLI und 10 % Core**. SQL-Speicherung ist ein eigener, zeitlich offener
Arbeitsblock außerhalb dieser Aufteilung.

### Nachvollziehbare Datensammlung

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
