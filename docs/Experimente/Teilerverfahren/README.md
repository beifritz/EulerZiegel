# Teilerverfahren – primitive Ziegel aus Paaren gerader Kanten

Stand 2026-12-31 [CA]. Prototyp in C++ außerhalb der App, entstanden aus den
Erkundungen zum [Entwurf „Blumenstrauß“](../../Entwuerfe/Blumenstrauss.md).

[Prototyp](teiler.cpp) · [Buildskript](teiler.sh) · [Prüfung](pruefe.py) ·
[Laufzeitvergleich](vergleich.py) · [Einzelzeiten bis 100 Mio.](messung-100M.tsv)

## Idee

Bei einem primitiven Ziegel ist genau eine Kante ungerade, die beiden geraden
sind durch 4 teilbar. Jeder primitive Ziegel hat also genau ein Paar gerader
Kanten u, v mit ganzzahliger Flächendiagonale. Das Verfahren erzeugt diese
Paare mit Euklids Parametern und bestimmt die ungerade dritte Kante w direkt
aus den Teilern von (u/2)².

Mit u = 2^s·m (m ungerade) und N = (u/2)² gilt für einen ungeraden Partner w
mit Diagonale h

```latex
\frac{h-w}{2}\cdot\frac{h+w}{2}=N .
```

Genau einer der beiden Faktoren ist ungerade; nenne ihn d. Dann teilt d die
Zahl m², und jeder solche Teiler liefert genau einen Kandidaten

```latex
w_d=\left|d-N/d\right|,\qquad h_d=d+N/d .
```

Ein Kandidat zählt, wenn w_d ≤ X gilt und v² + w_d² ein Quadrat ist.

**Primitivität vorab.** Sei g = ggT(u, v). Für eine ungerade Primzahl p mit
p | g und p^k ∥ u darf d nur den Exponenten 0 oder 2k von p enthalten. Sonst
teilt p beide Faktoren und damit auch w. Die Zahl der Kandidaten ist

```latex
|D(u,g)|=\prod_{p^k\parallel m,\ p\mid g}2\prod_{p^k\parallel m,\ p\nmid g}(2k+1).
```

Das Verfahren wählt von u und v die Seite mit weniger Kandidaten. Beispiel:
u = 720, v = 132, g = 12. Aus 15 Teilern von 45² bleiben 6. Nur d = 405
ergibt w = 85 ≤ 720, und 132² + 85² = 157² liefert den Ziegel 720 × 132 × 85.

## Umsetzung

- Ein Teilerweg verteilt die ungeraden Primzahlpotenzen auf d und N/d und
  bricht Zweige ab, deren Endwerte w sicher über X liegen.
- Die Primfaktoren von u = 4t·o zerlegt das Verfahren getrennt: o einmal je
  Grundfläche, das kleine t je Vielfachem. Eine ungerade Primzahl teilt g = 4t
  genau dann, wenn sie t teilt. Diese Aufteilung (v2) spart gegenüber der
  Zerlegung jeder Kante über eine Siebtabelle mit X/4 Einträgen (v1) die
  Cachefehler. Bei 100 Mio. ist diese Tabelle 100 MB groß.
- Der Quadrattest rechnet ganzzahlig. Eine reine Gleitkomma-Wurzel rundet ab
  Quadratsummen über 2⁵³ und kann dann ab Kanten von etwa 95 Mio. ein Quadrat
  verfehlen.
- `--all` gibt alle Ziegel als TSV aus (a > b > c, lexikografisch sortiert).
  Ohne Schalter gibt das Programm je Grenze X die Spalten X, N(X), Flächenpaare,
  Kandidaten, Quadrattests und Sekunden aus. X ist auf 100 Mio. begrenzt.

## Prüfung

- `--check` vergleicht bei X = 10.000 alle 3.003 Flächenpaare einzeln mit dem
  direkten Durchprobieren aller ungeraden w. Keine Abweichung.
- `pruefe.py` vergleicht N(X) an 1.127 Grenzen mit `Daten/dev.sqlite`, darunter
  0 bis 1.000, unmittelbar vor und an jedem Fund bis 100.000, und bis 100 Mio.
- `vergleich.py` prüft jede ausgegebene Liste Tripel für Tripel gegen
  `Daten/dev.sqlite`. Bis 100 Mio. sind es 1.884 Ziegel, gleich bei beiden
  Verfahren.

| X | Flächenpaare | Kandidaten | Quadrattests | Primitive Ziegel |
|---:|---:|---:|---:|---:|
| 1.000.000 | 505.583 | 6.945.392 | 1.566.946 | 242 |
| 10.000.000 | 6.083.547 | 120.619.504 | 24.470.214 | 704 |
| 20.000.000 | 12.786.105 | 280.944.358 | 55.344.004 | 943 |
| 100.000.000 | 71.116.385 | 1.961.520.190 | 361.807.991 | 1.884 |

## Messung

MacBookPro18,1, ein Thread bzw. Worker, Bereich ab 1, Ausgabe aller Ziegel in
eine Pipe. Externe Uhr inklusive Prozessstart. Vorab ein Aufwärmlauf bis 100.000,
Reihenfolge je Runde wechselnd. Release-CLI 0.54.0 (78), Core 0.23.0 (29),
`gaussian/direct`, Paketgröße 10.000, Add-ons aus. Median aus drei Runden:

| Größte Kante bis | Teiler v1 | Teiler v2 | Gauß direkt | Gauß / v2 |
|---:|---:|---:|---:|---:|
| 20.000.000 | 1,961 s | 1,629 s | 10,311 s | 6,33 |
| 100.000.000 | 15,662 s | 10,525 s | 61,898 s | 5,88 |

Der v1-Wert bei 20 Mio. stammt aus einer früheren Runde mit Gleitkomma-Test.
Die v1-Zeile bei 100 Mio. ist mit ganzzahligem Test gemessen. Die Absicherung
kostete dort rund 6 %. Zum Vergleich: Gauß direkt mit `--tune` (10 Worker)
brauchte bis 100 Mio. 9,9 s ([Forschungslog](../../Forschungslog.md), 29.12.2026).

## Einordnung und offene Fragen

- Verglichen werden ein C++-Programm und die Swift-CLI mit Paketverwaltung.
  Ein gleichwertiger Vergleich braucht das Verfahren als Suchweg im Core.
- **Pakete nach größter Kante.** Der Core teilt die Arbeit nach a. Das Verfahren
  läuft über Paare gerader Kanten, und die ungerade Kante w kann die größte
  sein. Für ein Paket [L, U] müssten daher alle Flächenpaare bis U betrachtet
  werden, mit w auf [L, U] beschränkt, wenn w die größte Kante ist. Wie sich
  das auf Pakete, Worker und Fortsetzen auswirkt, ist offen.
- Die Untergrenze `minEdge` ließe sich als Schranke an alle drei Kanten anlegen.
- Ein reines Produkt für die Anzahl gemeinsamer Partner zweier Kanten, ohne
  einzelne Quadrattests, folgt aus der Herleitung bisher nicht.

## Reproduktion

```sh
sh docs/Experimente/Teilerverfahren/teiler.sh --check
python3 -B docs/Experimente/Teilerverfahren/pruefe.py
python3 -B docs/Experimente/Teilerverfahren/vergleich.py 100000000
```
