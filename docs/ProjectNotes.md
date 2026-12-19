# ProjectNotes

Offene Aufgaben und Prioritäten. Oben steht das Nächste, darunter der Backlog
nach Themen, am Ende das Zielbild als Referenz.

- Erledigtes und Entscheidungen: [Changelog](../CHANGELOG.md)
- Experimente, Messungen und mathematische Beobachtungen:
  [Forschungslog](Forschungslog.md), ausführlich im [Experimentverzeichnis](Experimente/README.md)
- Arbeitsregeln: [AGENTS.md](../AGENTS.md), Nutzung und API: [README.md](../README.md),
  Begriffe: [Glossar](Glossar.md)

[VI] legt die Reihenfolge fest. [CA] kennzeichnet Vorschläge. Der Backlog
enthält weitere offene Fragen ohne feste Reihenfolge.

## Nächstes

### Workerzeit – Lieferzeit und Bestandsgrenzen entkoppeln [CA]

**Ziel**

Die [Messung mit GUI-Modell und SQLite](Experimente/WorkerzeitAblage/README.md)
auf längere Läufe übertragen. Vor einer produktiven Integration klären,
ob eine frühe Anzeige auch eine sofortige dauerhafte Ablage erfordert.

**Voraussetzungen**

Vor produktiven Teillieferungen den Rückstau begrenzen und die lückenlose
Abdeckung je Bestandsbereich sicherstellen. Fehlerfälle und Pufferbeispiel
stehen im [Architekturcheck](Architekturcheck.md).

**Umfang**

Bei langen Einzelpaketen untersuchen, ob der Liefertakt frühere Pausen
ohne zusätzliche Uhrabfragen in den Suchschleifen ermöglicht.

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

1. Auf einem Experiment-Branch die Ersatzfunktion `forEachBatch` in
   [Takt.swift](Experimente/WorkerzeitAblage/Takt.swift) an `control:` anpassen.
   Den Versuch mit `build.sh` bauen und Pause, Fortsetzen und Stop prüfen.
   Die Pausensteuerung muss bis zu den Workern durchgereicht werden.
2. Identische Aufträge mit festem Abschluss, 1 s und 10 s Takt vergleichen.
   Kosten der Einzelkantenaufrufe und der Datenbank getrennt messen. Anzahl
   der Bestandsbereiche, Ladezeit und Dauer eines späteren Prüflaufs erfassen.
3. Die [aufgezeichneten Lieferungen](Experimente/WorkerzeitAblage/README.md#speicherintervalle-mit-identischen-teillieferungen)
   durch einen echten zeitgesteuerten Puffer ersetzen. Auch bei ausbleibender
   Folgelieferung die Frist einhalten. Bei Pause, regulärem Ende und Stop
   den Restpuffer schreiben. Auch einen Prozessabbruch vor dem Schreiben und
   einen Fehler während der Transaktion testen. Bei Wiederaufnahme zählt
   für `Coverage` nur der bestätigte Bestand. Den Aufwand für die erneute
   Berechnung ungesicherter Teilstücke gegen die vermiedene Fragmentierung abwägen.
4. Den b-Fortschritt auf das Originalpaket umrechnen und im echten App-Fenster
   auch während einer einzelnen langen Kante prüfen. Kontroll- und Testlauf
   mit gleicher Pufferung und gleichen Fortschrittsmeldungen wiederholen.

**Prüfung**

Auch bei langsamer Ablage muss der Puffer begrenzt bleiben. Bei vollem
Puffer warten die Lieferanten. Nach Fortsetzung müssen Abdeckung und Funde
dem Kontrolllauf entsprechen, ohne Lücken oder Doppelzählung. Erst dann
über produktive Teillieferungen entscheiden.

### Reihenfolge danach

1. [Task-Priorität und CPU-Zeit](#lange-läufe) messen.
2. [Reservierungen und unabhängige Fenster](#mehrere-clients) mit SQLite erproben.
3. Denselben Versuch auf GUI und parallele CLI-Prozesse ausweiten.
4. [Laufzeitprognosen](#laufzeitanalyse) prüfen, bevor Pakete dynamisch vergeben werden.

## Backlog

### Lange Läufe

**Ziel**

[VI] Ermitteln, mit welcher
Einstellung der Mac beim Scannen und Prüfen für andere Arbeit gut nutzbar bleibt.
Bis zum Abschluss des Versuchs steuern alle Fenster denselben Lauf.

**Umfang**

Für Liefertakt, Durchsatz, Restzeit und Kalibrierung zählt weiterhin die
verstrichene Zeit ohne bestätigte Pausen. Wartezeiten auf CPU-Zuteilung
gehören dazu. CPU-Zeit zunächst nur im Experiment erheben. Keine Änderungen
an Profilen, Datenbankschema oder Voreinstellungen vor der Auswertung.

**Vorgehen**

1. Jeweils einen Scan oder eine Prüfung im Release-Build ausführen. Für vier
   und zehn Worker jeweils `.userInitiated`, `.utility` und `.background`
   vergleichen. Suchweg, Optionen, Paketgröße, Auswahl und Ausgangsbestand
   konstant halten. Kalibrierwerte nach Priorität trennen.
2. Jeden Fall mehrfach ohne Fremdlast und parallel zu demselben Xcode-Build
   messen. Auch die Builddauer ohne Suche erfassen. Besonders zehn Worker
   mit `.background` gegen vier mit `.userInitiated` vergleichen.
3. In `ScanViewModel`, `CheckViewModel` und `RangeExecutor` angeforderte und
   wirksame Priorität bis zu den Workern prüfen. Eine mögliche Anhebung
   beim Warten auf `worker.value` mit Instruments untersuchen.
4. Prozess-CPU-Zeit aus Benutzer- und Systemzeit über dasselbe aktive Intervall
   wie die Laufzeit ermitteln. Den Quotienten als mittlere Zahl gleichzeitig
   genutzter logischer Kerne ausweisen. GUI und Ablage zählen im selben Prozess
   mit. Bei mehreren gleichzeitigen Läufen ist dieser Wert keinem einzelnen
   Lauf eindeutig zuzuordnen. Keine Zeitabfragen in den Suchschleifen.

**Prüfung**

Gleiche Funde und Prüfergebnisse voraussetzen. Lieferabstände, Durchsatz,
Builddauer, Bedienbarkeit von Xcode und App sowie Stop-Latenz gegenüberstellen.
Hardware, Build, Streuung und Messgrenzen dokumentieren. Erst danach über
einen Nebenhermodus entscheiden.

### Mehrere Clients

**Ziel**

[CA] Mit SQLite mehrere eigenständige Clients simulieren.

**Vorgehen**

1. Für Scan und Prüfung festlegen, wie Clients Arbeit reservieren, bestätigen
   und bei Pause, Stop, Absturz oder Verbindungsverlust wieder freigeben.
   Reservierungen getrennt von dauerhaft bestätigter Abdeckung führen.
2. Im Experiment jedem Fenster ein eigenes Profil, einen eigenen Auftrag
   und eine eigene Laufsteuerung geben. Datenbank und rechnerbezogene
   Kalibrierung gemeinsam nutzen. Mit drei Fenstern prüfen, dass Pause und
   Stop nur den jeweiligen Lauf betreffen und keine Arbeit doppelt vergeben wird.
3. Danach GUI und mehrere CLI-Prozesse gegen dieselbe SQLite-Datei testen.
   Nach Ausfall eines Clients müssen offene Bereiche wieder verfügbar sein.

### Laufzeitanalyse

**Ziel**

[VI] Prüfen, wie gut sich Paketdauer und Restzeit vorhersagen lassen.
README „Laufzeitanalyse“, Forschungslog vom 19.12.2026 und
`RunAnalysis` in Configuration als Einstieg verwenden. Der angezeigte
Fehler bewertet die Paketzeit bei tatsächlicher Paketgröße. Die Wirkung
einer anderen Größe und die Restzeit müssen separat überprüft werden.

**Vorgehen**

1. [Versuch zur Kantenlage](Experimente/PaketzeitKantenlage/README.md) auf mehrere
   aufeinanderfolgende Paketwellen ausweiten. Im Release-Build Probe und
   Test räumlich trennen, auch bei Lücken und kurzen Reststücken. Die
   Workerzahl innerhalb eines Vergleichs konstant halten. Bei SidePairs
   mit zehn Workern die Überschreitung der Zielzeit überprüfen. Den Fehler
   von Paketdauer und Restzeit getrennt ausweisen. Gleiche Suchaufträge
   mit fester Paketgröße als Kontrolle rechnen.
2. Nur bei belastbarer Prognose dynamische, zusammenhängende Pakete auf einem Experiment-Branch erproben.
   Änderungen glätten und begrenzen. Bereits vergebene Bereiche beibehalten.
   Reststücke, Abbruch, Wiederaufnahme und Prüfgrenzen absichern.
3. Workerzahl separat bei konstantem Auftrag und Paketgröße variieren.
   Einzelworker, Kernzahl und Überbelegung vergleichen. Kleinste Workerzahl
   nahe dem besten Durchsatz bevorzugen. Vorbereitung und Filterkosten
   getrennt betrachten.

4. Prüfen, ob Paketzeiten abgeschlossener Läufe die nächste Abstimmung
   bei vergleichbarer Kantenlage verbessern. [CA]

### GUI

- [Entwurf „Dimensionen“](Entwuerfe/Dimensionen.md) für Einzelvolumen und
  Gesamtvolumen der Funde anhand vertrauter Vergleichsobjekte erproben. [VI]
- Filterstatistik grafisch darstellen.
- Für eine Klassifikation der Raumdiagonale eine exakte Prüfung ergänzen.
  Die angezeigte Näherung genügt dafür nicht.

#### Paketzeiten der Sitzungskalibrierung auf dem Mac prüfen [CA]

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

### CLI und Ausgabe

- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen. GUI und
  CLI sammeln derzeit sämtliche Ziegel im Speicher. Die öffentliche
  Bereichsfolge allein beseitigt diese Speichergrenze nicht.

### Core und Performance

- Falls `os_unfair_lock is corrupt` bei parallelem Testlauf und Build des
  Performance-Targets erneut auftritt, die Sperren in `EulerCore.Progress`
  und `AddOns.FilterCounter` prüfen. [CA]
- In Instruments die Intervalle `prepare` und `range` unter Points of Interest
  prüfen. Bei „log archive is corrupt or incomplete“ zuerst Leserechte
  für `/var/db/diagnostics` und Vollständigkeit der Aufzeichnung klären.
- Prüfen, ob sich das schnellere [Laufzeitniveau von Euklid SidePairs](Experimente/EuclidSidePairsLaufzeitniveaus/README.md)
  über die Registerbelegung der Skalierschleife reproduzieren lässt.

#### Fortschritt auf Anforderung erproben [VI]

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

### Daten und Speicherung

- Lücken der bestätigten Abdeckung je Reihe in der GUI sichtbar machen.
- Bei Fortsetzungen ein Raster ab der Untergrenze der Auswahl erproben.
  Klären, wie Reststücke bei geänderter Bereichsgröße eingeordnet werden,
  ohne gespeicherte Prüfgrenzen zu verschieben. [VI]
- Große Such- und Prüfbereiche im Dauerlauf testen, einschließlich
  Wiederanlauf nach Stromausfall. Eine unabhängig geprüfte Testreferenz aufbauen.
- Ablage primitiver Tripel und Ableitung skalierter Ziegel untersuchen.
  `bricks` bleibt primitiven Ziegeln vorbehalten.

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

## Zurückgestellt

- Lokale Kalibrierwerte erst bei nachgewiesenem Nutzen über Sitzungen hinweg
  speichern. Hardware, Build, Suchweg, Optionen, Add-ons, Priorität und
  Kantenlage unterscheiden.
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
