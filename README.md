# EulerZiegel

Kompakte, experimentelle Implementierung zur Berechnung und Visualisierung von Euler-Ziegeln (auf Basis eulerscher Tripel) in Swift. Ziel ist nicht die perfekte Lösung, sondern das Erkunden von Ansätzen, Performance und Tooling (Xcode, Swift, KI).

## Überblick
- CLI-first, optionale GUI in SwiftUI
- Modular: Berechnung | Datenmodell | Darstellung
- Iterativ: schneller erster Entwurf, danach gezielte Optimierungen

Kernkomponenten (geplant/aktuell):
- `EulerZiegel.swift`: Numerik & Logik
- `TripletIterator.swift`: Generator/Iterator für Tripel
- `Brick.swift`: Datenmodell (Ziegel)
- `ContentView.swift`: SwiftUI-Ansicht (GUI)
- `EulerZiegelCLI.swift`: Einstiegspunkt (CLI)
- `CLIOptions.swift`: ArgumentParser für CLI-Flags
- `AppController-CLI.swift`: CLI-Steuerung (Parsing, Ausführung, Ausgabe)

## Ziele
- Erste Suche bis max. 10.000 (schnell, nachvollziehbar)
- Später: sehr große Suchräume, Performance-Vergleich von Methoden
- Vergleich: Brute Force vs. optimierte Verfahren (primitive Tripel, Skalierung, Filter)

## Methoden (kurz)
1) Brute Force
- Erzeugt alle relevanten Tripel/Dreikreise bis Grenze
- Einfach, aber rechenintensiv

2) Optimiert
- Primitive Tripel identifizieren (z. B. mit m–n, i–j)
- Skalieren, kombinieren, passende Dreikreise finden
- Speicherung/Lookup in `Array`/`Set` (später Core Data möglich)

3) Offen für Alternativen
- Weitere mathematische Ansätze willkommen
- Literatur/Links/Ideen bitte als „Research“-Issue anlegen

## Nutzung (früh)
- CLI: Fokus der Entwicklung (schnell testbar, skriptbar)
- GUI: spätere, ansprechende Visualisierung (SwiftUI)

Für Laufzeitmessungen und Vergleichswerte siehe BENCHMARKS.md.

## Schnellstart

- CLI
  1. In Xcode das Scheme „EulerZiegel-cli“ wählen.
  2. Unter Run > Arguments gewünschte Flags setzen, z. B. nur Anzahl:

Weitere Messwerte siehe BENCHMARKS.md.

## Grundlagen (Kurzfassung)
- Ziel: Lernprojekt ohne Zeitdruck, keine produktive Abhängigkeit. Fokus: Mathe, Swift, Xcode, sauberes Committen, Git-Branches.
- Code-Prinzipien: Keine Redundanzen, passende Datenstrukturen (Array/Set/Dict), Laufzeit im Blick, schrittweise Optimierung.
- Lernpfade: Swift (Protocols, class vs. struct, Collections), Start mit CLI, später SwiftUI-GUI; Dokumentation im Code.
- Arbeitsablauf: Entscheidungen im Decision Log (ProjectNotes.md), To-Dos in ISSUES.md (P0/P1/…), Detaildokus in ./docs/.
- Qualität: Kleine, nachvollziehbare Commits; Branch-Strategie für Features/Experimente.

## Dokumentation

Die Root-README ist kanonisch; Detaildokumentation liegt unter ./docs/.

- ➡️ Assistant-Guide: [./docs/Assistant-Guide.md](./docs/Assistant-Guide.md)
- ➡️ Swift Argument Parser: [./docs/Swift-Argument-Parser.md](./docs/Swift-Argument-Parser.md)
- ➡️ Meilensteine/Roadmap: [./docs/MILESTONES.md](./docs/MILESTONES.md)
- ➡️ Issues-Leitfaden: [./docs/ISSUES.md](./docs/ISSUES.md)


---

## Hinweise zur Zusammenarbeit

Zur einheitlichen Kommunikation in Code, Dokumentation und Commit-Messages nutzen wir ein Kürzel-System.  
Die Legende dazu findet sich in [docs/KURZEL.md](docs/KURZEL.md).

## Projektziele

- Mathematisches Interesse: Arbeit mit pythagoräischen Tripeln und dem Euler-Ziegel.  
- Lernen von Softwareentwicklung & Projektmanagement mit Swift/Xcode.  
- Sauberer Umgang mit Dokumentation (Markdown), Git und Versionierung.  
- Experimentelles Forschungsprojekt – Fokus auf Lernprozess, nicht auf Produkt.  

➡️ Ausführliche Erläuterungen siehe [docs/GOALS.md](docs/GOALS.md).
