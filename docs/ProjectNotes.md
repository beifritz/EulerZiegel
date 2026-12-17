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

- Scan-Einstellungen weiter „zurecht rücken“ [VI]: Bereichseditor (`EdgeRangeEditor`) war
  der erste Punkt; weitere Punkte des Blocks nennt [VI]. Offen [CA]: Regler und Raster in
  der App mit der Maus prüfen; Tests für `EdgeScale` (Abbildung, Einrasten) ergänzen
  (Datei dafür in die Test-Target-Ausnahmen der pbxproj aufnehmen).

### Experimente zu Flächenpaaren und dynamischer Unterkante [CA]

**Ziel**

Klären, welche Eigenschaften der drei Flächen eines primitiven Ziegels allgemein
gelten und welche davon die Suche nachweislich vereinfachen.

**Voraussetzungen**

- [Flächenpaare und die 16 Sonderfälle](Experimente/LegPairFlaechen.md)
  mit dem [Auswertungsskript](Experimente/legpair-flaechen.py) nachvollziehen.
- [Herleitung der Unterkante](Forschungslog.md#2026-12-17--dynamische-unterkante-für-flächenpaare)
  und [Prüfskript](Experimente/dynamische-unterkante.py) heranziehen.
  Für beide Auswertungen den verwendeten Stand von `Daten/dev.sqlite` dokumentieren.

**Umfang**

Die mathematischen Untersuchungen laufen außerhalb des Core. Der Suchvertrag,
`minEdge` im Profil, die Ergebnisreihen und die Bedeutung des Tripelzählers
bleiben unverändert. Nur bewiesene Schranken als Suchfilter erproben.

**Vorgehen**

1. **Skalierungsfaktor der dritten Fläche.** Bei zwei primitiven Flächen prüfen,
   ob der ggT der beiden geraden Kanten immer durch 120 teilbar ist. Die Faktoren
   8, 3 und 5 einzeln untersuchen. Für jeden Faktor einen Beweis oder einen
   konkreten Gegenbeispiel-Ziegel suchen.
2. **Abstand zur Flächendiagonale.** Für die größte Kante `a` und die kleinste
   Kante `c` den Abstand der Flächendiagonale zu `a` untersuchen. Bei geradem
   `a` und ungeradem `c` den Abstand 1 prüfen (beobachtetes Minimum 3).
   Bei ungeradem `a` die geraden Abstände 2 bis 12 prüfen (Minimum 14).
   Gezielt nach einer passenden mittleren Kante `b` suchen. Gesondert klären,
   ob eine Schranke für `c` auch für das Paar `(a, b)` gilt.
3. **Dynamische Unterkante messen.** Bei Brute Force direkt und SidePairs die
   bisherige Schleifengrenze mit der allgemeinen und der paritätsabhängigen
   Schranke vergleichen. Die direkte Gegenprobe muss auch skalierte Ziegel
   erfassen. Bei Euklid und Gauß prüfen, ob sich vor der Paarerzeugung Arbeit
   einsparen lässt. Bereits gültige Paare brauchen keine zusätzliche Prüfung.

**Prüfung**

- Beweise, Gegenbeispiele und offene Vermutungen getrennt im Forschungslog
  festhalten. Bei begrenzten Suchen die untersuchten Grenzen angeben.
- Alle sechs Suchwege mit identischer Bereichsauswahl vergleichen, auch für
  `minEdge` über 1 und getrennte Bereiche. Treffer und verfügbare Tripelzahlen
  müssen je Suchweg gleich bleiben. Geänderte Filterzähler erklären.
- Release-Vergleiche mit gleichen Eingaben, Workerzahlen und Add-ons wiederholen.
  Eingesparte Kandidaten und gemessene Laufzeit getrennt ausweisen.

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
- Batch-Grenzen am Raster ausrichten [VI]: Fortsetzungen zerlegen Lücken heute ab deren
  Anfang mit der aktuellen Bereichsgröße, abgelegte Bereiche werden dadurch unregelmäßig
  (Reihe 1 in `dev.sqlite`: 1.271 Bereiche, Größen 10 … 2.000.000). Vorschlag: Grenzen auf
  Vielfache der Bereichsgröße ab der Untergrenze legen; offen, wie Läufe mit anderer
  Bereichsgröße einsortiert werden.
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
