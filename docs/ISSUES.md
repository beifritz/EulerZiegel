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
- Beim Benchmark output anzeigen ob das build release oder debug war
- Datei MILESTONES mit Inhalt betanken, vorher erst einen Plan schmieden
- Unit Tests, erstmal 2-3 Stück 
- XCTest + Swift Testing

