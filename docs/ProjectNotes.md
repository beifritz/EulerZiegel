# ProjectNotes

Offene Arbeit in Meilensteinen. Jeder Meilenstein hat ein Ziel, wenige Schritte
und eine Prüfung und endet mit einer Minor-Version. Der Backlog ist nach ABC
geordnet, je Eintrag mit Bereich der [Quellstruktur](../README.md#quellstruktur). Neue Ideen kommen zuerst in den
[Eingang](#ideen-eingang).

- Erledigtes und Entscheidungen: [Changelog](../CHANGELOG.md)
- Messungen und Beobachtungen: [Forschungslog](Forschungslog.md),
  ausführlich im [Experimentverzeichnis](Experimente/README.md)
- Ausführliche Ideen: [Entwürfe](Entwuerfe/)
- Arbeitsregeln: [AGENTS.md](../AGENTS.md), Nutzung: [README.md](../README.md),
  Begriffe: [Glossar](Glossar.md)

[VI] legt Reihenfolge und Umfang der Meilensteine fest. [CA] kennzeichnet Vorschläge.

## Meilensteine

### M17 Daten sichtbar machen [VI] – App 0.40.0

**Ziel:** Die A-Gruppe des Backlogs: Die GUI zeigt, wie vollständig die Daten sind, wie die
Filter wirken, wie die Anzahl der Ziegel mit X wächst und wie schnell die Suchwege finden.
Für das Qualitätssiegel liegt ein entschiedener Entwurf vor. Core bleibt unverändert.

**Vorgehen:**
1. ~~GUI: Filterstatistik grafisch darstellen.~~ Erledigt, Karte „Filterstatistik“ im Cockpit. [VI]
1b. ~~GUI: Zähler ins Verhältnis zu allen Würfeln a > b > c der gelieferten Bereiche setzen.~~
   Erledigt, Zeile „Würfel im Bereich“ und Spalte rechts. [VI]
2. ~~GUI: Vollständigkeitskarte [CA].~~ Erledigt unter „Reihen“ für die gewählte Reihe.
3. GUI: Zählreihen (`--stats`, „Statistik“) als Zählkurve N(X) mit Formvergleichen;
   überprüfbare Vermutungen als Beobachtung kennzeichnen. [VI] Zählkurve und lokaler
   Exponent α erledigt; offen: was „Formvergleiche“ zeigen sollen (Kurvenform gegen
   Referenzfunktionen, Ziegelformen oder Reihen untereinander).
4. GUI: Forschungskennzahl Ziegel/s je Suchweg. Vermutung [VI]: Die Rate fällt mit wachsender
   Kante, ungleichmäßig. Der Abstand in Kanten hängt nicht vom Suchweg ab, die Rechenzeit schon.
   Ohne Schemaänderung nur je Bereich ableitbar (`ranges.seconds`; der Bereich eines Funds folgt
   aus `a`); Darstellung über `a`, die Rechenzeit eines Pakets linear auf `a` verteilt. Vorab
   prüfen, wie grob `ranges` nach dem Zusammenlegen benachbarter Bereiche noch ist.
5. Doku: Entwurf „Qualitätssiegel und Testreferenz“ unter `docs/Entwuerfe/` mit Fragen und
   Empfehlungen [CA]; [VI] entscheidet. Ausgangspunkt [VI]: Siegel je Kante `a` wie der
   Prüfstand, auch für Bereiche ohne Fund, in Stufen gefunden → selbst bestätigt → unabhängig bestätigt → Referenz
   (Brute Force direkt ohne `parity`, `residues`, `lowerBound`) → extern abgeglichen
   (veröffentlichte Listen, z. B. OEIS; Quelle und Stand je Abgleich). Weitgehend aus `checks`
   ableitbar; der Prüfer „ohne Filter“ müsste als Referenz erkennbar sein. Dazu eine Prüfsumme
   je Bereich (Anzahl und Hash der Ziegel in `ranges`) gegen Verlust und für schnellen Abgleich.
   Daraus entsteht die unabhängig geprüfte Testreferenz.

**Prüfung:** Testsuite grün; App in Debug und Release gebaut; Vorschauen der neuen Diagramme
gerendert; [VI] prüft die Ansichten an der Dev-Datenbank von Hand; Entwurf entschieden.

## Backlog

ABC-Einordnung nach Nutzen für das [Zielbild](#zielbild-vi) und Aufwand; vorn steht der
Bereich der [Quellstruktur](../README.md#quellstruktur). Innerhalb einer Klasse ohne feste
Reihenfolge. [VI] wählt Meilensteine bevorzugt aus A.

### A – hoher Nutzen, bald angehen

- **Storage:** Qualitätssiegel und Testreferenz umsetzen, nach dem Entwurf aus M17.

### B – sinnvoll, später oder als Ergänzung

- **Mathematik:** Mathematische Suchraumanalyse [VI]: ausgehend von N(x) = C(x, 3) = x(x−1)(x−2)/6 vor einem
  Scan Suchraum und Prüfaufwand einer Suchvariante vorausberechnen; Filter (Parität, Residuen,
  `lowerBound`, `minEdge`) einzeln, kombiniert und in ihrer Reihenfolge, die implizite Reduktion
  durch Euklid und Gauß, Kandidatenerzeugung getrennt von der Prüfung; Abgleich mit
  Filterstatistik und Scans. Erster Versuch ohne Filter: [Suchraumanalyse](Experimente/Suchraumanalyse/README.md);
  offen sind Filterdichten, Euklid direkt und der Anteil je Kante bei Gauß SidePairs.
  Verwandt: [Unterkante Brute Force](Experimente/UnterkanteBruteForce/README.md), Zählreihen.
- **GUI:** Suchraumbild [VI]: Kandidaten (a, b, c) als Würfelzucker, Seitenpaare als Millimeterpapier,
  eingefärbt nach Schicksal (`minEdge`, Unterkante, Parität, Residuen, Quadratprüfung, Fund);
  zeigt Weg und Sprünge eines Suchwegs mit 1 Worker und warum die Ablage nur a-Scheiben kennt.
  Verwandt: [Entwurf „Dimensionen“](Entwuerfe/Dimensionen.md), Suchraumanalyse.
- **Storage:** Regeln wie Überlappung, Funde im Bereich und Reihenname als Trigger, `CHECK`
  oder berechnete Spalte ins Schema legen. Erleichtert eine spätere
  MariaDB-Umsetzung. Die Ziegel-Validierung beim Öffnen dann nur auf Anforderung.
- **CLI:** Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen.
  GUI und CLI halten sämtliche Ziegel im Speicher, eine künstliche
  Obergrenze ist nicht vorgesehen.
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
- **Core:** Drehzahlmesser Bereich 3 [VI]: Fortschritt innerhalb einer größten Kante a, wenn einzelne
  Kanten sehr lange dauern; der Core meldet heute nur den Fortschritt innerhalb eines Pakets.

- **CLI:** Zählreihen maschinenlesbar [CA]: `--stats` wahlweise als CSV oder JSON, damit Zählkurven
  und Vermutungen auch außerhalb der App (Numbers, Python) prüfbar sind.

### C – nur mitnehmen

Core-Einträge erst mit der nächsten fachlichen Core-Änderung.

- **Core:** Sichtbare Core-Texte mit der nächsten fachlichen Core-Änderung lokalisierbar machen: `Algorithm.title`,
  `Mode.title`, Optionsbeschreibungen (`summary`), Filterzähler (`FilterGroup.label`), Phasennamen und
  `StoreError`-Texte; Lookup mit `bundle: #bundle` und eigenem Katalog im Framework. [CA]
- **Core:** Doc-Kommentar von `EulerCore.Priority` (`Core/API/Configuration.swift`) nennt noch
  „Bildschirmschoner“; mit der nächsten fachlichen Core-Änderung auf „Hintergrund“ ziehen.
- **Core:** Die [Prioritätsanhebung bei `worker.value`](Experimente/LangeLaeufe/README.md)
  mit einer lesbaren Instruments-Spur gegenprüfen. Die M5-Aufnahme lieferte
  keine Task-Zustände; der Log-Zugriff fehlte damals und ist inzwischen eingerichtet. [CA]
- **Core:** Prüfen, ob sich das schnellere [Laufzeitniveau von Euklid SidePairs](Experimente/EuclidSidePairsLaufzeitniveaus/README.md)
  über die Registerbelegung der Skalierschleife reproduzieren lässt.
- **Storage:** Ablage primitiver Tripel und Ableitung skalierter Ziegel untersuchen.
  `bricks` bleibt primitiven Ziegeln vorbehalten.
- **Mathematik:** Andere äußere Ordnungsachse [VI]: Suchweg nach `misc/Archiv/docs/InternetSuche/IntBrick64.c`
  mit der ungeraden Kante außen statt der größten, dazu das ij-Raster (Wikipedia, „Höhe
  primitiver pythagoreischer Tripel“, m = 1 + i + j, n = i − j; zerlegt die ungerade Kathete
  in 1 + 2i und 1 + 2j, vollständig, Lücken nur bei ggT(m, n) > 1); ebenso a < b < c bzw. die
  kleinste Kante als äußere Achse. Abdeckung und Ablage bräuchten eine andere Ordnungsachse;
  Nutzen noch offen.
- **Mathematik:** [Entwurf „Blumenstrauß“](Entwuerfe/Blumenstrauss.md) zu Richtungen der
  drei Flächenpaare und ihrer Beziehung zur Ziegelform untersuchen. [VI]

- **Core:** Laufzeitwächter [CA]: fester Benchmark je Suchweg in `EulerZiegelPerformanceTests`
  mit Toleranz gegen einen gespeicherten Richtwert; meldet Rückschritte bei Core-Änderungen.

### Geparkt – später andocken

Bewusst ruhend, bis [VI] sie freigibt.

- **Projekt:** GitHub-Account und Veröffentlichung (Teil B im [Entwurf](Entwuerfe/GitHub.md):
  CI, Sichtbarkeit, Remote, Account, Anmeldung, `gh`), sobald [VI] sich dafür entscheidet.
- **Storage:** Die Bereichsreservierung gilt nur im Prozess; CLI und GUI zugleich können
  Bereiche doppelt rechnen (Sichern lehnt Überlappungen ab). Andockstelle: Reservierungstabelle
  im Schema, `SearchReservations` in `StoredSearch.swift`.
- **GUI:** Fortschritt auf Anforderung statt im festen Takt; nutzt
  dieselbe Generation wie der Liefertakt.
- **GUI:** „Dimensionen“ ausbauen ([Entwurf](Entwuerfe/Dimensionen.md)): Maßstabswahl
  (nm bis m), Symbole in der Größenleiter, größerer Vergleichssatz, 3D-Ansicht.
  Andockstelle: `DimensionFormat.metersPerUnit` und `VolumeReference` in `Scan/Dimensions.swift`.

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
