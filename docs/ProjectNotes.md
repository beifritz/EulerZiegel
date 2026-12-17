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

### 1. Kleine Diagonalabstände untersuchen [CA]

**Ziel**

Für primitive Ziegel mit `a > b > c` klären, welche kleinen Abstände zwischen
der größten Kante `a` und einer Flächendiagonale möglich sind. Diesen Schritt
zuerst außerhalb des Core bearbeiten.

**Voraussetzungen**

- [Herleitung und Beobachtungen](Forschungslog.md#2026-12-17--dynamische-unterkante-für-flächenpaare)
  lesen. Mit `python3 docs/Experimente/dynamische-unterkante.py Daten/dev.sqlite`
  die Ausgangswerte prüfen. Stand, Ziegelzahl und größte Kante dokumentieren.
- Den [Beweis zur Teilbarkeit durch 120](Experimente/LegPairFlaechen.md#beweis-der-teilbarkeit-durch-120)
  nur bei zwei primitiven Flächen anwenden.

**Vorgehen**

1. Auf `experiment/diagonalabstaende` das [Prüfskript](Experimente/dynamische-unterkante.py)
   erweitern. Für den Partner `x` den Abstand `g = √(a² + x²) − a` getrennt
   für `x = c` und `x = b` auswerten. Je Paritätsfall Minimum und Beispiel ausgeben.
2. Bei geradem `a` und ungeradem `x` den Abstand 1 untersuchen, bei ungeradem
   `a` die Abstände 2, 4, 6, 8, 10 und 12. Für jeden Abstand zuerst mögliche
   Ausschlüsse durch Quadratreste und Teilerfremdheit prüfen.
3. Unabhängig vom Datenbankbestand bis `EulerCore.maximumEdge` gezielt suchen.
   Für festes `g` die Partner `x` bis `isqrt(g * (2 * maximumEdge + g))`
   durchlaufen. Aus `a = (x² − g²) / (2g)` nur ganzzahlige Werte mit
   `x < a ≤ maximumEdge` und passender Parität übernehmen.
4. Die fehlende Kante `y` aus allen positiven Faktorzerlegungen `u · v = x²`
   mit `u < v` und gleicher Parität bestimmen. Für `y = (v − u) / 2` die
   Bedingungen `0 < y < a`, `y ≠ x`, ganzzahlige Diagonale zu `a` und
   `ggT(a, x, y) = 1` prüfen. Nach Größe von `x` und `y` den Fall zuordnen.

**Prüfung**

- Mit kleinen Grenzen gegen vollständige Brute Force prüfen. Als Positivkontrollen
  für `x = c` auch die Abstände 3, 14 und 4 bei (6336, 748, 195),
  (693, 480, 140) und (240, 117, 44) suchen.
- Je Abstand und Partnerrolle Beweis, Gegenbeispiel oder tatsächlich geprüfte
  Grenze angeben. Ein ergebnisloser Suchlauf ist kein allgemeiner Beweis.
  Skript und Auswertung unter `docs/Experimente/` ablegen und im Forschungslog verlinken.

### 2. Dynamische Unterkante als Suchfilter vergleichen [CA]

**Ziel**

Feststellen, ob eine höhere Startkante messbar Rechenzeit spart, ohne den
Suchvertrag, das Profilfeld `minEdge`, die Ergebnisreihe oder die Bedeutung
des Tripelzählers zu ändern.

**Umfang**

Nur für den jeweiligen Suchweg und die jeweilige Partnerrolle bewiesene
Schranken einsetzen. Die beobachteten Minima 3 und 14 allein genügen nicht.
Die Messung mit den bereits bewiesenen Grenzen ist auch bei offenen Fragen
aus Experiment 1 möglich.

**Vorgehen**

1. Auf `experiment/unterkante-bruteforce` den unveränderten Stand als Referenz
   messen. Für Brute Force direkt und SidePairs zwei Varianten vergleichen.
   Die allgemeine Variante nutzt `h = 1`, die zweite bei ungeradem `a` zunächst
   `h = 2`. Nur bei zwei sicher durch vier teilbaren Kanten gilt `h = 4`.
2. Die effektive Unterkante mit ganzzahliger Wurzel nach der
   [Herleitung](Forschungslog.md#2026-12-17--dynamische-unterkante-für-flächenpaare)
   vor der Partnerschleife berechnen. Leere Intervalle überspringen, Paritätsstart
   anpassen und bei direkter Brute Force auch skalierte Ziegel erhalten.
3. Bei Euklid und Gauß prüfen, ob sich vor der Paarerzeugung Arbeit einsparen
   lässt. Bereits gültige Paare erfüllen die allgemeine Schranke automatisch.

**Prüfung**

- Alle sechs Suchwege für dieselben Aufträge vergleichen. `minEdge` 1 und größer,
  getrennte Bereiche, exakte Grenztreffer und leere Intervalle abdecken.
  Treffer und verfügbare Tripelzahlen müssen je Suchweg mit der Referenz
  übereinstimmen. Änderungen der Filterzähler erklären.
- Release-Messungen mit festen Eingaben, gleicher Workerzahl und gleichen Add-ons
  wiederholen. Kandidatenzahlen und Laufzeiten getrennt ausweisen. Erst nach
  Korrektheitsprüfung und reproduzierbarem Vorteil eine Übernahme empfehlen.

### Weitere offene GUI-Aufgaben

- Scan-Einstellungen weiter „zurecht rücken“ [VI]: Bereichseditor (`EdgeRangeEditor`) war
  der erste Punkt; weitere Punkte des Blocks nennt [VI]. Offen [CA]: Regler und Raster in
  der App mit der Maus prüfen; Tests für `EdgeScale` (Abbildung, Einrasten) ergänzen
  (Datei dafür in die Test-Target-Ausnahmen der pbxproj aufnehmen).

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

#### Forschungsprojekt „Blumenstrauß“ – Euler-Ziegel als Richtungen [VI]

**Ziel**

Wie viel von einem Euler-Ziegel steckt schon in den Richtungen seiner drei
Flächenpaare? Lässt sich aus ihrem Zusammenspiel die Form eines Ziegels erkennen
und vielleicht sogar erzeugen, bevor wir seine Kantenlängen kennen?

Das Bild von [VI] ist ein Blumenstrauß. Alle Ziegel gehen als Vektoren vom
selben Ursprung aus. Jeder Stiel steht für eine Richtung im Raum. Betrachtet
man einen einzelnen Stiel von drei Seiten, sieht man seine Projektionen auf
die Koordinatenebenen, also die drei `LegPair` eines `Brick`. Wie hängen diese
drei Richtungen zusammen? Was sieht man, wenn man viele Stiele nach ihrer
Richtung ordnet und einzelne Winkelbereiche herausgreift?

Der Reiz liegt darin, geometrisch zu denken und exakt mit ganzen Zahlen und
Brüchen zu rechnen. Winkel vergleichen, ohne Winkel auszurechnen. Richtungen
auf eine gemeinsame Fläche bringen, ohne jeden Vektor auf Länge eins zu teilen.

**Voraussetzungen**

Mit einem Ziegel und Papier beginnen. Danach die [Flächenanalyse](Experimente/LegPairFlaechen.md)
und die primitiven Ziegel aus `Daten/dev.sqlite` als Vergleichsbestand verwenden.
Begriffe wie projektive Koordinaten, rationale Trigonometrie und gaußsche
ganze Zahlen jeweils am Beispiel erklären, sobald sie eine Frage beantworten.

**Umfang**

Eigenständiges, in Etappen teilbares Experiment. Den Zeitpunkt legt [VI] fest.
Die laufende Reihenfolge für Core, GUI und CLI bleibt davon unberührt.
Zunächst außerhalb der produktiven Suche arbeiten. Eine Visualisierung oder
ein neuer Suchweg kann später aus den Erkenntnissen entstehen.

**Vorgehen [CA]**

1. **Drei Flächen, ein Ziegel.** Für `(240, 117, 44)` die Paare `(a,b)`,
   `(a,c)` und `(b,c)` auf ihre Grundformen `(80,39)`, `(60,11)` und
   `(117,44)` kürzen. Die Faktoren 3, 4 und 1 zunächst beiseitelegen.
   Wie lassen sich die gemeinsamen Kanten allein aus den Richtungen wiederfinden?
2. **Form vor Größe.** Die Steigungen `p = b/a`, `q = c/a` und `r = c/b`
   erfüllen `q = p · r`. Zwei bestimmen die dritte. Untersuchen, wann zwei
   pythagoräische Richtungen eine dritte pythagoräische Richtung liefern.
   Für einen gekürzten Bruch `u/v` muss `u² + v²` ein Quadrat sein. Aus
   `(1,p,q)` durch Beseitigen der Nenner und Kürzen mit dem ggT den
   primitiven Ziegel rekonstruieren.
3. **Den Strauß aufteilen.** Jeden Strahl durch die Ebene `a = 1` schneiden.
   Der Punkt `(b/a,c/a)` beschreibt seine Richtung exakt. So lassen sich
   Bereiche durch rationale Grenzen abstecken und per Kreuzmultiplikation
   prüfen. Für die gegenseitige Neigung zweier Strahlen auch das Verhältnis
   `|u × v|² / (|u|² · |v|²)` untersuchen. Es genügt, quadrierte Längen
   und Skalarprodukte zu kennen. Bei großen Zahlen Überläufe vermeiden.
4. **Muster prüfen.** Teilen sich Ziegel mit derselben primitiven Flächenrichtung
   bestimmte Linien oder Familien im Schnittbild? Häufungen und Lücken bei
   wachsenden Suchgrenzen vergleichen. Beachten, dass gleich große Flächen im
   Schnittbild unterschiedlich große Raumwinkel abdecken.
5. **Erzeuger untersuchen.** Die drei Richtungen auf ihre gaußschen Erzeuger
   zurückführen. Prüfen, ob sich die Verträglichkeit der Flächen schon an
   diesen Erzeugern erkennen lässt. Als offene Vertiefung untersuchen, was
   Quaternionen zur Beschreibung räumlicher Drehungen beitragen und welche
   Drehungen die drei ganzzahligen Flächendiagonalen erhalten.

**Prüfung**

- Einen Ziegel und mehrere Vielfache auf denselben Punkt abbilden. Für jeden
  Ziegel des Vergleichsbestands aus zwei Richtungen die dritte und alle drei
  primitiven Kanten exakt zurückgewinnen. Auch unverträgliche Paare testen.
- Prüfen, ob die Konstruktion selbständig Ziegel erzeugt oder lediglich bekannte
  Ziegel anders beschreibt. Einen möglichen Erzeuger für kleine Grenzen mit
  einer vollständigen Referenzsuche vergleichen.
- Beobachtungen, Gegenbeispiele und Beweise je Etappe getrennt festhalten.
  Eine ganzzahlige Raumdiagonale ist eine zusätzliche Frage und keine
  Voraussetzung für das Experiment.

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
