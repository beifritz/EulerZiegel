# Glossar (EulerZiegel)

Single Source of Truth für Begriffe & Namen. Änderungen an Terminologie erfolgen ausschließlich hier. Kurz, präzise, deutsch.

- Hotpath: Kritischer Codepfad mit größtem Zeitanteil. Mit Instruments finden, zuerst optimieren.
- Integer-Sqrt: `integerSquareRoot` korrigiert eine Gleitkommaschätzung per Integer-Division in beide Richtungen; `integralDiagonal` prüft anschließend exakt auf ein Quadrat.
- Kanonische Form: Eindeutige Ordnung, z. B. `A > B > C` für `Brick`. Verhindert Duplikate, vereinfacht Hashing.
- Deterministische Reduktion: Parallele Teilergebnisse in fester Reihenfolge zusammenführen → reproduzierbare Läufe.
- Overflow-Sicherheit: Zwischenwerte (z. B. `b*b + c*c`) dürfen Typ nicht überlaufen; bei Bedarf lokal `UInt128`.
- Leg-Sharing: Brick-Konstruktion mit geteilter Kathete `a` aus zwei pythagoräischen Tripeln; Suche via fixem `a`.
- Euclid-Tripel: Primitive Tripel aus `m>n`, `gcd(m,n)=1`, unterschiedliche Parität: `a=m²−n²`, `b=2mn`, `h=m²+n²`.
- Golden-Run: Referenzlauf (z. B. `a ≤ 10_000`) mit bekannter Trefferzahl/Beispielen für Regressionstests.
- ns/op: Nanosekunden pro Operation. Mikrometrik für Hotpath-Optimierungen.
- mn: Euclid-Parametrisierung (m>n≥1, gcd=1, (m−n) ungerade); optional Skalierung `k`.
- ij: Generischer 2D-Indexraum (i>j, j≥0; TriangularIndex); explorativ/didaktisch, nicht im Core-Hotpath.
- Filter-Vertrag: Optionale Paritäts- und Residuenfilter prüfen notwendige Bedingungen; die anschließende Quadratprüfung ist exakt.
- LegPair: Internes kanonisches Kathetenpaar (`high`, `low`); eine Hypotenuse wird nicht gespeichert.
- EuclidLegPairGenerator: Interner gemeinsamer Generator primitiver Kathetenpaare für beide Euklid-Wege; Skalierung erfolgt in den Suchverfahren.
- EuclidParameters: Interner Werttyp für Euclid-Parameter (`m>n≥1`).
- MNIndexIterator: Iterator, der einen linearen Index deterministisch auf `(m,n)` im Dreiecksbereich abbildet.
- TriangularIndexExperimental: Exploratives Traversal im oberen Dreieck (i>j); nicht im Core/Hotpath.

- Algorithmus: `euclid` oder `brute-force`; unabhängig vom Ausführungsmodus.
- Ausführungsmodus: `direct` verwendet die ursprüngliche Referenz, `side-pairs` eine Seitentabelle mit integrierter Ziegelprüfung. Standard ist Euklid/SidePairs.
- SidePair-Erzeugung: Euklid erzeugt Paare über m/n, Brute Force prüft Kathetenpaare direkt. Beide prüfen beim Eintragen eines Paars die dritte Fläche.
- Bereichsverarbeitung: Gemeinsamer Ablauf für disjunkte Bereiche größter Kanten. Kleinere Partner beachten die globalen Grenzen; alle vier Suchwege unterstützen mehrere Worker und Bereichsgrößen.
- Paritätsfilter (`parity`): Vermeidet zwei ungerade Kanten. Direkte Brute Force verwendet dafür Paritätsschritte (früher `odd-stride`), SidePairs und Euklid/Direkt überspringen solche Kathetenpaare.
- Residuenfilter (`residues`): Optionaler Modulo-16-Vorfilter in allen vier Suchwegen. Unabhängig von `parity` kombinierbar; bei Brute Force folgt die exakte Quadratprüfung.

- MN-Filter: `parity` und `residues` prüfen skalierte MN-Seitenpaare vor dem Eintrag in den Graphen (Direkt) oder die Seitentabelle (SidePairs). Bei korrekter Erzeugung bestehen alle Paare diese zusätzlichen Prüfungen.

- SearchDispatcher: Interne Auswahl der Bereichsfunktion und Sammlung der Suchergebnisse; Vorbereitung bei erster Nachfrage.
- RangeResults: Interne AsyncSequence für begrenzte serielle/parallele Bereichsverarbeitung, ohne Kenntnis des Suchverfahrens.
- EuclidDirectSearch / BruteForceDirectSearch: Interne direkte Suchverfahren; gemeinsame Bereichsverwaltung außerhalb der Berechnung.
- BrickSearchResult: Öffentliches Suchergebnis mit sortierten Ziegeln und optionaler Tripel-/Seitenpaaranzahl.
