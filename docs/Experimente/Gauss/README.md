# Gauß-Auswertung: Flächenerzeuger primitiver Euler-Ziegel

Stand 2026-12-10, entstanden auf `experiment/gauss` (nach `develop` übernommen). Programm:
[`GaussAuswertung.swift`](GaussAuswertung.swift) (Core-Quellen und `Tests/Core/Unit/GaussianAnalysis.swift` mit `swiftc -O`).
Alle Aussagen sind **Beobachtungen** für die genannten Grenzen, keine Beweise.

## Vorgehen

Jede Fläche `(x, y)` eines primitiven Ziegels wird als `k · w²` dargestellt
(`k = gcd(x, y)`, `w = m + n·i` primitiv) und `w` in Gaußsche Primzahlen zerlegt:
`w = u · Π π^e`. Alle Zerlegungen werden im Programm per `precondition` rekonstruiert.
Als Grundlinie dienen alle primitiven Kathetenpaare mit größerer Kathete bis zur
Grenze (dort gilt stets `k = 1`, und jeder Erzeuger kommt genau einmal vor).

Beispiel `(240, 117, 44)`:

| Fläche | k | w | Zerlegung |
|---|---|---|---|
| (240, 117) | 3 | 8+5i | (8+5i), Norm 89 |
| (240, 44) | 4 | 6+5i | (6+5i), Norm 61 |
| (117, 44) | 1 | 11+2i | −(1+2i)³, Norm 5³ |

## Ergebnisse

| Kennzahl | Ziegel bis 100.000 | Grundlinie bis 100.000 | Ziegel bis 1 Mio. | Grundlinie bis 1 Mio. |
|---|---|---|---|---|
| primitive Ziegel / Paare | 65 | 17.861 | 242 | 178.600 |
| Erzeuger (Flächen) | 195 | 17.861 | 726 | 178.600 |
| verschiedene Erzeuger | 130 | 17.861 | 459 | 178.600 |
| Median der Norm `N(w)` | 1.193 | 56.129 | 6.205 | 561.145 |
| Erzeuger ist Gaußsche Primzahl | 60,0 % | 29,6 % | 51,5 % | 24,4 % |
| Anteil mit Primnorm 5 | 22,6 % | 33,3 % | 22,2 % | 33,3 % |
| Flächen mit `k = 1` | 27 | alle | 76 | alle |
| Ziegel, bei denen zwei Flächen eine Primnorm teilen | 2 (3,1 %) | – | 13 (5,4 %) | – |

Häufigste Erzeuger der Ziegelflächen bis 1 Mio.: `22+17i` (14×), `59+40i` (9×),
`88+7i` (9×), `35+22i` (8×), `6+5i` (7×).

## Beobachtungen

1. **Erzeuger wiederholen sich.** Bis 1 Mio. verteilen sich 726 Flächen auf nur
   459 verschiedene Erzeuger; `22+17i` (Paar 195·748, Norm 773) tritt in 14 Ziegeln
   auf. Dieselbe primitive Form erscheint also mit verschiedenen `k` in
   verschiedenen Ziegeln.
2. **Kleine Erzeuger, große Skalierungen.** Nur 76 von 726 Flächen sind
   primitiv (`k = 1`); der Median der Erzeugernorm liegt rund zwei Zehnerpotenzen
   unter der Grundlinie.
3. **Primzahlanteil und Primnorm 5 weichen ab** (mehr Gaußsche Primzahlen als
   Erzeuger, seltener Norm 5). **Vorsicht:** Beide Kennzahlen hängen stark von der
   Größe von `N(w)` ab. Wegen Beobachtung 2 ist der Vergleich mit der Grundlinie
   verzerrt; eine faire Grundlinie müsste nach `N(w)` gewichtet werden.
4. Gemeinsame Primnormen zwischen zwei Flächen desselben Ziegels sind selten
   (3–5 %).

## Offene Fragen

Aktueller Stand der Aufgaben: `docs/ProjectNotes.md`, Abschnitt „Mathematik und Forschung“.

- Grundlinie nach Erzeugernorm gewichten, bevor Beobachtung 3 bewertet wird.
- Warum treten gerade `22+17i`, `59+40i`, `88+7i` gehäuft auf? Zusammenhang mit
  den bekannten parametrischen Ziegelfamilien (z. B. Saunderson) prüfen.
- Muster der Einheiten `u` und der Skalierungen `k` (Teilbarkeit durch 3, 4, 5, 11)
  gegen die bekannten Teilbarkeitsregeln für Euler-Ziegel abgleichen.
