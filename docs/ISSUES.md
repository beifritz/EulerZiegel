# Projekt-Issues (kurz)

Hinweis: Die priorisierte Liste wurde nach docs/ISSUES.md verschoben und dort gepflegt.

## Erledigt

- [x] CLI/GUI getrennt (keine `CLI_APP`-Umschaltung mehr)
- [x] Argumente mit ArgumentParser (`CLIOptions.swift`), `AppController-CLI.swift` nutzt `Config`
- [x] CLI Entry via `EulerZiegel/CLI/EulerZiegelCLI.swift` (@main), `main.swift` neutral

## Offen (v0.1)

- [ ] [P0] Alte README-Varianten final entfernen/migrieren; Commit + Push durchführen (Root-README bleibt, Detailinhalte nach ./docs/; Links prüfen).
  - [ ] Inhalte aus alten READMEs nach ./docs/ verschoben
  - [ ] Links/Verweise in README.md auf ./docs/ aktualisiert
  - [ ] Verwaiste/alte README-Dateien entfernt
  - [ ] Build/Tests lokal erfolgreich
  - [ ] Commit & Push durchgeführt
- [ ] Validierung bis 10.000 dokumentieren (README): Laufzeit, Count, kurze Beispielausgabe
- [ ] Kleines deterministisches E2E-Beispiel (Limit wählen, erwartete Anzahl, Test)
- [ ] Verbose-Logging granularisieren (`--vv`), optional Ausgabe in Datei
- [ ] README konsolidieren: Root-README als kanonische Quelle belassen; Inhalte aus README-docs.md und README-swift-argument-parser.md in ./docs/ überführen.
- [ ] In ./README.md Abschnitt „Dokumentation“ ergänzen und auf ./docs/Assistant-Guide.md sowie ./docs/Swift-Argument-Parser.md verlinken.
- [ ] [P1] GitHub-Meilensteine v0.1–v0.4 gemäß docs/MILESTONES.md anlegen.
- [ ] [P1] Issue „CLI-MVP: Brute-Force bis 10.000“ erstellen (Milestone v0.1).
- [ ] [P1] Issue „Primitive Tripel: m–n/i–j-Generator“ erstellen (Milestone v0.2).
- [ ] [P1] Issue „Benchmark: Array vs. Set Lookup“ erstellen (Milestone v0.2).

## Offen (Backlog, P?)

- [ ] [P?] Benchmark-Ausgabe: Build-Konfiguration (Release/Debug) kenntlich machen.
- [ ] [P?] Datei „MILESTONES“ befüllen; vorher klaren Plan erstellen (hohe Priorität).
- [ ] [P?] Unit-Tests hinzufügen (zunächst 2–3) mit XCTest bzw. Swift Testing; vorhandene Tests: „EulerZiegelTests“ und „EulerZiegelUITests“ berücksichtigen.
- [ ] [P?] Konzept „Scalare“ evaluieren: Eignung als Basistyp/Vererbung für „Triplet“ und „Bricks“ prüfen.
- [ ] [P?] GCD-Einsatz (Grand Central Dispatch) optimal integrieren.
- [ ] [P?] Extensions strukturieren und konsolidieren.
- [ ] [P?] Mechanismus für globale Einstellungen definieren und integrieren.
- [ ] [P?] Allgemeine Xcode-Projekteinstellungen prüfen und setzen.
- [ ] [P?] Source Control: Commit-Messages automatisiert erzeugen lassen bzw. temporär durch KI-Datei befüllen.
- [ ] [P?] Datei „Block“ auf Notwendigkeit prüfen; voraussichtlich entfernbar.
- [ ] [P?] Datenhaltung und Performance klären (RAM-Verbrauch, CPU-Last).
- [ ] [P?] Git-Push-Probleme analysieren und beheben (Synology-Serverrechte/Admin/User oder GitShell-Einschränkungen).
- [ ] [P?] Zweck und Notwendigkeit von „EulerZiegel.swift“ überprüfen.
- [ ] [P?] Einsatzbereich von „Blocks“ präzisieren (nur für Brick-Ermittlung? Keine große Datenstruktur für alle Dreiecke nötig).
- [ ] [P?] GUI-Strategie festlegen: reine Code-Erstellung vs. Interface Builder.
- [ ] [P?] Zwischenspeicherung berechneter Werte implementieren (UserDefaults oder Core Data).
- [ ] [P?] Workload-Verteilung über Threads/Queues verbessern.
- [ ] [P?] Langläufer-Architektur entwerfen (Programm unbegrenzt lauffähig; Grenzen durch Bricks-Anzahl). Umfassende Überarbeitung erforderlich.
- [ ] [P?] Lokalisierung für Deutsch und Englisch implementieren.
- [ ] [P?] App-Icons erstellen.
- [ ] [P?] Konsistente Namenskonventionen für Ordner, Dateien, Typen und Variablen festlegen und anwenden.
- [ ] [P?] C-Quelltexte (Quake-Engine) auf Verwendbarkeit prüfen.
- [ ] [P?] Programmversion in Xcode-Einstellungen oder als plist persistent speichern.
- [ ] [P?] Profiling durchführen und Rechenzeitverteilung analysieren.
- [ ] [P?] Einsatz von Swift-Protokollen vertiefen und gezielt anwenden.
- [ ] [P?] Klassen vs. Strukturen anhand von Laufzeit- und Speicherprofil bewerten und entscheiden.
- [ ] [P?] GPU-Rechenleistung evaluieren und ggf. nutzen.

Hinweis: Priorisierung (P0/P1/P2) wird später festgelegt; aktuell P? als Platzhalter. Verweise: README.md, ProjectNotes.md, BENCHMARKS.md, ./mixes/Chatverlauf.txt.

## Vorschlag: Benchmark-Helfer (P?)

Einfacher Benchmark-Utility (Swift) zur Messung von Laufzeit und optional Speicher, bevorzugt DEBUG-only. Integration als kleine Helferfunktionen.

- [ ] [P?] Utility anlegen (z. B. `Benchmark.swift`) mit ContinuousClock/measure.
- [ ] [P?] Beispiel: Messung für Triplet-/Block-/Brick-Berechnungen.
- [ ] [P?] Ausgabeformat an Benchmark-Kopf (BENCHMARKS.md) anlehnen.
- [ ] [P?] Optional: Schalter/Flags für Iterationen/Warmup.

