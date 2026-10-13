# Changelog

Alle wesentlichen Änderungen an EulerZiegel werden in dieser Datei festgehalten.

## 2026-10-13

### Core

- Öffentliche Core-API unter `Sources/Core/CoreAPI` konsolidiert:
  - `Triplet` mit Katheten, Hypotenuse, `high`/`low` und öffentlicher Initialisierung.
  - `Brick` mit kanonischer, absteigender Kantenreihenfolge.
  - `MathHelpers` mit `gcd`, `residueGate` und `isSquare`.
  - `EulerCore` als öffentliche Fassade für Tripel-Erzeugung und Scans.
- `EuclidParameters` in `EuclidTripletGenerator` integriert:
  - zentrale Primitive-Bedingung,
  - zentrale Euklid-Formel,
  - optionale Skalierung.
- Rekursives Überspringen ungültiger Parameter im Generator durch eine Schleife ersetzt.
- `BrickScanner` implementiert:
  - primitive und skalierte Tripel,
  - Gruppierung nach gemeinsamer Kathete,
  - Prüfung aller drei paarweise pythagoräischen Kanten,
  - Duplikatelimination mit `Set<Brick>`,
  - deterministische Sortierung.
- Veraltete Kompatibilitäts-APIs entfernt:
  - `gcd_variadic`/`gcd_varadic`,
  - `plusMinus`/±,
  - Edge-Shims,
  - `xTriplet`/`xBrick`.
- Alten Core vollständig geprüft. Skalierungs- und Schnittmengenidee übernommen; 13 redundante Dateien direkt unter `Sources/Core` gelöscht.
- Unbenutzten experimentellen `TripletIterator` und provisorischen `Edge`-Alias gelöscht.
- Automatisch erzeugten, leeren Projektordner `Core` samt DocC-Platzhalter entfernt.

### CLI

- CLI auf die neue `Core`-API umgestellt.
- Einfaches Parsing für `--start` und `--end`.
- Ausgabe von Tripelanzahl, Euler-Brick-Anzahl und bis zu drei Beispielen.
- `swift-argument-parser` aus dem Code entfernt; Paketabhängigkeit anschließend manuell aus Xcode entfernt.
- Leeres `main.swift` gelöscht.
- `AppController` semantisch in `CLIController` umbenannt.

### GUI

- Alte Demo-, Export- und Combine-Logik entfernt.
- Minimale SwiftUI-Oberfläche mit Scan/Stop und Ergebnisanzahl erstellt.
- Auf `@Observable` und einen `@MainActor`-isolierten `ScanViewModel` umgestellt.
- GUI verwendet ausschließlich `EulerCore`.
- Namen vereinheitlicht:
  - `EulerZiegelApp`,
  - `ScanView`,
  - `ScanViewModel`,
  - Ordner `Sources/GUI/EulerZiegelApp`.
- CLI- und GUI-Einstieg mit `EULER_CLI` bzw. `EULER_GUI` eindeutig targetgebunden.

### Struktur und Dokumentation

- Aktive Struktur auf `Sources/CLI`, `Sources/Core` und `Sources/GUI` reduziert.
- Core-Unterteilung `CoreAPI`/`CoreImpl` bewusst beibehalten.
- README-Verweise auf Assistant-Guide, Glossar und ProjectNotes klickbar gemacht.
- `ProjectNotes.md` auf offene Aufgaben reduziert.

### Validierung

- Der jeweils aktive Xcode-Build wurde nach den Änderungen wiederholt erfolgreich ausgeführt.
- Live-Diagnosen der geänderten Swift-Dateien waren fehlerfrei.
- Noch offen:
  - expliziter Release-Build,
  - eigenständiger CLI-Probelauf,
  - Start und Bedienprüfung der GUI.
