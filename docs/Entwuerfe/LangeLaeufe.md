# Lange Läufe – Task-Priorität und CPU-Zeit [VI]

Entwurf. Die Einplanung steht in den [Projektnotizen](../ProjectNotes.md).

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
