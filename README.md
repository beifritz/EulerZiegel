# EulerZiegel

Ein freies Forschungs‑ und Hobbyprojekt rund um Mathematik und Swift. Im Mittelpunkt stehen Neugier, Experimente und das saubere Umsetzen von Ideen – ohne Produktdruck.

## Warum dieses Projekt?

Ich verbinde meine Freude an Mathematik und Programmierung mit dem Entdecken. Ziel ist eine kompakte Swift‑Implementierung, die das Rechnen und Visualisieren von Euler‑Ziegeln (auf Basis pythagoräischer Tripel) ermöglicht – als Spielwiese für Ansätze, Performance und Tooling (Xcode, Swift, KI).

## Überblick

- Start über die Kommandozeile; eine einfache SwiftUI‑Ansicht folgt später.
- Trennung von Berechnung, Datenmodell und Darstellung.
- Iteratives Vorgehen: erst lauffähig, dann gezielt optimieren.

Geplante/aktuelle Bausteine:
- `EulerZiegel.swift` – Numerik & Logik
- `TripletIterator.swift` – Generator/Iterator für Tripel
- `Brick.swift` – Datenmodell (Ziegel)
- `ContentView.swift` – SwiftUI‑Ansicht (GUI)
- `EulerZiegelCLI.swift` – Einstiegspunkt (CLI)
- `CLIOptions.swift` – ArgumentParser für CLI‑Flags
- `AppController-CLI.swift` – CLI‑Steuerung (Parsing, Ausführung, Ausgabe)

## Ziele

- Zunächst: Suche bis ca. 10.000 (schnell und nachvollziehbar).
- Später: sehr große Suchräume, Methoden vergleichen.
- Brute Force vs. optimierte Verfahren (primitive Tripel, Skalierung, Filter).

## Methoden (Kurzfassung)

1) Brute Force  
   Erzeugt alle relevanten Tripel/Dreikreise bis zur Grenze. Einfach, aber rechenintensiv.

2) Optimiert  
   Primitive Tripel identifizieren (z. B. über m–n / i–j), skalieren und kombinieren.  
   Speicherung/Lookup in `Array`/`Set` (später ggf. Core Data).

3) Offen für Alternativen  
   Weitere mathematische Ansätze sind willkommen. Ideen/Links gern als „Research“-Issue.

## Nutzung

- CLI ist der aktuelle Fokus (schnell testbar, skriptbar).
- GUI dient später der Visualisierung (SwiftUI).

## Grundlagen

- Lernprojekt ohne Zeitdruck; Fokus auf Mathe, Swift, Xcode und sauberes Arbeiten mit Git.
- Prinzipien: keine Redundanzen, passende Datenstrukturen, Laufzeit im Blick, schrittweise Optimierung.
- Lernpfade: Swift (Protocols, `class` vs. `struct`, Collections), Start mit CLI, später SwiftUI‑GUI.
- Arbeitsablauf: Entscheidungen im Decision Log ([ProjectNotes.md](ProjectNotes.md)), To‑Dos in [ISSUES.md](ISSUES.md) (P0/P1/…), Details in `./docs/`.
- Qualität: kleine, nachvollziehbare Commits; Branch‑Strategie für Features/Experimente.

## Dokumentation

- [Assistant‑Guide](docs/Assistant-Guide.md)
- [Meilensteine / Roadmap](docs/MILESTONES.md)
- [Issues‑Leitfaden](docs/ISSUES.md)

## Hinweise zur Zusammenarbeit

Für einheitliche Kommunikation in Code, Doku und Commits nutzen wir ein Kürzel‑System.  
Die Legende dazu findet sich in [Kürzel](docs/KURZEL.md).

## Projektziele

- Mathematisches Interesse: Arbeit mit pythagoräischen Tripeln und dem Euler‑Ziegel.  
- Lernen von Softwareentwicklung & Projektmanagement mit Swift/Xcode.  
- Sauberer Umgang mit Dokumentation (Markdown), Git und Versionierung.  
- Experimentelles Forschungsprojekt – Fokus auf den Lernprozess, nicht auf ein Produkt.

Ausführliche Erläuterungen siehe [Goals](docs/GOALS.md).
