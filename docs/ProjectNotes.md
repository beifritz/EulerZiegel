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

### M6 – Reihe als Grundprofil [VI]

**Ziel**

Eine Reihe (Suchweg, Optionen, kleinste Kante) ist überall dieselbe Einheit: im Profil
als eigener Block, in der CLI direkt aus der Datenbank wählbar, in der Datenbank wie
bisher eindeutig. Ausführungsparameter (Bereiche, Worker, Paketgröße, Priorität,
Add-ons) kommen getrennt hinzu. Brute Force rechnet standardmäßig ohne Unterkante.

**Voraussetzungen**

Schema 6 mit `UNIQUE (path, options, lower_edge)` (F6, Entwurf Paketraster);
Glossar „Reihe“, „Suchvertrag“, „Grundprofil“ (neu).

**Umfang**

- Entscheidungen [VI] am 22.12.2026: `minEdge` wandert im Profil von `run` nach
  `search`; alte Profile werden weiter gelesen. Ein Suchlauf lässt sich in der CLI
  direkt auf eine bestehende Reihe (id oder Name) starten, wie `--check`.
- `lowerBound` hat künftig den Standard `off`. Bestehende Reihen behalten ihren Wert,
  Repo-Profile, die bisher stillschweigend `on` nutzen, erhalten `lowerBound=on`
  ausdrücklich. Der Standard gehört zum Suchvertrag: Core-Minor.

**Vorgehen**

1. Core: Standard von `lowerBound` auf `off`; Repo-Profile unter `Profiles/` mit
   impliziter Brute-Force-Unterkante auf `lowerBound=on` setzen. Tests und
   `--capabilities` nachziehen.
2. Profil: Block `search` enthält `minEdge`; Lesen alter Profile mit `run.minEdge`,
   Schreiben nur noch neu. `docs/Profilformat.md`, GUI-Editor (Grundprofil getrennt
   von den Ausführungsparametern darstellen).
3. CLI: Suchlauf auf eine bestehende Reihe mit `--continue <id|Name>` [VI]; Suchweg,
   Optionen und kleinste Kante kommen aus der Datenbank, Bereiche und
   Ausführungsparameter aus den Argumenten. zsh-Vervollständigung ergänzen.
4. Storage: Schema 7 migriert Brute-Force-Reihen aus der Zeit vor `lowerBound` auf
   `lowerBound=off` und führt sie mit gleichnamigen Reihen zusammen [VI].

**Prüfung**

Ein altes Profil ergibt dieselbe Reihe wie zuvor; ein Lauf über die Reihe aus der
Datenbank setzt dieselbe Reihe fort; ohne Angabe rechnet Brute Force mit
`lowerBound=off`, Repo-Profile bleiben in ihren Reihen. Build und alle Tests grün.

### Nächste Themen [VI]

- Mehrere Fenster mit eigenen Läufen gegen dieselbe SQLite-Datei. Mit
  „nur fehlende Bereiche speichern“ bleibt der Bestand korrekt, parallele
  Fenster kosten höchstens doppelte Rechenzeit.
  Später andocken: Reservierungen werden bei der Berechnung der fehlenden
  Bereiche in `StoredSearch` abgezogen.
- [Paketzeiten](Entwuerfe/Paketzeiten.md): Prognose prüfen, erst danach
  dynamische Pakete. Sitzungskalibrierung auf dem Mac prüfen.

## Backlog

Nach Bereichen der Quellstruktur, ohne feste Reihenfolge.

### Core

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

- Benachbarte Bereiche desselben Laufs beim Einfügen in SQL verlängern, statt
  sie im Puffer zu vereinigen. Die Frist bleibt im Puffer.
- Regeln wie Überlappung, Funde im Bereich und Reihenname als Trigger, `CHECK`
  oder berechnete Spalte ins Schema legen. Erleichtert eine spätere
  MariaDB-Umsetzung. Die Ziegel-Validierung beim Öffnen dann nur auf Anforderung.
- Eine unabhängig geprüfte Testreferenz aufbauen.
- Ablage primitiver Tripel und Ableitung skalierter Ziegel untersuchen.
  `bricks` bleibt primitiven Ziegeln vorbehalten.
- Die Ablage sichern können, etwa über die Online-Sicherung von SQLite. [CA]

### GUI

- Fortschritt auf Anforderung statt im festen Takt. Später andocken: nutzt
  dieselbe Generation wie der Liefertakt.
- [Entwurf „Dimensionen“](Entwuerfe/Dimensionen.md) erproben. [VI]
  Erster Schritt: Einzelziegel bei 1 mm, Gesamtvolumen, Würfelkante
  und ein Vergleichssatz. Später andocken: als Auswertung je übernommenem
  Paket im `ScanViewModel`, wo auch Filterstatistik und Zählreihen ansetzen.
- Lücken der bestätigten Abdeckung je Reihe sichtbar machen.
- In „Läufe“ einen unterbrochenen Suchlauf per „Fortsetzen“ als neuen Suchlauf mit
  denselben Einstellungen übernehmen; die Ablage rechnet dann nur die fehlenden
  Bereiche. Neues Verhalten, also Minor-Version. [VI]
- Filterstatistik grafisch darstellen.
- Mehrsprachigkeit vorbereiten: Glossareinträge um den englischen Fachbegriff ergänzen
  (Regel im Kopf des [Glossars](Glossar.md)); neue und geänderte Einträge sofort. [VI]
- Für eine Klassifikation der Raumdiagonale eine exakte Prüfung ergänzen.
  Die angezeigte Näherung genügt dafür nicht.
- Zwei Modi der Paketgröße verständlich machen: feste Paketgröße → Paketdauer schwankt;
  „automatisch“ (feste Zielzeit je Paket) → Paketgröße schwankt. Dynamik nur, wo der Suchweg
  sie braucht (Brute Force, endlose Läufe). Offen: Verträglichkeit mit Raster und Paketzählung
  aus M4. Später andocken: `RunSettingsFields`, `PackageTuning`, [Paketzeiten](Entwuerfe/Paketzeiten.md). [VI]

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
  Schemaänderung nur je Paket ableitbar (`ranges.seconds`, `findings.range_start`).
  Darstellung über der Kante `a`, die Rechenzeit eines Pakets linear auf `a` verteilt;
  so stört der gesammelte Fundzeitpunkt von SidePairs nicht.
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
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
- 22.12.2026 [VI] Zeitbudget: Suchlauf bis `EulerCore.maximumEdge` mit vorgegebener Laufzeit (CLI und GUI); nach Ablauf wie Stop beenden, das Gesicherte zeigt, wie weit er kam, und lässt sich fortsetzen.
- 22.12.2026 [VI] Hilfe und Übersetzung aus README und Glossar speisen (String Catalog, Hilfe im Menü); kein eigener Schritt, nebenbei im Auge behalten: neue Oberflächentexte glossartreu und lokalisierbar halten.
- 22.12.2026 [VI] CLI auf Linux bzw. Raspberry Pi als „Bildschirmschoner“ für gelangweilte Rechner; dort wirkt die Swift-Task-Priorität kaum, `nice` wäre das Mittel.
- 22.12.2026 [VI] Menüsprache gemischt („File“, „Edit“, „Help“ neben „Lauf“), weil die Entwicklungssprache `en` ist; mit der Mehrsprachigkeit klären.

## Zurückgestellt

- Lokale Kalibrierwerte erst bei nachgewiesenem Nutzen über Sitzungen hinweg
  speichern. Hardware, Build, Suchweg, Optionen, Add-ons, Priorität und
  Kantenlage unterscheiden.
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
