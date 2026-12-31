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

Die Meilensteine M20–M26 sind abgeschlossen (0.44.0–0.54.0). EulerZiegel ist seit 0.53.4 öffentlich auf GitHub. Als Nächstes läuft das Experiment Teilerverfahren, danach folgt MariaDB [VI].

### Experiment Teilerverfahren als Suchweg [VI]

**Ziel.** Der Core hat einen Suchweg, der primitive Ziegel aus Paaren gerader Kanten und den
Teilern von (u/2)² bestimmt ([Experiment](Experimente/Teilerverfahren/README.md)). Er liefert
für jeden Bereich größter Kanten dieselben Ziegel wie `gaussian/direct` und ist mit einem Worker
schneller.

**Voraussetzungen.** README des Experiments mit Herleitung, Primitivitätsregel und C++-Prototyp
`teiler.cpp`; Testreferenz bis 10 Mio.; `Daten/dev.sqlite` bis 10⁸ als Vergleich.

**Umfang.**
- Kernfrage ist die Aufteilung nach größter Kante a. Bei 31 % der Ziegel bis 10⁸ ist die ungerade
  Kante w die größte (597 von 1.884). Für ein Paket [L, U] gibt es zwei Fälle:
  (A) die größere gerade Kante liegt in [L, U], w ist kleiner;
  (B) w liegt in [L, U], beide geraden Kanten sind kleiner. Fall B durchläuft in der einfachen
  Form alle Flächenpaare bis U je Paket; bei vielen Paketen ein Vielfaches der Gesamtarbeit.
- Varianten [CA]: (B1) Paarschleife gerader Kanten wie im Prototyp, je Paket mit Schranke
  w ∈ [L, U]; (B2) Fall A wie im Prototyp, Fall B über die Partner der ungeraden Kante
  (Butler-Richtung, ähnlich Gauß); (C) Fläche aus größter und mittlerer Kante (a, b) mit
  a ∈ [L, U], die kleinste Kante c aus den Teilern von b², Primitivität mit g = ggT(a, b) wie im
  Prototyp. C trennt Pakete ohne Fallunterscheidung, prüft aber mehr Flächen als nur gerade Paare.
- Arbeitsname [CA]: Verfahren `divisor`, Namensraum `Divisor`, Suchweg `divisor/direct`;
  Glossar-Eintrag „Teilerverfahren“ mit dem Experiment.
- Zunächst ohne Optionsachsen, Filter und Seitenpaartabelle; allgemeine Add-ons und Hooks wie bei
  `gaussian/direct`. Die Teilbarkeitsregeln für 5 und 11 bleiben außen vor.
- Quadrattest ganzzahlig, Kanten bis `EulerCore.maximumEdge` ohne Überlauf.

**Vorgehen.**
1. Vorstudie im Prototyp: Variante C mit Paketen umsetzen und bis 10⁸ gegen den Prototyp und
   `gaussian/direct` messen (Gesamtzeit, Kosten je Paketgröße, Kandidaten und Quadrattests).
   B1 und B2 nur messen, wenn C deutlich langsamer ist. Danach entscheidet [VI] über die Variante. Erledigt: Variante C2
   ([Vorstudie](Experimente/Teilerverfahren/README.md#vorstudie-pakete-nach-größter-kante)), Name
   `divisor`/„Teilerverfahren“ [VI].
2. Ausgangsstand auf `develop` committen, Branch `experiment/teilerverfahren`. Erledigt.
3. Suchweg-Typ in `Core/Algorithms/Divisor/` mit `SearchPath`, Fähigkeiten und Eintrag in
   `SearchPaths.all`; `minEdge` als Schranke an alle drei Kanten. Erledigt.
4. Tests: Testreferenz bis 10 Mio., Pakete mit Rändern an Fundkanten, mehrere Worker, `minEdge`,
   Vergleich mit `gaussian/direct` an zufälligen Teilbereichen. Erledigt, dazu Performancetest
   mit Baseline.
5. Messung Release-CLI bis 10⁸ gegen `gaussian/direct`, ein Worker und `--tune`; Diagramme
   `Suchwege` und `Uebersicht` nachziehen. Messung erledigt: bis 10⁸ gleichauf mit Gauß direkt
   (60,6 gegenüber 59,2 s), Ziel „schneller“ dort verfehlt
   ([Suchweg im Core](Experimente/Teilerverfahren/README.md#suchweg-im-core)). Offen: Entscheidung
   [VI] über weitere Optimierung oder Übernahme; Diagramme bei Übernahme.

**Prüfung.** Bis 10⁸ dieselben 1.884 Ziegel wie `Daten/dev.sqlite`; `--check` zwischen
`divisor/direct` und `gaussian/direct` ohne Abweichung; Laufzeit mit einem Worker unter der von
`gaussian/direct`. Bei Übernahme Minor-Version für Core und Anwendung.

### Danach: MariaDB als zweite Ablage [VI]

Eigener Meilenstein; Ziel und Schritte legt [VI] fest. MariaDB läuft auf dem NAS. Später
andocken: ein gemeinsames Protokoll aus den Methoden unter „Suchlauf ablegen“ und
„Prüflauf ablegen“ in `SQLiteStore`. Vorgabe [VI]: Wie heute mit mehreren Fenstern und
der CLI schreiben mehrere Läufe zugleich, ohne dass einer die anderen kennt. Zu klären [CA]:
Die Reservierung erkennt fremde Läufe über Sperrdateien (`RunLock`, `flock`), das gilt nur
auf einem Rechner; mit MariaDB braucht sie ein Kennzeichen in der Datenbank, etwa eine
Lebenszeichen-Spalte am Lauf oder `GET_LOCK`.

## Backlog

ABC-Einordnung nach Nutzen für das [Zielbild](#zielbild-vi) und Aufwand; vorn steht der
Bereich der [Quellstruktur](../AGENTS.md#projekt--eulerziegel). Innerhalb einer Klasse ohne feste
Reihenfolge. [VI] wählt Meilensteine bevorzugt aus A.

### A – hoher Nutzen, bald angehen

Zurzeit keine Einträge.

### B – sinnvoll, später oder als Ergänzung

- **Projekt:** CI mit GitHub Actions: Build und volle Testsuite auf `main` (macOS-Runner, für
  öffentliche Repositories kostenlos); Frage 11 im [GitHub-Entwurf](Entwuerfe/GitHub.md).
  Zeitkritische Tests (`restartBruteForce`, `StoreViewModelTests`) vorher beachten.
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
- **CLI:** `--tsv` auch für Prüfläufe und eine bereits vollständige Reihe: Endzeile mit
  Ergebnisstatus (etwa `nichts zu tun`, getrennt nach „vollständig“ und „rechnet gerade ein
  anderer Lauf“), Hinweistexte dann auf stderr. Heute auf Suchläufe
  beschränkt und so dokumentiert (Code-Review 29.12.2026). [CA]
- **Core:** Drehzahlmesser Bereich 3 [VI]: Fortschritt innerhalb einer größten Kante a, wenn einzelne
  Kanten sehr lange dauern; der Core meldet heute nur den Fortschritt innerhalb eines Pakets.

### C – nur mitnehmen

Core-Einträge erst mit der nächsten fachlichen Core-Änderung.

- **Tests:** In der vollen Suite melden die Tests von `StoreViewModelTests` 35–49 s und
  `ScanLifecycleTests/restartBruteForce` 38–44 s je Fall, weil sie auf dem MainActor warten; das
  Zeitlimit der Suiten ist 1 min. Wird es knapp, Limit oder
  Parallelität anpassen (beobachtet 29.12.2026). [CA]
- **CLI:** `--install`, `--uninstall`, `--help` und `--version` nur als alleiniges Argument
  ausführen; heute richtet etwa `eulerziegel --name --install` die Befehlszeile ein, statt den
  fehlenden Profilnamen zu melden (Code-Review 29.12.2026). [CA]
- **CLI:** `--install` und `--uninstall` mit Exitcode 1 beenden, wenn ein Teil scheitert
  („nicht entfernt“, „nicht geschrieben“); heute endet die CLI mit 0 und die GUI meldet „Erledigt“.
  Andockstelle: `CommandLineSetup` meldet neben den Zeilen, ob etwas scheiterte,
  `setUpCommandLine` wertet das aus (Code-Review 29.12.2026). [CA]
- **GUI:** „Befehlszeile einrichten…“ ruft die CLI synchron auf dem Hauptthread auf; außerhalb
  ausführen und mit Zeitgrenze versehen, damit eine hängende CLI die App nicht einfriert
  (`CommandLinePanels.execute`, Code-Review 29.12.2026). [CA]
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

- **Storage:** Regeln wie Überlappung, Funde im Bereich und Reihenname als Trigger, `CHECK`
  oder berechnete Spalte ins Schema legen; erst mit MariaDB (eigener Meilenstein). Die
  Ziegel-Validierung beim Öffnen dann nur auf Anforderung. Andockstelle: Schema in `SQLiteStore`.
- **GUI:** Automatik der Balken je Worker (erst bei Paketen ab 1 s, Hase bei schnellen
  Paketen), in M20 (F19) durch einen Schalter an/aus ersetzt. Andockstelle: `barsShown` und
  `barsPossible` in `Shared/RunActivityView.swift`; Paketzeiten liefert `RunAnalysis`.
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

- 29.12.2026 [VI] GUI/Storage: feste Rangnummer je Ziegel (k-ter primitiver Ziegel) statt Zeilennummer; offen, welche Zählweise gilt (nach a, nach anderen Kanten, je Verfahren), nur bei lückenloser Abdeckung ab 1 eindeutig.
- 29.12.2026 [VI] CLI: lesbares Ein-/Ausrichteskript unter `Contents/Helpers/`, damit man sieht, was `--install` tut; [CA] dagegen: zweite Umsetzung neben `CommandLineSetup`, stattdessen eher `--install --dry-run`.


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
