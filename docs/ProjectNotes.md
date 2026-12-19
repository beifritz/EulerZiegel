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

### Vor der Workerzeit die Ablage absichern [CA]

**Voraussetzungen**

Die Änderungen aus dem [Architekturcheck](Architekturcheck.md) mit [VI]
abstimmen. Die zugehörigen Fehlerfälle und Tests stehen dort.

**Vorgehen**

1. Lesezugriffe während einer Schreibtransaktion isolieren.
2. Fehler beim Laufabschluss sichtbar machen und späten Stop mit dem
   gespeicherten Status abgleichen.
3. Vor produktiven Teillieferungen den Rückstau begrenzen und die lückenlose
   Abdeckung je Bestandsbereich sicherstellen.

### Pause und Fortsetzen für Scan und Prüfung [VI]

**Ziel**

Freie Scans, gespeicherte Scans und Prüfungen im selben Lauf pausieren und
fortsetzen. Scan und Prüfen bleiben in der jeweiligen Ansicht, Stop bleibt
im CoreCockpit.

**Umfang**

[CA] Pause und Fortsetzen als wechselnde Taste neben Stop im CoreCockpit
anbieten. Alle Fenster zeigen denselben Laufzustand. Profil, Prüfauswahl und
Datenbankbindung des laufenden Auftrags bleiben erhalten. Während der Pause
bleibt ein weiterer Start gesperrt. Die erste Ausbaustufe gilt für die
laufende App. Eine Wiederaufnahme nach App-Neustart ist eine eigene Aufgabe.

**Vorgehen**

1. [CA] In `RangeExecutor` bei einer Pause keine neuen Pakete mehr vergeben.
   Während der Vorbereitung die Anforderung vormerken. Bereits vergebene
   Pakete auslaufen lassen und Ergebnisse weiter abnehmen. Bis dahin
   „Pause angefordert“ anzeigen. Bei einem einzigen langen Paket kann der
   Lauf vorher enden. Dann gilt der reguläre Abschluss.
2. [CA] Erst „Pausiert“ melden, wenn alle Lieferungen verarbeitet und
   fällige Schreibvorgänge abgeschlossen sind. Keine Transaktion offen
   halten. Teilstände einer Prüfung im Lauf bewahren. Nur vollständige
   Bestandsbereiche als geprüft bestätigen.
3. [CA] Ohne aktives Warten auf Fortsetzen oder Stop reagieren. Fortsetzen
   setzt die Vergabe am nächsten offenen Paket fort. Pausenzeit aus aktiver
   Laufzeit und Durchsatz herausrechnen. Stop und Fehler müssen auch während
   des Wartens den regulären Abschluss auslösen können.
4. [CA] Für sehr lange Einzelpakete später mit der Workerzeit prüfen,
   ob frühere Haltepunkte ohne zusätzliche Uhrabfragen möglich sind.

**Prüfung**

Mit einem und vielen Paketen testen. Pause während Vorbereitung, Suche
und Ablage anfordern, aus dem zweiten Fenster fortsetzen oder stoppen.
Auch schnelles Umschalten, letzten Paketabschluss und Schreibfehler prüfen.
Nach Fortsetzen müssen Funde, Zähler und bestätigte Bereiche mit einem
durchgehenden Referenzlauf übereinstimmen, ohne doppelte Prüfungen.

### Workerzeit – Lieferzeit und Bestandsgrenzen entkoppeln [CA]

**Ziel**

Die [Messung mit GUI-Modell und SQLite](Experimente/WorkerzeitAblage/README.md)
auf längere Läufe übertragen. Vor einer produktiven Integration klären,
ob eine frühe Anzeige auch eine sofortige dauerhafte Ablage erfordert.

**Umfang**

Als Anregung dient die Blockverwaltung eines Dateisystems [VI]. Drei Größen
unabhängig wählen und damit die Fragmentierung des Bestands begrenzen:

- Die Paketgröße bestimmt, welche Kanten ein Worker übernimmt.
- Der Liefertakt bestimmt, wann die GUI vollständig berechnete Teilstücke sieht.
- Das Speicherintervall bestimmt, wann SQLite diese Teilstücke dauerhaft übernimmt.

Beispiel für den Versuch [CA]: Ein Worker liefert alle 10 s. Die Ablage
puffert bis zu 60 s und fasst direkt benachbarte Teilstücke desselben Laufs
und derselben Reihe vor dem ersten Speichern zusammen. Lücken bleiben offen,
Rechenzeiten werden addiert. Bereits gespeicherte Prüfgrenzen bleiben erhalten.

**Vorgehen**

1. Identische Aufträge mit festem Abschluss, 1 s und 10 s Takt vergleichen.
   Kosten der Einzelkantenaufrufe und der Datenbank getrennt messen. Anzahl
   der Bestandsbereiche, Ladezeit und Dauer eines späteren Prüflaufs erfassen.
2. Die [aufgezeichneten Lieferungen](Experimente/WorkerzeitAblage/README.md#speicherintervalle-mit-identischen-teillieferungen)
   durch einen echten zeitgesteuerten Puffer ersetzen. Auch bei ausbleibender
   Folgelieferung die Frist einhalten. Bei regulärem Ende und Stop
   den Restpuffer schreiben. Auch einen Prozessabbruch vor dem Schreiben und
   einen Fehler während der Transaktion testen. Bei Wiederaufnahme zählt
   für `Coverage` nur der bestätigte Bestand. Den Aufwand für die erneute
   Berechnung ungesicherter Teilstücke gegen die vermiedene Fragmentierung abwägen.
3. Den b-Fortschritt auf das Originalpaket umrechnen und im echten App-Fenster
   auch während einer einzelnen langen Kante prüfen. Kontroll- und Testlauf
   mit gleicher Pufferung und gleichen Fortschrittsmeldungen wiederholen.

### Laufzeitanalyse – Prognose vor dynamischer Paketvergabe absichern [VI]

**Ziel**

Stufen 5 bis 7 des Bauplans nur bei belastbarer Prognose angehen.
README „Laufzeitanalyse“, Forschungslog vom 19.12.2026 und
`RunAnalysis` in Configuration als Einstieg verwenden. Der angezeigte
Fehler bewertet die Paketzeit bei tatsächlicher Paketgröße. Die Wirkung
einer anderen Größe und die Restzeit müssen separat überprüft werden.

**Vorgehen**

1. [Versuch zur Kantenlage](Experimente/PaketzeitKantenlage.md) auf mehrere
   aufeinanderfolgende Paketwellen ausweiten. Im Release-Build Probe und
   Test räumlich trennen, auch bei Lücken und kurzen Reststücken. Die
   Workerzahl innerhalb eines Vergleichs konstant halten. Bei SidePairs
   mit zehn Workern die Überschreitung der Zielzeit überprüfen. Den Fehler
   von Paketdauer und Restzeit getrennt ausweisen. Gleiche Suchaufträge
   mit fester Paketgröße als Kontrolle rechnen.
2. Erst danach dynamische Pakete auf einem Experiment-Branch erproben.
   Änderungen glätten und begrenzen. Bereits vergebene Bereiche beibehalten.
   Reststücke, Abbruch, Wiederaufnahme und Prüfgrenzen absichern.
3. Workerzahl separat bei konstantem Auftrag und Paketgröße variieren.
   Einzelworker, Kernzahl und Überbelegung vergleichen. Kleinste Workerzahl
   nahe dem besten Durchsatz bevorzugen. Vorbereitung und Filterkosten
   getrennt betrachten.
4. Für lange Scans und Prüfungen die Task-Priorität separat untersuchen [VI].
   Bei zehn Workern `.userInitiated`, `.utility` und `.background` vergleichen.
   Dieselbe Reihe mit vier Workern wiederholen. Auftrag und Paketgröße
   konstant halten. Jeweils ohne Fremdlast und während eines reproduzierbaren
   Xcode-Builds messen. Builddauer ohne Suche als Referenz erfassen.
   Durchsatz, Reaktionsfähigkeit der Oberfläche und Stop-Latenz vergleichen.
   In `ScanViewModel`, `CheckViewModel` und `RangeExecutor` die tatsächlich
   wirksame Priorität prüfen, einschließlich möglicher Anhebung beim Warten
   auf `worker.value`. Messwerte für die Kalibrierung nach Priorität trennen.
5. Speicherung lokaler Erfahrungswerte zurückstellen. Bei Bedarf Hardware,
   Build, Suchweg, Optionen, Add-ons und Lage der Auswahl unterscheiden.

### GUI: „Dimensionen“ – gefundene Euler-Ziegel begreifbar machen [VI]

**Ziel**

Jemand, der neben dem Scanner sitzt, soll ohne mathematische Vorkenntnisse
verstehen, wie groß ein Fund wäre. Zwei Fragen führen durch die Darstellung.
Wie groß wäre dieser eine Ziegel? Wie viel Platz nähmen alle Ziegel dieses
Laufs zusammen ein, wenn man ihr Material zu einem Würfel formen könnte?

Die Kantenzahlen sind einheitenlos. Erst der frei gewählte Maßstab macht
daraus ein Gedankenexperiment. Bei 1 mm je Kanteneinheit wird aus dem
Ziegel (240, 117, 44) ein handlicher Quader von 24 × 11,7 × 4,4 cm mit
rund 1,24 Litern Volumen. Beim Fund (99.988.560, 58.793.931, 2.868.580)
wäre allein die längste Kante fast 100 km lang. Der Vergleich soll diese
Spanne anschaulich machen, auch wenn man die Zahlen nicht mitliest.

**Voraussetzungen**

README „GUI“ und die Übernahme der Pakete in `ScanViewModel` lesen.
`ScanView`, `CoreActivityView`, die Ziegelliste und ihre Detailansicht
auf geeignete Einbauorte prüfen. Die folgenden Details sind ein Vorschlag
[CA] für den ersten Schritt.

**Umfang**

- Im Scan eine einklappbare Sektion „Dimensionen“ unter der Core-Anzeige
  vorsehen. Scan und Stop müssen in kleinen Fenstern erreichbar bleiben.
  Die Anzeige funktioniert auch ohne Datenbank und ohne Fortschritts-Add-on.
- „Einzelziegel“ folgt dem zuletzt übernommenen Treffer, bis der Nutzer
  einen Ziegel in der Tabelle auswählt. Die Auswahl hat Vorrang, auch wenn
  neue Pakete eintreffen. Nach Abwahl wieder dem letzten Treffer folgen.
  Bei parallelen Paketen bestimmt die Empfangsreihenfolge den letzten Fund.
- „Sammlung“ umfasst alle übernommenen Treffer des aktuellen Scans,
  unabhängig von Tabellenseite und Sortierung. Bei einem gespeicherten
  Scan zählen nur neue Funde. Keine alten Bestände oder Prüftreffer addieren.
- Maßstab sichtbar und umschaltbar, zunächst 1 mm je Kanteneinheit.
  Auswahl von nm, µm, mm, cm und m. Ein Wechsel aktualisiert beide Ansichten
  sofort und lässt Suchprofil, laufende Suche und gespeicherte Daten unberührt.
- Später denkbar sind eine maßstäbliche 3D-Ansicht mit Vergleichsobjekt,
  der Vergleich zweier Ziegel und Auswertungen je Reihe, Tabellenauswahl
  oder über alle eindeutigen Ziegel der Datenbank. Diese Erweiterungen
  bleiben außerhalb des ersten Schritts.

**Vorgehen**

1. Je übernommenem Paket einmal Volumensumme, letzten Treffer und
   volumenmäßig größten Ziegel aktualisieren. An der Übernahme in
   `pendingRows` ansetzen. Beim Übertragen nach `allRows` nicht erneut
   zählen. Keine Berechnungen in den Suchschleifen oder pro Timer-Tick.
   Core, CLI und Datenbankschema bleiben unverändert.
2. In Kanteneinheiten rechnen. Für die Anzeige alle drei Faktoren vor
   der Multiplikation in `Double` umwandeln, da das Produkt den Bereich
   von `Int` überschreiten kann. Längen mit dem Maßstab multiplizieren,
   Volumina mit dessen dritter Potenz. Die Kubikwurzel des Gesamtvolumens
   liefert die Kantenlänge des gleich großen Würfels. Passende Einheiten
   und regionale Zahlenformate verwenden. Erst bei der Ausgabe runden.
3. Im Einzelbild einen proportionalen Quader mit den drei Kantenlängen,
   Volumen und einem vertrauten Vergleich zeigen. In der Sammlung Anzahl,
   Gesamtvolumen, größten Ziegel und Würfelkante zeigen. Eine kurze Aussage
   wie „Das entspricht etwa 3 Badewannen“ soll für sich verständlich sein.
   Gleicher Rauminhalt bedeutet weder gleiche Form noch gleiche Länge.
4. Eine nach Volumen geordnete Reihe von Vergleichsobjekten aufbauen,
   etwa Zuckerwürfel, Literkarton, Badewanne, Auto, Haus, Schwimmbecken,
   Pyramide, Kubikkilometer, Berg, Mond und Erde. Je Objekt Bezugsvolumen,
   Definition und Quelle oder nachvollziehbare Modellmaße dokumentieren.
   Bei Auto und Haus den umschließenden Quader ausdrücklich benennen.
   Schätzungen kennzeichnen. Bei unklarer Bezugsgröße lieber einen
   definierten Vergleichswürfel einsetzen.
5. Letzten erreichten und nächsten Meilenstein mit Symbol und Namen zeigen.
   Dazu den Anteil am nächsten Objekt als linearen Prozentwert ausgeben.
   Eine Übersicht über viele Größenordnungen darf logarithmisch sein,
   sofern sie als solche erkennbar ist. Unterhalb des ersten und oberhalb
   des letzten Objekts sinnvolle Vergleiche anbieten. Bei mehreren Sprüngen
   in einem Paket direkt den aktuellen Stand zeigen. Optional den neuen
   Meilenstein kurz hervorheben, bei Maßstabswechsel keine Fundmeldung.

**Prüfung**

- Noch kein Fund, erster Fund, mehrere Pakete in wechselnder Reihenfolge,
  Sortieren, Blättern, Auswahl und Abwahl prüfen. Stop behält den Teilstand,
  ein neuer Scan beginnt leer. Zwei Fenster dürfen Funde nicht doppelt zählen.
- Für (240, 117, 44) bei 1 mm exakt 1.235.520 mm³ vor der Anzeige-Rundung
  erwarten. Wechsel auf 1 cm verzehnfacht die Längen und vertausendfacht
  das Volumen. Der große Beispielfund ergibt bei 1 mm rund 16.863,58 km³.
- Sehr große Kanten, exakte Schwellen, übersprungene Meilensteine und
  Rückwechsel des Maßstabs testen. Rechenlogik mit Swift Testing absichern.
  Vorschauen für leere, kleine und astronomische Größen sowie schmale
  Fenster prüfen. Vergleiche müssen auch ohne Farbe verständlich sein.

### Core: Fortschritt auf Anforderung erproben [VI]

1. Auf einem Experiment-Branch die periodische Veröffentlichung mit einer
   Anforderung durch den Beobachter vergleichen. GUI und CLI setzen beim
   Lesen eine Generation. Jeder aktive Worker merkt sich lokal, welche
   Generation er bedient hat. Kein Worker darf die Anforderung für die
   anderen löschen. Langsame Leser dürfen keine Warteschlange erzeugen.
2. Nur an günstigen Kontrollpunkten nachsehen. Keine Uhr im Hotpath.
   Start, Abschluss, Abbruch und Ergebnisübergabe bleiben unabhängig vom
   Leser. Tripel und Filter lokal zählen, Treffer paketweise übergeben.
3. In Release für alle Suchwege ohne Leser, mit CLI- und GUI-Takt messen.
   Laufzeit, Aktualität und Sperren vergleichen. Nur bei belegtem Vorteil
   übernehmen. Referenz sind die begrenzten Meldungen je Paket.

- Anschließend Paketzeiten abgeschlossener Läufe für die nächste Abstimmung
  untersuchen. Kostenabhängig zugeschnittene, zusammenhängende Pakete als
  eigenes Experiment behandeln. [CA]

### GUI: Paketzeiten der Sitzungskalibrierung auf dem Mac prüfen [CA]

**Ziel**

Für Brute Force prüfen, wie schnell die ersten Pakete bei hohen Kanten
abgeliefert werden und wann die Zielzeit von 10 bis 60 Sekunden greift.

**Voraussetzungen**

README „Automatisch abstimmen“, `PackageTuning.swift` und `CalibrationSession.swift`
lesen. Im Release-Build messen. Debug separat auf Bedienbarkeit prüfen.
Die Startwerte ohne Messung sind Schätzungen. Zielzeit und Messergebnis gelten
nur bis zum Beenden der App. Die CLI kann die Grundregel reproduzieren.

**Vorgehen**

1. Brute Force direkt mit gleichen Optionen für 1–10.000 und 990.001–1.000.000
   starten. Jeweils vor und nach „Jetzt messen“ die ersten Paketzeiten,
   Workerzahl und Paketgröße erfassen. Nach einigen Paketen stoppen.
2. Im selben Fenster die Zielzeit von 10 auf 60 Sekunden ändern und in
   einem zweiten Fenster die Wiederverwendung prüfen. Bei kleinen Auswahlen
   begrenzen vier Pakete je Kern den Vorschlag. Bei einer Kante je Paket
   ist keine weitere Verkleinerung möglich.
3. Euklid mit langer Vorbereitung und Gauß mit demselben Profil vergleichen.
   Bei Zeitüberschreitung der Probe prüfen, ob der letzte Messwert erhalten
   bleibt. Vorbereitung und Paketlaufzeit getrennt ausweisen.
4. Im Prüfmodus offene, verstreute Bereiche wählen. Kontrollieren, dass
   die Paketgrenzen den Bestand respektieren und die Probe keine Prüfung
   verbucht. Ergebnisse mit Hardware und Build im Forschungslog festhalten.

## Backlog

### Experimentdokumentation

- [VI] Altbestand unter `docs/Experimente/` nach der Ordnerregel in
  [AGENTS.md](../AGENTS.md) migrieren. Zusammengehörige Dateien anhand der
  Auswertungen und des Forschungslogs zuordnen. Verweise, relative Pfade in
  Skripten und Aufrufbeispiele aktualisieren und anschließend prüfen.

### GUI

- Einmaliger Testabsturz „os_unfair_lock is corrupt“ (2026-12-17, Gesamtlauf parallel zu einem
  `xcodebuild` des Performance-Targets), Wiederholung 505/505 grün; bei erneutem Auftreten die
  Sperren in `EulerCore.Progress` und `AddOns.FilterCounter` prüfen. [CA]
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

- Fortschrittsauswertung und Anzeige für CLI und GUI bei konkretem Bedarf
  weiterentwickeln; zusätzliche Core-Daten sind noch nicht festgelegt.
- Signposts in Instruments sichtprüfen. Befund 2026-12-18 [CA]: Der Code sendet die
  Intervalle `prepare`/`range` korrekt (Kategorie Points of Interest), Instruments zeigt
  aber nichts („log archive is corrupt or incomplete“). Ursache: Das Standardkonto ohne
  Admin-Rechte darf den Log-Speicher `/var/db/diagnostics` nicht lesen. Aufzeichnung per
  `su <Admin>` und `sudo xcrun xctrace record … --signposts on` wiederholen und auswerten.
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
- Offen aus dem Speicherexperiment (`archive/datenspeicherung`): Handhabung großer
  Such- und Prüfbereiche, Dauerlauf, mehrere Schreiber, Stromausfall, verlässliche
  Testreferenz.

### Mathematik und Forschung

- [Kleine Diagonalabstände](Experimente/Diagonalabstaende.md) ohne obere
  Suchgrenze untersuchen. Für gerades `a` und ungeraden Partner bleibt Abstand 1
  offen, für ungerades `a` bleiben 2, 6, 8 und 10. Allgemeine Beweise oder
  Gegenbeispiele für beide Partnerrollen suchen. [CA]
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
- CLI: Fortschrittszeile per ANSI/Cursorsteuerung an Ort und Stelle überschreiben. [CA]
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
- Gespeichert wird vorerst in SQLite; das Schema darf sich noch ändern. Der Core
  bleibt unabhängig von der Speicherung.
