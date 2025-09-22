# Projekt-Issues (kurz)

## Erledigt

- [x] CLI/GUI getrennt (keine `CLI_APP`-Umschaltung mehr)
- [x] Argumente mit ArgumentParser (`CLIOptions.swift`), `AppController-CLI.swift` nutzt `Config`
- [x] CLI Entry via `EulerZiegel/CLI/EulerZiegelCLI.swift` (@main), `main.swift` neutral

## Offen (v0.1)

- [ ] Validierung bis 10.000 dokumentieren (README): Laufzeit, Count, kurze Beispielausgabe
- [ ] Kleines deterministisches E2E-Beispiel (Limit wählen, erwartete Anzahl, Test)
- [ ] Verbose-Logging granularisieren (`--vv`), optional Ausgabe in Datei

## Neu 

- Beim Benchmark-Ausgabe anzeigen, ob das Build Release oder Debug war.
- Datei MILESTONES mit Inhalt füllen, vorher einen Plan erstellen, sehr wichtig!
- Unit Tests, zunächst 2-3 Stück (XCTest, Swift Testing)
  - Es gibt bereits einige Tests: EulerZiegelTests + EulerZiegelUITests
- Über Scalare (leere Datei ist vorhanden) nachdenken, ob man dies durch Vererbung für Triplet und Bricks verwenden kann.
- GDC: Wie bindet man so etwas optimal im Projekt ein?
- Extensions besser organisieren.
- Globale Einstellungen: Wie bindet man so etwas ein?
- Allgemeine Projectsettings von Xcode prüfen/setzen.
- Source Control: Commit-Texte mit erstellen lassen oder eine Datei dazu von der KI temporär befüllen lassen.
- Datei Block kann wahrscheinlich entfernt werden.
- Datenverwaltung klären, RAM-Verbrauch und CPU-Leistung.
- Git-Push-Problem lösen, liegt es am Git-Server von Synology (Admin-, Userrechte) oder steht dem User nur die GitShell zur Verfügung?
- Überprüfung der Notwendigkeit der Datei EulerZiegel.swift und ihres Zwecks.
- Die Blocks werden nur für eine Methode zur Ermittlung der Bricks benötigt, da bei der Berechnung aller Dreiecke keine große, schnelle Datenbank (Array/Set) erforderlich ist.
- GUI-Entwicklung: Nur über Codezeilen oder auch per Interface Builder von Xcode, sehr wichtig für die Zukunft.
- Zwischenspeicherung bereits berechneter Werte (UserDefaults oder CoreData).
- Lastverteilung über Threads.
- Das Programm sollte so konzipiert werden, dass es unbegrenzt laufen kann. Es gibt jedoch eine Begrenzung durch die Anzahl der verfügbaren Bricks.
  - Um dies zu ermöglichen, müsste die gesamte Codebasis überarbeitet werden.
- Implementierung der Sprachen Deutsch und Englisch.
- Erstellung von App-Icons.
- Namensgebung von Ordnern, Dateien, Klassen, Strukturen und Variablen vereinheitlichen.
- C-Dateien prüfen, ob eine Verwendung möglich ist. Die Dateien stammen aus der Quake-Grafik-Engine.
- Speichern Sie die Programmversion in den Xcode-Einstellungen oder als plist-Datei.
- Führen Sie Profileranalysen durch, um die Verteilung der Rechenzeit zu untersuchen.
- Eignen Sie sich die Verwendung von Swift-Protokollen an.
- Entscheiden Sie anhand von Laufzeit und Speicherbedarf, ob Sie class oder struct verwenden.
- Ziehen Sie in Zukunft die Nutzung der GPU-Rechenleistung in Betracht.
