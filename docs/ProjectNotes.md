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

### M1 – Bestand klären [VI]

**Ziel**

Code, Verzeichnisbaum und Dokumentation sind wieder überschaubar, bevor
neue Funktionen hinzukommen. Die Quellstruktur in der README ist der Einstieg.

**Vorgehen**

1. Je Bereich der Quellstruktur Dateien und Typen sichten. Kandidaten sind
   Code, der nur aus Tests oder Vorschauen erreichbar ist, doppelte Wege und
   Hüllen ohne eigenen Nutzen. Kandidaten mit Beispiel hier sammeln und das
   Entfernen mit [VI] abstimmen.
2. Die README straffen. Die Bedienung von GUI und CLI kurz halten. Die
   Quellstruktur nennt je Ordner den Zweck und stimmt mit dem Baum überein.
3. Die in GUI und CLI sichtbaren Begriffe am Glossar prüfen. Festlegen, was
   der Nutzer sehen muss (Reihe, Bereich, Paket, Takt) und was intern bleibt.

**Kandidaten aus der Sichtung vom 20.12.2026 [CA]**

`Sources/` umfasst rund 9.750 Zeilen: GUI 3.323, Core 3.738, Storage 1.149,
Configuration 877, CLI 666. Kein Typ und keine Funktion ist außerhalb der
eigenen Deklaration unbenutzt. Toter Code ist also nicht das Problem, wohl
aber die Anordnung.

- `Brick.multiples` ist öffentlich und nur aus Tests aufgerufen. Vorschlag:
  behalten, die Ablage skalierter Ziegel im Backlog braucht sie.
- `ScanView.swift` (713 Zeilen) enthält Layout, Profileditor, Laufsteuerung,
  Export und die von `CheckForm` mitgenutzten Felder (`SearchPathSection`,
  `ParallelismFields`, `CalibrationFields`, `SettingsGrid`). Vorschlag: nach
  Aufgabe in Dateien teilen, bevor M2 und M3 die Laufsteuerung erweitern.
- `Sources/GUI/EulerZiegelApp/` hat 18 Dateien ohne Unterordner. Vorschlag:
  nach Fachlichkeit gliedern, etwa Scan, Prüfung, Ablage und Gemeinsam.
- Die README hat 832 Zeilen, davon GUI 270, Profilformat 108, CLI 114 und
  Core-Schnittstelle 86. Vorschlag: README für Zweck, Schnellstart und
  Quellstruktur. Profilformat und Core-Schnittstelle als eigene Referenz
  unter `docs/`.
- Arbeit, die SQL leisten kann: Die meisten Zählungen und Prüfungen laufen
  bereits in SQL. Die CLI-Fußzeile zählt jetzt per SQL, statt alle Ziegel
  und Bereiche zu laden. Die umgekehrte Laufreihenfolge in der GUI bleibt in
  Swift, ein `DESC`-Parameter wäre mehr Code als ein `reversed()`.

**Prüfung**

Build und Tests sind grün. Die Quellstruktur der README stimmt mit dem Baum
überein. Der Umfang von `Sources/` ist nicht gewachsen.

### M2 – Dauerlauf [VI]

**Ziel**

Ein langer Scan oder Prüflauf zeigt regelmäßig Teilstücke, speichert ruhig im
Hintergrund und übersteht Pause, Stop, Ruhezustand und Absturz ohne Lücken.

**Voraussetzungen**

[Workerzeit-Versuch](Experimente/WorkerzeitAblage/README.md), Modus „während
des Laufs“ im [Entwurf Ergebnisablage](Entwuerfe/Ergebnisablage.md),
Fehlerfälle im [Architekturcheck](Architekturcheck.md).

**Vorgehen**

1. Den Liefertakt in den `RangeExecutor` übernehmen. Teilstücke einzeln über
   `RunControl` vergeben. Den verspäteten Timer bei voll ausgelasteten Workern
   prüfen. Core-Version erhöhen und die Diagramme mitziehen.
   Später andocken: Fortschritt auf Anforderung nutzt dieselbe Generation.
2. Meldungen „berechnet“ und „gesichert“ trennen. Den Schreibpuffer nach
   `Storage` übernehmen, gemeinsam für `StoredSearch` und `StoredCheck`.
   Die Pufferfälle des Versuchs und eine langsame Ablage mit echter
   Wartezeit als Tests mit Swift Testing abbilden.
   Option [VI]: Benachbarte Bereiche desselben Laufs beim Einfügen in SQL
   verlängern, statt sie im Puffer zu vereinigen. Die Frist bleibt im Puffer.
   Option [VI]: Regeln wie Überlappung, Funde im Bereich und Reihenname als
   Trigger, `CHECK` oder berechnete Spalte ins Schema legen. Das erleichtert
   eine spätere MariaDB-Umsetzung. Die Ziegel-Validierung beim Öffnen nur noch
   auf Anforderung ausführen, neue Ziegel prüft `record` weiterhin.
3. Den b-Fortschritt auf das Originalpaket beziehen und im App-Fenster
   während einer einzelnen langen Kante prüfen.
4. Ruhezustand und App Nap während eines Laufs verhindern. Läufe, die nach
   einem Absturz als `running` stehen bleiben, als „unerwartet beendet“ zeigen.
5. Aktivitätsanzeige: oben Zustand, Fortschritt, Restzeit, Funde und
   „zuletzt gesichert“, Fachzähler eingeklappt. CLI: eine Fortschrittszeile,
   die sich an Ort und Stelle überschreibt, am Ende eine Zusammenfassung.

**Prüfung**

Nach Fortsetzung entsprechen Abdeckung und Funde dem Kontrolllauf, ohne
Lücken oder Doppelzählung. Ein mehrstündiger Lauf mit Pause, Ruhezustand
und Neustart der App bleibt vollständig.

### M3 – Sichern nach Abschluss [VI]

**Ziel**

Ein Lauf ohne Ablage verhält sich wie ein ungesichertes Dokument. Man kann
speichern, verwerfen oder weiterrechnen. Details im [Entwurf Ergebnisablage](Entwuerfe/Ergebnisablage.md).

**Vorgehen**

1. Pakete mit Grenzen und Zeiten im Lauf halten. Hinweis „nicht gesichert“,
   Sichern mit ⌘S und Nachfrage beim Beenden. Der Lauf-Eintrag entsteht erst
   beim Speichern.
2. Beim Speichern nur fehlende Bereiche übernehmen. Die Bedeutung für
   Prüfung und `recheck` vorher festlegen.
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

- Falls `os_unfair_lock is corrupt` bei parallelem Testlauf und Build des
  Performance-Targets erneut auftritt, die Sperren in `EulerCore.Progress`
  und `AddOns.FilterCounter` prüfen. [CA]
- In Instruments die Intervalle `prepare` und `range` unter Points of Interest
  prüfen. Bei „log archive is corrupt or incomplete“ zuerst Leserechte
  für `/var/db/diagnostics` und Vollständigkeit der Aufzeichnung klären.
- Prüfen, ob sich das schnellere [Laufzeitniveau von Euklid SidePairs](Experimente/EuclidSidePairsLaufzeitniveaus/README.md)
  über die Registerbelegung der Skalierschleife reproduzieren lässt.

### Storage

- Bei Fortsetzungen ein Raster ab der Untergrenze der Auswahl erproben,
  ohne gespeicherte Prüfgrenzen zu verschieben. Durch den Schreibpuffer
  weniger dringend. [VI]
- Eine unabhängig geprüfte Testreferenz aufbauen.
- Ablage primitiver Tripel und Ableitung skalierter Ziegel untersuchen.
  `bricks` bleibt primitiven Ziegeln vorbehalten.
- Die Ablage sichern können, etwa über die Online-Sicherung von SQLite. [CA]

### GUI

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

- (leer)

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
