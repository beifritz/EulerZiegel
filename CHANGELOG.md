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
- Öffentliche Core-Typen, Eigenschaften und Funktionen einheitlich mit DocC-Kommentaren dokumentiert.
- Unabhängige direkte Brute-Force-Suche ergänzt:
  - kanonische Dreifachschleife ohne Duplikate,
  - umschaltbare Paritätsstrategie `.none`/`.oddStride`,
  - Paritätsoptimierung über Startwerte und Schrittweiten statt nachträgliches Filtern,
  - überlaufgeprüfte Quadratsummen und exakte `isSquare`-Prüfung.
- Tripel-basierten `BrickScanner` zur klaren Abgrenzung in `EuclidBrickScanner` umbenannt und beide Suchverfahren in eigene Implementierungsdateien getrennt.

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
- Vier klar getrennte Targets und drei gemeinsame Schemes eingerichtet: `Core`, `CoreTests`, `EulerZiegelCLI` und `EulerZiegelApp`.
- Scheme-Zuordnungen bereinigt; `CoreTests` läuft zentral im `Core`-Scheme und optional im App-Scheme.
- Veralteten Scheme-Verweis auf das entfernte Target `EulerZiegelTests` gelöscht.
- Externe `.xcconfig`-Ebene unter `Extras/Config` entfernt und die relevanten Einstellungen sichtbar in die Xcode-Targets übernommen.
- Alle Targets auf Swift 6 und vollständige Concurrency-Prüfung vereinheitlicht.
- Framework-Target, Test-Target und Scheme einheitlich in `EulerZiegelCore`, `EulerZiegelCoreTests` und `EulerZiegelCore` umbenannt.
- Swift-Imports auf das neue Modul `EulerZiegelCore` umgestellt; die kurzen internen Quellpfade `Sources/Core` und `CoreTests` bewusst beibehalten.

### Tests

- Den Platzhalter im Target `CoreTests` durch Swift-Testing-Suites ersetzt.
- `gcd`, `residueGate`, `isSquare`, Euklid-Parameter, Generatorreihenfolge, Brick-Normalisierung und den bekannten Euler-Ziegel `(44, 117, 240)` abgedeckt.
- `CoreTests` vom unnötigen GUI-`TEST_HOST` entkoppelt.
- 16 Testfälle erfolgreich ausgeführt.
- Brute-Force-Referenz und Gleichheit beider Paritätsstrategien abgesichert; für `1...1000` werden exakt 10 Euler-Ziegel bestätigt. Insgesamt bestehen 19 Tests.

### Validierung

- Der jeweils aktive Xcode-Build wurde nach den Änderungen wiederholt erfolgreich ausgeführt.
- Live-Diagnosen der geänderten Swift-Dateien waren fehlerfrei.
- Alle drei Schemes (`Core`, `EulerZiegelCLI`, `EulerZiegelApp`) nach Entfernung der `.xcconfig`-Dateien erfolgreich gebaut.
- CLI praktisch mit `1...1000` ausgeführt: 5.805 Tripel und 27 Euler-Bricks; die unerwartet hohe Brick-Anzahl ist zur späteren fachlichen Prüfung vorgemerkt.
- App gestartet und Scan-Bedienung erfolgreich geprüft.
- Noch offen:
  - expliziter Release-Build,
  - fachliche Prüfung der Brick-Anzahl für `1...1000`.
