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
- Brick-Anzahl für `1...1000` fachlich prüfen: aktuell 27 Treffer, erwartet werden ungefähr 10; insbesondere skalierte oder nicht primitive Varianten untersuchen.

### 2. Performance-Check

Ziel: Keine groben Ausreißer im Hotpath.

- Release-Build mit kleinem, deterministischem Bereich messen.
- Allokationen und Laufzeit von `BrickScanner` prüfen.
- Erst nach Messung über `@inlinable` oder weitere Optimierungen entscheiden.

### 3. Optionale CLI-Metriken

Ziel: Einfache, nachvollziehbare Laufstatistik.

- Dauer mit `ContinuousClock` messen.
- Bereich, Tripelanzahl, Brick-Anzahl und Dauer ausgeben.
