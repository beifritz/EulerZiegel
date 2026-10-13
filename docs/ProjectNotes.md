# ProjectNotes

## Vorgaben

- Aufgaben von oben nach unten und in kleinen Schritten bearbeiten.
- Immer auf Deutsch und knapp antworten.
- Vor Änderungen README und verlinkte Projektdokumentation beachten.
- Aktive Core-Quellen liegen ausschließlich unter `Sources/Core/CoreAPI` und `Sources/Core/CoreImpl`.
- Nach jedem Schritt bauen oder testen.
- Erledigte Arbeiten und Entscheidungen stehen in `CHANGELOG.md`.

## Nächste Schritte

### 1. Ausstehende Laufvalidierung

Ziel: Die bereits implementierten Targets außerhalb des normalen Debug-Builds prüfen.

- Core und Targets explizit als Release bauen; keine Warnungen.
- CLI mit kleinem Bereich ausführen, zum Beispiel `--start 1 --end 300`.
- GUI starten, Scan auslösen und Ergebnisanzeige prüfen.

### 2. Doc-Kommentare

Ziel: Öffentliche Core-API einheitlich dokumentieren.

- Öffentliche Typen und Funktionen in `Triplet`, `Brick`, `EuclidParameters`, `EuclidTripletGenerator`, `EulerCore` und `MathHelpers` prüfen.
- Kurz dokumentieren: Überblick, Parameter, Rückgabewert und Preconditions.

### 3. Tests

Ziel: Schnelle Basisabsicherung mit Swift Testing im vorhandenen Target `CoreTests`.

- Platzhalter in `CoreTests/CoreTests.swift` ersetzen.
- `gcd`, `residueGate` und `isSquare` mit mehreren Fällen testen.
- Erste primitive Tripel des `EuclidTripletGenerator` prüfen.
- Skalierung über `EuclidParameters.triplet(scale:)` prüfen.
- Kanonische Sortierung von `Brick` prüfen.
- Bekannten Euler-Brick `(44, 117, 240)` über den Scan absichern.
- Gesamten Testplan ausführen.

### 4. Performance-Check

Ziel: Keine groben Ausreißer im Hotpath.

- Release-Build mit kleinem, deterministischem Bereich messen.
- Allokationen und Laufzeit von `BrickScanner` prüfen.
- Erst nach Messung über `@inlinable` oder weitere Optimierungen entscheiden.

### 5. Optionale CLI-Metriken

Ziel: Einfache, nachvollziehbare Laufstatistik.

- Dauer mit `ContinuousClock` messen.
- Bereich, Tripelanzahl, Brick-Anzahl und Dauer ausgeben.
