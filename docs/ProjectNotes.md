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

### `Sources/Configuration` aufteilen: Configuration und Storage [CA]

`Sources/Configuration` enthält heute zwei fachlich verschiedene Gruppen.
Entscheidung [VI]: Jetzt aufteilen, ohne MariaDB abzuwarten.
Abhängigkeitsrichtung: `Storage → Configuration → Core`; `Configuration` kennt `Storage` nicht.

**Dateien nach `Sources/Storage/` verschieben**

| Datei | Grund |
|---|---|
| `BrickStoreSQLite.swift` | SQLite-Implementierung |
| `BrickSearchStore.swift` | Protokolle `BrickSearchStore`, `BrickSearchCheckStore` |
| `BrickSearchRun.swift` | Laufmetadaten (Kennung, Status, Vertrag) |
| `StoredSearch.swift` | Gemeinsamer Suchlauf-Ablauf |
| `StoredCheck.swift` | Gemeinsamer Prüflauf-Ablauf |
| `StoreLocation.swift` | Einstieg zur DB-Datei (Pfad, Umgebungsvariable) |

**In `Sources/Configuration/` verbleiben**

`RunProfile`, `RunProfileStore`, `AddOnCatalog`, `CapabilityText`,
`FilterStatisticsText`, `RunDurationFormat`, `StoreViewModelTests` bleibt
wo er liegt (prüft `StoreViewModel`, der in GUI liegt).

**Vorgehen**

1. Ordner `Sources/Storage/` anlegen.
2. Die sechs Dateien in Xcode in das neue Verzeichnis verschieben
   (Datei in Xcode ziehen oder Finder + „Add Files"); Target-Membership
   für CLI, GUI und Tests wie bisher sicherstellen.
3. Bauen – es sind keine Import- oder Typänderungen nötig,
   da beide Gruppen kein eigenes Swift-Modul bilden.
4. `AGENTS.md` anpassen: `Sources/Configuration` und `Sources/Storage`
   je mit einem Satz beschreiben; Abhängigkeitsrichtung festhalten.
5. `README.md` anpassen: Quellstruktur-Tabelle und den Satz
   „`Sources/Configuration` enthält Dateiformat und Dateiverwaltung …"
   auf die zwei Ordner aufteilen.
6. Bauen und alle Tests ausführen; keine inhaltlichen Änderungen erwartet.

### Projektordnung gemeinsam erarbeiten ✓ [CA]

Abgeschlossen. Ergebnisse in `AGENTS.md` festgehalten:
- Bereiche: `Core`, `Configuration`, `Storage`, `GUI`, `CLI`, `Profiles`.
- Entwurfsprinzipien: Korrektheit vor Struktur, Abstraktion nur mit Anlass,
  außen flexibel/innen konkret, Struktur folgt Fachlichkeit, Aufräumen gehört dazu.

## Backlog

### GUI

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
