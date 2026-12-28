# ProjectNotes

Offene Arbeit in Meilensteinen. Jeder Meilenstein hat ein Ziel, wenige Schritte
und eine Prüfung und endet mit einer Minor-Version. Der Backlog ist nach ABC
geordnet, je Eintrag mit Bereich der [Quellstruktur](../AGENTS.md#projekt--eulerziegel). Neue Ideen kommen zuerst in den
[Eingang](#ideen-eingang).

- Erledigtes und Entscheidungen: [Changelog](../CHANGELOG.md)
- Messungen und Beobachtungen: [Forschungslog](Forschungslog.md),
  ausführlich im [Experimentverzeichnis](Experimente/README.md)
- Ausführliche Ideen: [Entwürfe](Entwuerfe/)
- Arbeitsregeln: [AGENTS.md](../AGENTS.md), Nutzung: [README.md](../README.md) und [Anleitung](Anleitung.md),
  Begriffe: [Glossar](Glossar.md)

[VI] legt Reihenfolge und Umfang der Meilensteine fest. [CA] kennzeichnet Vorschläge.

## Meilensteine

Reihenfolge [VI]: Datenbank, Configuration, Profile, danach Tests [CA]. Jede Sichtung folgt dem
Muster von M21 (`docs/Entwuerfe/Core.md`): Befundliste (behalten, raus, verschieben, Prinzip,
Aufrufer), [VI] entscheidet je Zeile, Umsetzung in kleinen Commits, Ergebnisse unverändert.
Die Tests des jeweiligen Bereichs werden mitgesichtet; M25 sichtet die ganze Suite. [CA]

### M22 – Datenbank sichten (App 0.46.0)

**Ziel:** `Sources/Storage` ist schlank, nach den [Prinzipien](Prinzipien.md) gesichtet und frei
von Aufgaben anderer Bereiche; Schema und Prüfabläufe sind unverändert, sofern [VI] nichts
anderes entscheidet. Ausgerichtet auf die Veröffentlichung ([Entwurf GitHub](Entwuerfe/GitHub.md)):
Ein fremder Leser versteht Aufbau und Namen, private Angaben fehlen. Neue Storage-Funktionen
folgen erst nach M25. [VI]

**Vorgehen**

1. Befundliste `docs/Entwuerfe/Storage.md` je Datei oder Typ: Zweck, Aufrufer (CLI, GUI,
   Configuration, nur Tests), Befund, Prinzip, Entscheidung. Dazu Schema und Tabellen gegen
   `docs/Ergebnisablage.md` und `docs/diagramme/storage/`, Storage-Tests auf Doppelungen. Erledigt.
2. [VI] entscheidet je Zeile. Erledigt: alle wie empfohlen.
3. Umsetzen in kleinen Commits; Verschiebungen nur mit Freigabe [VI]. Erledigt.
4. Datenbankort der GUI wie bei der CLI [VI]: beim Start die zuletzt geöffnete Datenbank öffnen,
   „Neu…“ schlägt den Ordner der zentralen Datenbank vor, `EULERZIEGEL_STORE` gilt auch in der
   GUI (Debug-App und `ezd` teilen `Daten/dev.sqlite`). Erledigt.
5. Ergebnisablage, Diagramme unter `storage/` und `anwendung/`, Glossar, CHANGELOG und
   Versionssprung nachziehen.

**Prüfung:** Jede Zeile entschieden. Debug und Release ohne Warnung, Unit-Tests grün,
bestehende Datenbanken öffnen und prüfen ohne Befund. `rendern.sh -c` ohne Befund.

### M23 – Configuration sichten (App 0.47.0)

**Ziel:** `Sources/Configuration` enthält nur Profilformat und Darstellungshilfen für CLI und
GUI, ohne SQL und ohne Aufgaben von Storage oder der Oberflächen. [VI]

**Vorgehen**

1. Befundliste `docs/Entwuerfe/Configuration.md` nach demselben Muster, mit den
   Configuration-Tests.
2. [VI] entscheidet je Zeile.
3. Umsetzen in kleinen Commits.
4. `docs/Profilformat.md`, Diagramm `anwendung/`, Glossar, CHANGELOG und Versionssprung nachziehen.

**Prüfung:** Jede Zeile entschieden. Debug und Release ohne Warnung, Unit-Tests grün, alle
Profile unter `Profiles/` laden unverändert.

### M24 – Profile sichten (App 0.48.0)

**Ziel:** `Profiles/` enthält nur genutzte, gültige und benannte Laufprofile; jedes hat einen
Zweck (CLI, Tests, Experimente, Referenz). [VI]

**Vorgehen**

1. Befundliste `docs/Entwuerfe/Profile.md` je Profil: Zweck, Nutzer (Tests, Skripte, Doku,
   Experimente), Befund (behalten, raus, zusammenlegen), Entscheidung.
2. [VI] entscheidet je Zeile.
3. Umsetzen; Verweise in Tests, Skripten und Doku mitziehen.
4. `docs/Profilformat.md`, CHANGELOG und Versionssprung nachziehen.

**Prüfung:** Jede Zeile entschieden. Jedes verbliebene Profil lädt und läuft; keine toten
Verweise in Tests, Skripten und Doku.

### M25 – Tests sichten (App 0.49.0)

**Ziel:** Unit- und Performancetests haben einen angemessenen Umfang ohne Doppelungen und
wirkungslose Prüfungen; die volle Suite läuft stabil. Stand: 301 Testfunktionen (649 Fälle),
30 Laufzeitwächter, Testcode 6.900 zu 15.000 Zeilen Quellcode. [VI]

**Vorgehen**

1. Befundliste `docs/Entwuerfe/Tests.md` je Testdatei: geprüfte Aussage, Doppelungen,
   wirkungslose Prüfungen, Laufzeit; nach AGENTS.md „Testpflege“.
2. [VI] entscheidet je Zeile.
3. Umsetzen; dabei `ScanLifecycleTests/restartBruteForce` (zeitweise rot in der vollen Suite)
   klären.
4. CHANGELOG und Versionssprung nachziehen.

**Prüfung:** Jede Zeile entschieden. Volle Suite dreimal hintereinander grün, Laufzeitwächter
im Rahmen; die Suchwege liefern auf den Referenzprofilen dieselben Ziegel.

### Nach M25: Storage weiterentwickeln [VI]

Eigenes Zeitfenster für Storage, Ziel und Schritte legt [VI] nach M25 fest. Kandidaten:
Ablage primitiver Tripel (C), Reservierungstabelle für CLI und GUI zugleich und Schemaregeln
als Trigger oder `CHECK` (beide Geparkt).

## Backlog

ABC-Einordnung nach Nutzen für das [Zielbild](#zielbild-vi) und Aufwand; vorn steht der
Bereich der [Quellstruktur](../AGENTS.md#projekt--eulerziegel). Innerhalb einer Klasse ohne feste
Reihenfolge. [VI] wählt Meilensteine bevorzugt aus A.

### A – hoher Nutzen, bald angehen

Derzeit leer; [VI] entscheidet beim nächsten Meilenstein über den Ideen-Eingang.

### B – sinnvoll, später oder als Ergänzung

- **Storage:** Zählreihe N(X) außerhalb der App auswerten: SQL-Abfrage auf `bricks` in TablePro
  oder Python, Export als CSV. Die vollständige Grenze (`SQLiteStore.countSeries`) muss die
  Abfrage aus `ranges` nachbilden. Eine View im Schema oder `--stats` als CSV/JSON erst, wenn
  sich die Auswertung extern bewährt hat [VI].
- **GUI:** Für eine Klassifikation der Raumdiagonale eine exakte Prüfung ergänzen.
  Die angezeigte Näherung genügt dafür nicht.
- **GUI:** Hilfe im Menü aus README und Glossar speisen; Übersetzung über den String Catalog. [VI]
- **Mathematik:** [Kleine Diagonalabstände](Experimente/Diagonalabstaende/README.md) ohne obere
  Suchgrenze untersuchen. Für gerades `a` und ungeraden Partner bleibt Abstand 1
  offen, für ungerades `a` bleiben 2, 6, 8 und 10. Allgemeine Beweise oder
  Gegenbeispiele für beide Partnerrollen suchen. [CA]
- **Mathematik:** Gauß-Erzeuger (`Brick.gaussianFaceGenerators` im Test-Target, erste Beobachtungen in
  `docs/Experimente/Gauss/README.md`): faire, nach Erzeugernorm gewichtete
  Grundlinie; gehäufte Erzeuger wie `22+17i` mit bekannten Ziegelfamilien
  abgleichen; Nutzung für GUI und Speicherung.
- **Mathematik:** Plauderstunde Gauß [VI]: gemeinsam durchgehen, warum er der schnellste Suchweg
  ist (Zerlegung statt Probieren, Sieb je Block, Zahl der Erzeuger); dazu Messung Sieb gegen
  Probedivision (`factors=trial`).
- **Core:** Drehzahlmesser Bereich 3 [VI]: Fortschritt innerhalb einer größten Kante a, wenn einzelne
  Kanten sehr lange dauern; der Core meldet heute nur den Fortschritt innerhalb eines Pakets.

### C – nur mitnehmen

Core-Einträge erst mit der nächsten fachlichen Core-Änderung.

- **GUI:** Beim Start einen veralteten Link `~/.local/bin/eulerziegel` (zeigt auf andere oder fehlende App) erkennen und Aktualisieren anbieten; andocken an „Befehlszeile einrichten“ (M20, F28).
- **Core:** Die [Prioritätsanhebung bei `worker.value`](Experimente/LangeLaeufe/README.md)
  mit einer lesbaren Instruments-Spur gegenprüfen. Die M5-Aufnahme lieferte
  keine Task-Zustände; der Log-Zugriff fehlte damals und ist inzwischen eingerichtet. [CA]
- **Core:** Prüfen, ob sich das schnellere [Laufzeitniveau von Euklid SidePairs](Experimente/EuclidSidePairsLaufzeitniveaus/README.md)
  über die Registerbelegung der Skalierschleife reproduzieren lässt. Neu (26.12.2026): Im
  Xcode-Build springen die vier XCTest-Messungen von Euklid SidePairs je Iteration zwischen
  0,09 und 0,15 s (Streuung 15–18 %), im Build von `xcodebuild` liegen sie bei 0,153 s mit 1,6 %.
- **Storage:** Ablage primitiver Tripel und Ableitung skalierter Ziegel untersuchen.
  `bricks` bleibt primitiven Ziegeln vorbehalten. Später andocken: `Brick.multiples(upTo:)` als Testhilfe in
  `GaussianSearchTests.swift`.
- **Mathematik:** Andere äußere Ordnungsachse [VI]: Suchweg nach `misc/Archiv/docs/InternetSuche/IntBrick64.c`
  mit der ungeraden Kante außen statt der größten, dazu das ij-Raster (Wikipedia, „Höhe
  primitiver pythagoreischer Tripel“, m = 1 + i + j, n = i − j; zerlegt die ungerade Kathete
  in 1 + 2i und 1 + 2j, vollständig, Lücken nur bei ggT(m, n) > 1); ebenso a < b < c bzw. die
  kleinste Kante als äußere Achse. Abdeckung und Ablage bräuchten eine andere Ordnungsachse;
  Nutzen noch offen.
- **Mathematik:** [Entwurf „Blumenstrauß“](Entwuerfe/Blumenstrauss.md) zu Richtungen der
  drei Flächenpaare und ihrer Beziehung zur Ziegelform untersuchen. [VI]

### Geparkt – später andocken

Bewusst ruhend, bis [VI] sie freigibt.

- **Projekt:** GitHub-Account und Veröffentlichung (Teil B im [Entwurf](Entwuerfe/GitHub.md):
  CI, Sichtbarkeit, Remote, Account, Anmeldung, `gh`), sobald [VI] sich dafür entscheidet.
- **Storage:** Die Bereichsreservierung gilt nur im Prozess; CLI und GUI zugleich können
  Bereiche doppelt rechnen (Sichern lehnt Überlappungen ab). Andockstelle: Reservierungstabelle
  im Schema, `SearchReservations` in `StoredSearch.swift`.
- **Storage:** Regeln wie Überlappung, Funde im Bereich und Reihenname als Trigger, `CHECK`
  oder berechnete Spalte ins Schema legen; erst mit MariaDB (zurückgestellt). Die
  Ziegel-Validierung beim Öffnen dann nur auf Anforderung. Andockstelle: Schema in `SQLiteStore`.
- **GUI:** Automatik der Balken je Worker (erst bei Paketen ab 1 s, Hase bei schnellen
  Paketen), in M20 (F19) durch einen Schalter an/aus ersetzt. Andockstelle: `barsShown` und
  `barsPossible` in `Shared/CoreActivityView.swift`; Paketzeiten liefert `RunAnalysis`.
- **GUI:** Fortschritt auf Anforderung statt im festen Takt; nutzt
  dieselbe Generation wie der Liefertakt.
- **GUI:** „Dimensionen“ ausbauen ([Entwurf](Entwuerfe/Dimensionen.md)): Maßstabswahl
  (nm bis m), größerer Vergleichssatz, 3D-Ansicht; Sammlung aller Funde (Gesamtvolumen,
  Würfelkante) und Größenleiter sind in M20 (F21) entfallen, siehe `CHANGELOG.md`.
  Andockstelle: `DimensionFormat.metersPerUnit` und `VolumeReference` in `Scan/Dimensions.swift`.
- **Core/GUI:** Anschauung der Suchmechanik, am 27.12.2026 ohne Nutzen fürs Zielbild
  zurückgebaut [VI]: gewichtete Filterstatistik mit Speicherbalken (`1a08504`, `03d6fc2`),
  Schicksal je Kantenkombination (`5dfb364`, `a6af12d`), Suchraumbild (`adee820`) und das
  nie gebaute Add-on „Spur“. Andockstelle: die `countFilter`-Aufrufe der Suchwege und
  `BruteForce.Options.withFilter`. Anschauung zuerst extern, etwa GeoGebra.

## Ideen-Eingang

Neue Ideen hier als eine Zeile mit Datum und Kürzel festhalten. Sie werden
nicht ausgearbeitet und ändern keinen laufenden Meilenstein. Beim Abschluss
eines Meilensteins entscheidet [VI] je Idee: Meilenstein, Backlog, Entwurf
oder verwerfen.


## Zurückgestellt

- Kalibrierung, Zielzeit je Paket, Paketgrößen-Vorschlag und Pakete gleicher Arbeit
  am 23.12.2026 verworfen [VI]: dem Suchlauf egal, nur für die Anzeige. Später andocken:
  `PackageTuning.limit(for:)` (Grenze je Suchweg), `EulerCore.Progress.PackageTimes`
  (Paketzeiten), Bereiche aus Configuration mit `rangeSize` = `Int.max`.
- GPU-Ansätze und Rechenzentrumsbetrieb.
- CLI auf Linux bzw. Raspberry Pi als „Bildschirmschoner“ für gelangweilte Rechner; dort wirkt
  die Swift-Task-Priorität kaum, `nice` wäre das Mittel. [VI]
- Search Game [VI], ergebnisoffen, später als Entwurf: Für einen vollständig untersuchten
  Bereich (z. B. bis 10⁹) erhält ein Suchverfahren nur die bekannte Anzahl primitiver Ziegel
  als Ziel und Vollständigkeitskontrolle, wählt seine Strategie selbst (grob zu fein, während
  der Suche anpassbar) und gewinnt nach Rechenaufwand. Denkbar: Verteilung und lokale Dichte,
  Sprungweiten, Primfaktorzerlegung, Restklassen, Filter, andere Zahlensysteme, dynamische
  Schleifen, Tasks und Pakete. Heuristiken ohne Vollständigkeitsbeweis erlaubt; Bewährungsprobe
  ist die Übertragung auf unbekannte Bereiche ohne übersehene Ziegel.
- MariaDB (läuft auf dem NAS) als zweite Ablage neben `SQLiteStore`, sobald das Schema
  zur Ruhe gekommen ist; bis dahin nur SQLite [VI]. Später andocken: ein gemeinsames
  Protokoll aus den Methoden unter „Suchlauf ablegen“ und „Prüflauf ablegen“ in `SQLiteStore`.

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

Über den Abschluss der Core-Phase entscheidet [VI]. Voraussetzung sind ein
klarer Einbauweg für neue Suchwege und verlässliche Ergebnisdaten für GUI
und CLI. Danach gilt der Fokus **60 % GUI, 30 % CLI und 10 % Core**.
SQL-Speicherung bleibt ein eigener Arbeitsblock außerhalb dieser Aufteilung.

### Nachvollziehbare Datensammlung

Primitive Tripel und Ziegel anhand ihrer kanonischen Werte eindeutig erkennen.
Herkunft und Prüfungen je Fund nachvollziehbar halten. Die Vollständigkeit
eines Bereichs ergibt sich aus bestätigten Grenzen und Suchvertrag. Auch
Bereiche ohne Fund zählen. Dauerläufe sollen nach Unterbrechungen an den
offenen Stellen fortsetzen können.

Lauf-ID, Profil, effektive Konfiguration, Softwareversion, Git-Stand, Dauer
und Abschlussstatus machen Vergleiche nachvollziehbar. Unabhängige Prüfungen
sichern die Testreferenz. Der Core bleibt von der Ablage unabhängig.
