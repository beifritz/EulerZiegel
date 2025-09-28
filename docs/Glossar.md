# Glossar (EulerZiegel)

Single Source of Truth für Begriffe & Namen. Änderungen an Terminologie erfolgen ausschließlich hier.

Kurzdefinitionen für zentrale Begriffe im Projekt. Präzise, knapp, deutsch.

- Hotpath: Der „heiße“ Codepfad, in dem die meiste Laufzeit verbrannt wird. Mit Instruments identifizieren und zuerst optimieren.
- Residuenfilter: Schnelle Modulo‑Prüfungen (z. B. mod 4/8/3/5/7), die unmögliche Quadrate vorab ausschließen, um teure Wurzeltests zu sparen.
- Integer‑Sqrt: Ganzzahlige Quadratwurzel. Ablauf: Residuenfilter → ganzzahlige Wurzel (z. B. Newton/Binärsuche) → r*r == n.
- Kanonische Form: Eindeutige Repräsentation (z. B. A ≤ B ≤ C). Verhindert Duplikate und vereinfacht Vergleiche/Hashing.
- Deterministische Reduktion: Parallele Teilergebnisse in fester, reproduzierbarer Reihenfolge zusammenführen – für identische Resultate bei identischen Läufen.
- Overflow‑Sicherheit: Sicherstellen, dass Zwischenwerte (z. B. b*b + c*c) den Typ nicht überlaufen; bei Bedarf lokal auf breiteren Typ (z. B. UInt128) ausweichen.
- Leg‑Sharing: Konstruktion von Bricks, bei der eine Kathete (a) zwischen zwei pythagoräischen Tripeln geteilt wird; reduziert die Suche durch Fixieren von a.
- Euclid‑Tripel: Primitive pythagoräische Tripel aus m>n, gcd(m,n)=1, unterschiedliche Parität: a=m^2−n^2, b=2mn, h=m^2+n^2.
- Golden‑Run: Fester, kleiner Referenzlauf (z. B. a ≤ 10_000) mit bekannter Trefferzahl/Beispielen – dient als Regressionstest.
- ns/op: Nanosekunden pro Operation. Mikrometrik zur Bewertung von Hotpath‑Optimierungen (kleine, reproduzierbare Messblöcke).
- mn: Euclid‑Parametrisierung für primitive pythagoräische Tripel (m>n≥1, gcd=1, (m−n) ungerade); optionale Skalierung mit k.
- ij: Generischer 2D‑Indexraum/Traversal (i>j, j≥0; TriangularIndex); explorativ/didaktisch, nicht im Hotpath/Core.
- EuclidTripletGenerator: Generator für (primitive/skalierte) pythagoräische Tripel nach Euclid.
- EuclidParameters: Werttyp für die Euclid‑Parameter (m>n≥1).
- MNIndexIterator: Iterator, der einen linearen Index deterministisch auf (m,n) im Dreiecksbereich abbildet.
- TriangularIndexExperimental: Exploratives Traversal im oberen Dreieck (i>j), nicht im Hotpath/Core.

