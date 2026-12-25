# ProjectNotes

Offene Arbeit in Meilensteinen. Jeder Meilenstein hat ein Ziel, wenige Schritte
und eine Prüfung und endet mit einer Minor-Version. Der Backlog folgt der
[Quellstruktur](../README.md#quellstruktur). Neue Ideen kommen zuerst in den
[Eingang](#ideen-eingang).

- Erledigtes und Entscheidungen: [Changelog](../CHANGELOG.md)
- Messungen und Beobachtungen: [Forschungslog](Forschungslog.md),
  ausführlich im [Experimentverzeichnis](Experimente/README.md)
- Ausführliche Ideen: [Entwürfe](Entwuerfe/)
- Arbeitsregeln: [AGENTS.md](../AGENTS.md), Nutzung: [README.md](../README.md),
  Begriffe: [Glossar](Glossar.md)

[VI] legt Reihenfolge und Umfang der Meilensteine fest. [CA] kennzeichnet Vorschläge.

## Meilensteine

### M13 Mehrsprachigkeit vorbereiten [VI] – App 0.37.0

**Ziel:** Die App ist technisch übersetzbar, die Menüs sind einheitlich Deutsch; übersetzt
wird noch nicht.

**Vorgehen:**
1. String Catalog für GUI und Configuration anlegen; Entwicklungssprache Deutsch [CA], damit
   Systemmenüs („Ablage“, „Bearbeiten“, „Hilfe“) zur App passen.
2. Texte, die nicht automatisch im Katalog landen (`String`-Variablen, `help`-Texte), auf
   lokalisierbare Formen umstellen; Core-Texte bleiben bis zur nächsten Core-Änderung.
3. Glossar um den englischen Fachbegriff je Eintrag ergänzen.

**Prüfung:** Menüs durchgehend Deutsch; Katalog ohne fehlende Schlüssel; Build und Tests grün.

### M14 GitHub vorbereiten [VI] – nur Entwurf

**Ziel:** Ein Entwurf mit allen Grundsatzfragen und je einer Empfehlung [CA], sodass [VI] nur
zustimmt oder abweicht. Umgebaut und veröffentlicht wird noch nichts.

**Vorgehen:**
1. Entwurf `docs/Entwuerfe/GitHub.md`: Lizenz, Git-Historie und Autorendaten, Inhalt von
   `misc/`, `Daten/` und `build/`, Sprache von README und Doku, Rolle von AGENTS.md, CI,
   Branches und Tags, privates Repository vor der Veröffentlichung.
2. [VI] entscheidet je Punkt; daraus folgt der Meilenstein für den Umbau.

**Prüfung:** Jede Frage hat eine Empfehlung und eine Entscheidung [VI].

## Backlog

Nach Bereichen der Quellstruktur, ohne feste Reihenfolge.

### Core

- Sichtbare Core-Texte mit der nächsten fachlichen Core-Änderung lokalisierbar machen: `Algorithm.title`,
  `Mode.title`, Optionsbeschreibungen (`summary`), Filterzähler (`FilterGroup.label`), Phasennamen und
  `StoreError`-Texte; Lookup mit `bundle: #bundle` und eigenem Katalog im Framework. [CA]
- Doc-Kommentar von `EulerCore.Priority` (`Core/API/Configuration.swift`) nennt noch
  „Bildschirmschoner“; mit der nächsten fachlichen Core-Änderung auf „Hintergrund“ ziehen.
- Die [Prioritätsanhebung bei `worker.value`](Experimente/LangeLaeufe/README.md)
  mit einer lesbaren Instruments-Spur gegenprüfen. Die M5-Aufnahme lieferte
  keine Task-Zustände. [CA]

- In Instruments die Intervalle `prepare` und `range` unter Points of Interest
  prüfen. Bei „log archive is corrupt or incomplete“ zuerst Leserechte
  für `/var/db/diagnostics` und Vollständigkeit der Aufzeichnung klären.
- Diagrammrolle für `step` klären (Abbruch und Fortschritt): heute in GaussDirekt
  `observation`, in Hooks `control`. [CA]
- Prüfen, ob sich das schnellere [Laufzeitniveau von Euklid SidePairs](Experimente/EuclidSidePairsLaufzeitniveaus/README.md)
  über die Registerbelegung der Skalierschleife reproduzieren lässt.

### Storage

- Test „Migration 6 → 7“ (`StoreSQLiteTests.migratesVersion6`) scheiterte am 25.12.2026 einmal in der
  ganzen Suite mit „database is locked“, einzeln und danach grün; Ursache klären. [CA]
- Später andocken: Die Bereichsreservierung gilt nur im Prozess; CLI und GUI zugleich können
  Bereiche doppelt rechnen (Sichern lehnt Überlappungen ab). Andockstelle: Reservierungstabelle
  im Schema, `SearchReservations` in `StoredSearch.swift`.
- Regeln wie Überlappung, Funde im Bereich und Reihenname als Trigger, `CHECK`
  oder berechnete Spalte ins Schema legen. Erleichtert eine spätere
  MariaDB-Umsetzung. Die Ziegel-Validierung beim Öffnen dann nur auf Anforderung.
- Eine unabhängig geprüfte Testreferenz aufbauen.
- Ablage primitiver Tripel und Ableitung skalierter Ziegel untersuchen.
  `bricks` bleibt primitiven Ziegeln vorbehalten.

### GUI

- Fortschritt auf Anforderung statt im festen Takt. Später andocken: nutzt
  dieselbe Generation wie der Liefertakt.
- [Entwurf „Dimensionen“](Entwuerfe/Dimensionen.md) erproben. [VI]
  Erster Schritt: Einzelziegel bei 1 mm, Gesamtvolumen, Würfelkante
  und ein Vergleichssatz. Später andocken: als Auswertung je übernommenem
  Paket im `ScanViewModel`, wo auch Filterstatistik und Zählreihen ansetzen.
- Filterstatistik grafisch darstellen.
- Für eine Klassifikation der Raumdiagonale eine exakte Prüfung ergänzen.
  Die angezeigte Näherung genügt dafür nicht.

### CLI

- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen.
  GUI und CLI halten sämtliche Ziegel im Speicher, eine künstliche
  Obergrenze ist nicht vorgesehen.

### Mathematik und Forschung

- [Kleine Diagonalabstände](Experimente/Diagonalabstaende/README.md) ohne obere
  Suchgrenze untersuchen. Für gerades `a` und ungeraden Partner bleibt Abstand 1
  offen, für ungerades `a` bleiben 2, 6, 8 und 10. Allgemeine Beweise oder
  Gegenbeispiele für beide Partnerrollen suchen. [CA]
- Gauß-Erzeuger (`Brick.gaussianFaceGenerators` im Test-Target, erste Beobachtungen in
  `docs/Experimente/Gauss/README.md`): faire, nach Erzeugernorm gewichtete
  Grundlinie; gehäufte Erzeuger wie `22+17i` mit bekannten Ziegelfamilien
  abgleichen; Nutzung für GUI und Speicherung.
- Forschungskennzahl Delta-Laufzeit zum vorherigen gefundenen Ziegel und Ziegel/s je
  Suchweg. Vermutung [VI]: Die Rate fällt mit wachsender Kante, ungleichmäßig. Der
  Abstand in Kanten hängt nicht vom Suchweg ab, die Rechenzeit schon. Ohne
  Schemaänderung nur je Bereich ableitbar (`ranges.seconds`; der Bereich eines Funds folgt aus `a`).
  Darstellung über der Kante `a`, die Rechenzeit eines Pakets linear auf `a` verteilt;
  so stört der gesammelte Fundzeitpunkt von SidePairs nicht.
- Aus den Zählreihen (`--count`, „Statistik“) Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- [Entwurf „Blumenstrauß“](Entwuerfe/Blumenstrauss.md) zu Richtungen der
  drei Flächenpaare und ihrer Beziehung zur Ziegelform untersuchen. [VI]

## Ideen-Eingang

Neue Ideen hier als eine Zeile mit Datum und Kürzel festhalten. Sie werden
nicht ausgearbeitet und ändern keinen laufenden Meilenstein. Beim Abschluss
eines Meilensteins entscheidet [VI] je Idee: Meilenstein, Backlog, Entwurf
oder verwerfen.

- 22.12.2026 [VI] Suchraumbild: Kandidaten (a, b, c) als Würfelzucker, Seitenpaare als Millimeterpapier, eingefärbt nach Schicksal (`minEdge`, Unterkante, Parität, Residuen, Quadratprüfung, Fund); zeigt Weg und Sprünge eines Suchwegs mit 1 Worker und warum die Ablage nur a-Scheiben kennt.
- 22.12.2026 [VI] Suchweg nach `misc/Archiv/docs/InternetSuche/IntBrick64.c`: äußere Schleife über die ungerade Kante statt über die größte; Abdeckung und Ablage bräuchten dann eine andere Ordnungsachse. Dazu passt das ij-Raster (Wikipedia, „Höhe primitiver pythagoreischer Tripel“, m = 1 + i + j, n = i − j): Es zerlegt die ungerade Kathete in die Faktoren 1 + 2i und 1 + 2j und ist vollständig; Lücken nur bei ggT(m, n) > 1.
- 22.12.2026 [VI] Reihenfolge a < b < c bzw. kleinste Kante als äußere Achse; Nutzen noch offen.
- 22.12.2026 [VI] Hilfe und Übersetzung aus README und Glossar speisen (String Catalog, Hilfe im Menü); kein eigener Schritt, nebenbei im Auge behalten: neue Oberflächentexte glossartreu und lokalisierbar halten.
- 22.12.2026 [VI] CLI auf Linux bzw. Raspberry Pi als „Bildschirmschoner“ für gelangweilte Rechner; dort wirkt die Swift-Task-Priorität kaum, `nice` wäre das Mittel.
- 23.12.2026 [VI] Mathematische Suchraumanalyse: ausgehend von N(x) = C(x, 3) = x(x−1)(x−2)/6 vor einem Scan vorausberechnen, welchen Suchraum und Prüfaufwand eine Suchvariante hat; Filter (Parität, Residuen, `lowerBound`, `minEdge`) einzeln, kombiniert und in ihrer Reihenfolge, die implizite Reduktion durch Euklid und Gauß, Kandidatenerzeugung getrennt von der Prüfung; Abgleich mit Filterstatistik und Scans, unabhängig von der Laufzeitmessung. Verwandt: Idee „Suchraumbild“, [Unterkante Brute Force](Experimente/UnterkanteBruteForce/README.md), Zählreihen im Backlog. Erster Versuch ohne Filter: [Suchraumanalyse](Experimente/Suchraumanalyse/README.md); offen sind Filterdichten, Euklid direkt und der Anteil je Kante bei Gauß SidePairs.
- 23.12.2026 [VI] Drehzahlmesser Bereich 3: Fortschritt innerhalb einer größten Kante a, wenn einzelne Kanten sehr lange dauern; der Core meldet heute nur den Fortschritt innerhalb eines Pakets.
- 24.12.2026 [VI] Search Game: Für einen vollständig untersuchten Bereich größter Kanten (z. B. bis 10⁹) erhält ein Suchverfahren nur die bekannte Anzahl primitiver Ziegel als Ziel und Vollständigkeitskontrolle und wählt seine Strategie selbst (grob zu fein, während der Suche anpassbar); gewonnen, sobald die Anzahl erreicht ist, bewertet nach Rechenaufwand. Denkbar: Verteilung und lokale Dichte der Ziegel, Sprungweiten mit Plusminus-Bereich, Primfaktorzerlegung, Restklassen, Filter, andere Zahlensysteme, Ausreißer und Kantenabstände, dynamische Schleifen, Tasks und Pakete, selbst bewertete Kombinationen. Heuristiken ohne Vollständigkeitsbeweis sind erlaubt; Bewährungsprobe ist die Übertragung auf unbekannte Bereiche ohne übersehene Ziegel. Ergebnisoffen, weder Algorithmus noch Modell oder ML festgelegt.
- 25.12.2026 [VI] Qualitätssiegel je Kante `a` (wie der Prüfstand, sodass auch Bereiche ohne Fund ein Siegel tragen): Stufen gefunden → selbst bestätigt → unabhängig bestätigt → Referenz (Brute Force direkt ohne Filter: `parity`, `residues`, `lowerBound` aus); weitgehend aus `checks` ableitbar, der Prüfer „ohne Filter“ müsste als Referenz erkannt werden; dazu eine Prüfsumme je Bereich (Anzahl und Hash der Ziegel in `ranges`) gegen Verlust und für schnellen Abgleich, der Vorgänger eines Ziegels bleibt abgeleitet (`ORDER BY a, b, c`). Verwandt: Backlog „unabhängig geprüfte Testreferenz“.
- 25.12.2026 [VI] Externer Abgleich mit veröffentlichten Listen primitiver Euler-Ziegel aus dem Internet (z. B. OEIS) als oberste Siegelstufe; Quelle und Stand je Abgleich festhalten.

## Zurückgestellt

- Kalibrierung, Zielzeit je Paket, Paketgrößen-Vorschlag und Pakete gleicher Arbeit
  am 23.12.2026 verworfen [VI]: dem Suchlauf egal, nur für die Anzeige. Später andocken:
  `PackageTuning.limit(for:)` (Grenze je Suchweg), `EulerCore.Progress.PackageTimes`
  (Paketzeiten), Bereiche aus Configuration mit `rangeSize` = `Int.max`.
- GPU-Ansätze und Rechenzentrumsbetrieb.
- MariaDB (läuft auf dem NAS) als zweite Umsetzung von `SearchStore`, sobald das Schema
  zur Ruhe gekommen ist; bis dahin nur SQLite [VI].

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
