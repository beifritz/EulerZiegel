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

### M2 – Dauerlauf [VI]

**Ziel**

Ein langer Scan oder Prüflauf zeigt regelmäßig Teilstücke, speichert ruhig im
Hintergrund und übersteht Pause, Stop, Ruhezustand und Absturz ohne Lücken.

**Voraussetzungen**

[Workerzeit-Versuch](Experimente/WorkerzeitAblage/README.md), Modus „während
des Laufs“ im [Entwurf Ergebnisablage](Entwuerfe/Ergebnisablage.md),
Fehlerfälle im [Architekturcheck](Architekturcheck.md).

**Vorgehen**

6. Ruhezustand von Hand prüfen [VI], danach Versionssprung für Core und Anwendung.
   Der [Dauertest](Experimente/Dauerlauf/README.md) besteht.

**Prüfung**

Nach Fortsetzung entsprechen Abdeckung und Funde dem Kontrolllauf, ohne
Lücken oder Doppelzählung. Ein mehrstündiger Lauf mit Pause, Ruhezustand
und Neustart der App bleibt vollständig.
Ein Skript unter `docs/Experimente/Dauerlauf/` prüft Pause, Abbruch mit
`kill -9` und Neustart der CLI automatisch. Den Ruhezustand prüft [VI] von Hand.

### M3 – Sichern nach Abschluss [VI]

**Ziel**

Ein Lauf ohne Ablage verhält sich wie ein ungesichertes Dokument. Man kann
speichern, verwerfen oder weiterrechnen. Details im [Entwurf Ergebnisablage](Entwuerfe/Ergebnisablage.md).

**Vorgehen**

1. Pakete mit Grenzen und Zeiten im Lauf halten. Hinweis „nicht gesichert“,
   Sichern mit ⌘S und Nachfrage beim Beenden. Der Lauf-Eintrag entsteht erst
   beim Speichern.
2. Beim Speichern nur fehlende Bereiche übernehmen. Die Bedeutung für
   Prüflauf und Nachprüfung vorher festlegen.
3. Im selben Lauf um weitere a-Bereiche erweitern. Eine kleinere `minEdge`
   bildet heute eine eigene Reihe und bleibt [offene Frage](Entwuerfe/Ergebnisablage.md).

**Prüfung**

Wie im Entwurf. Verwerfen lässt die Ablage unverändert.

### Danach [VI]

- [Lange Läufe](Entwuerfe/LangeLaeufe.md) als nächster Meilenstein nach M3:
  Task-Priorität und CPU-Zeit. Erster Schritt: `.userInitiated` gegen `.utility` mit zehn Workern
  parallel zu einem Xcode-Build.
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

- In Instruments die Intervalle `prepare` und `range` unter Points of Interest
  prüfen. Bei „log archive is corrupt or incomplete“ zuerst Leserechte
  für `/var/db/diagnostics` und Vollständigkeit der Aufzeichnung klären.
- Prüfen, ob sich das schnellere [Laufzeitniveau von Euklid SidePairs](Experimente/EuclidSidePairsLaufzeitniveaus/README.md)
  über die Registerbelegung der Skalierschleife reproduzieren lässt.

### Storage

- Benachbarte Bereiche desselben Laufs beim Einfügen in SQL verlängern, statt
  sie im Puffer zu vereinigen. Die Frist bleibt im Puffer.
- Regeln wie Überlappung, Funde im Bereich und Reihenname als Trigger, `CHECK`
  oder berechnete Spalte ins Schema legen. Erleichtert eine spätere
  MariaDB-Umsetzung. Die Ziegel-Validierung beim Öffnen dann nur auf Anforderung.
- Bei Fortsetzungen ein Raster ab der Untergrenze der Auswahl erproben,
  ohne gespeicherte Prüfgrenzen zu verschieben. Durch den Schreibpuffer
  weniger dringend. [VI]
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
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- [Entwurf „Blumenstrauß“](Entwuerfe/Blumenstrauss.md) zu Richtungen der
  drei Flächenpaare und ihrer Beziehung zur Ziegelform untersuchen. [VI]

## Ideen-Eingang

Neue Ideen hier als eine Zeile mit Datum und Kürzel festhalten. Sie werden
nicht ausgearbeitet und ändern keinen laufenden Meilenstein. Beim Abschluss
eines Meilensteins entscheidet [VI] je Idee: Meilenstein, Backlog, Entwurf
oder verwerfen.

- 20.12.2026 [CA]: Die Auswahl im Editor sichtbar „Auswahl (größte Kante)“ nennen, wenn M3 Auswahl und Bestand in einer Ansicht zeigt. Dann gilt: Auswahl = was gerechnet werden soll, Paket = was gerade gerechnet wird, Bereich = was gesichert ist.
- 21.12.2026 [CA]: Diagrammrolle für `step` klären (Abbruch und Fortschritt). Heute GaussDirekt `observation`, Hooks `control`.
- 22.12.2026 [VI]: Paketraster für die automatische Abstimmung (runde Paketgrößen statt z. B. 2.501); hilft auch Ablage und Defragmentierung. Später andocken: `PackageTuning`.
- 22.12.2026 [VI]: GUI-Bedienung von Such- und Prüflauf grundsätzlich in Paketen denken, Kanten sekundär (Raster „Pakete“ mit Paketzählung, Grenzen bleiben Kanten). Die CLI plant Läufe und Messungen weiter in Kanten. Die Ablage rechnet intern mit einer festen Paketgröße. Hängt am Paketraster; offene Punkte: Raster bei Änderung der Paketgröße, Pakete ab Auswahlstart statt ab 1, Fortsetzungen, zwei Paketzählungen (Lauf, Editor). Vermutlich ein Entwurf.
- 22.12.2026 [VI]: Forschungskennzahl Delta-Laufzeit zum vorherigen gefundenen Ziegel, dazu Ziegel/s je Suchweg. Vermutung [VI]: Die Rate fällt mit wachsender Kante, ungleichmäßig. Der Abstand in Kanten ist vom Suchweg unabhängig, die Rechenzeit nicht. Ohne Schemaänderung nur je Paket ableitbar (`ranges.seconds`, `findings.range_start`). Darstellung [CA]: über der Kante `a` statt über der Wanduhr, Rechenzeit innerhalb des Pakets linear auf `a` verteilt; so stört der gesammelte Fundzeitpunkt von SidePairs nicht.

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
