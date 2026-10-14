# Changelog

Alle wesentlichen Änderungen an EulerZiegel werden in dieser Datei festgehalten.

## [0.1.0] - 2026-10-13

### Added

- Öffentliche API des Moduls `EulerZiegelCore` mit `Triplet`, `Brick`,
  `EuclidParameters`, `EuclidTripletGenerator`, mathematischen Hilfsfunktionen
  und `EulerCore` als Fassade.
- Zwei unabhängige Suchverfahren:
  - `EuclidBrickScanner` erzeugt und kombiniert primitive sowie skalierte Tripel.
  - `BruteForceBrickScanner` prüft kanonische Kombinationen `a > b > c`
    direkt und überlaufgeprüft.
- Gemeinsame Strategie-API über `BrickSearchStrategy` mit `.euclid` und
  `.bruteForce(parity:)`.
- Brute-Force-Paritätsstrategien `.none` als vollständige Referenz und
  `.oddStride` als ergebnisgleiche Optimierung.
- Swift-Testing-Suite für Hilfsfunktionen, Tripel, Brick-Normalisierung,
  Strategiedelegation und bekannte Euler-Ziegel.
- Minimale SwiftUI-App mit Scan/Stop sowie eine eigenständige CLI.
- CLI-Optionen für Bereich, Suchstrategie und Parität sowie Laufzeitmessung mit
  `ContinuousClock`.
- CLI zeigt standardmäßig drei Beispielziegel und mit `--all` die vollständige Ergebnisliste.
- Forschungsunterlagen zum Perfect-Cuboid-Problem einschließlich einer
  abschnittsweisen deutschen Erläuterung von Robert D. Matsons Suchbericht.

### Changed

- Projektordner von `EulerZiegelNeu` in `EulerZiegel` umbenannt und den
  Workspace auf das aktive Projekt, die Playgrounds und Forschungsunterlagen
  bereinigt; `EulerZiegelAlt` bleibt als eigenständiges historisches Projekt
  außerhalb des Workspaces erhalten.
- Einheitlicher Suchvertrag: `from...to` begrenzt bei beiden Verfahren alle
  drei Kanten.
- Core-API und öffentliche Typen mit DocC-Kommentaren dokumentiert.
- Brute-Force-Hotpath speichert Kantenquadrate pro Schleifenebene zwischen.
- Projekt auf vier klar getrennte Targets ausgerichtet:
  `EulerZiegelCore`, `EulerZiegelCoreTests`, `EulerZiegelCLI` und
  `EulerZiegelApp`.
- Drei gemeinsame Schemes eingerichtet und alle Targets auf Swift 6 mit
  vollständiger Concurrency-Prüfung vereinheitlicht.
- Build-Einstellungen direkt in Xcode sichtbar gemacht; die kurzen internen
  Pfade `Sources/Core` und `CoreTests` bleiben erhalten.
- CLI-Runtime-Suchpfad auf `@executable_path` gesetzt, sodass das Release-Binary
  das danebenliegende Core-Framework außerhalb Xcodes findet.
- Alle vier Targets verwenden einheitlich die Marketing-Version `0.1.0` und
  die Buildnummer `1`.

### Removed

- `swift-argument-parser` und die zugehörige Paketabhängigkeit.
- Alte Demo-, Export- und Combine-Logik sowie redundante Core-,
  Kompatibilitäts- und Platzhalterdateien.
- Externe `.xcconfig`-Ebene unter `Extras/Config`.
- Veraltete Targets, Schemes und Test-Host-Verknüpfungen.

### Validation

- Historisches Projekt `EulerZiegelAlt` vor der Trennung vom Workspace mit den
  Debug-Schemes für GUI, CLI und Benchmark erfolgreich gebaut.
- Core, CLI und App erfolgreich in Debug und Release gebaut; die App zusätzlich
  praktisch gestartet und bedient.
- 21 Tests bestanden.
- Euklid- und Brute-Force-Suche liefern für `1...1000` dieselben 10 Euler-Ziegel;
  `.none` und `.oddStride` sind ergebnisgleich.
- Median aus fünf Release-Läufen bei 5.000: ca. 121,8 ms für Euklid,
  38,3 ms für Odd-Stride und 48,0 ms für Brute Force ohne Paritätsoptimierung.
