# Teilerverfahren – primitive Ziegel aus Paaren gerader Kanten

Stand 2026-12-31 [CA]. Prototyp in C++ außerhalb der App, entstanden aus den
Erkundungen zum [Entwurf „Blumenstrauß“](../../Entwuerfe/Blumenstrauss.md).

[Prototyp](teiler.cpp) · [Paketvariante C2](flaeche.cpp) · [C2 in Swift](flaeche.swift) · [Buildskript](teiler.sh) · [Prüfung](pruefe.py) ·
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

## Vorstudie: Pakete nach größter Kante

[Prototyp C2](flaeche.cpp), Stand 2026-12-31 [CA], Schritt 1 des Experiments in den
[Projektnotizen](../../ProjectNotes.md). Der Prototyp `teiler.cpp` rechnet nur ab 1. Bei 31 %
der Ziegel bis 10⁸ ist die ungerade Kante die größte (597 von 1.884).

**Variante C2.** Jeder primitive Ziegel hat genau eine Fläche (a, b), die seine größte Kante a
enthält und eindeutig festliegt:

- a gerade: b ist die andere gerade Kante, c ist ungerade und c < a. Das ist das Paar des
  Teilerverfahrens, mit der schärferen Schranke c < a statt c ≤ X.
- a ungerade: b ist die größere gerade Kante, c ist gerade und c < b.

c ist Partner von a und von b. Zerlegt wird die Seite mit weniger Kandidaten, die andere prüft
der Quadrattest. Die Primitivität sichert dieselbe Exponentenregel mit g = ggT(a, b) = k für
die Skalierung k des primitiven Paars. Für p = 2 gilt sie nur, wenn beide Kanten durch 4
teilbar sind. Flächen mit k ≡ 2 (mod 4) fallen daher weg. Eine gemeinsame Primzahl liegt fest
in einem Faktor, so entsteht jedes c genau einmal. Die primitiven Paare und ihre Zerlegungen
werden einmal je Lauf vorbereitet; ein Paket liest nur die Paare mit k·big ∈ [L, U].

**Ergebnis.** Bis 10⁷ ist die Ziegelliste bytegleich mit `teiler --all`, bis 10⁸ stimmt die
Anzahl (1.884). Zeiten intern, ein Thread, MacBookPro18,1:

| X | Pakete | Flächen | Quadrattests | Vorbereitung | Gesamt |
|---:|---:|---:|---:|---:|---:|
| 20.000.000 | 1 | 26.179.104 | 67.629.028 | 0,78 s | 4,93 s |
| 20.000.000 | 20 | gleich | gleich | 0,84 s | 5,33 s |
| 20.000.000 | 200 | gleich | gleich | 0,83 s | 5,85 s |
| 20.000.000 | 2.000 | gleich | gleich | 0,82 s | 6,84 s |
| 100.000.000 | 1 | 145.267.430 | 433.695.724 | 5,20 s | 30,65 s |
| 100.000.000 | 1.000 | gleich | gleich | 5,16 s | 37,17 s |

Bis 10⁸ teilen sich die Fälle fast hälftig: a gerade 71,1 Mio. Flächen und 273 Mio.
Quadrattests (Prototyp ab 1: 362 Mio.), a ungerade 74,2 Mio. Flächen und 160 Mio.
Quadrattests. Allein der Fall a gerade braucht 18,7 s mit Vorbereitung. Der Prozess belegt bis
10⁸ 2,3 GB, vor allem für das Sieb bis X und die Zerlegungen.

**Einordnung.** C2 trennt Pakete ohne Mehrarbeit; kleine Pakete kosten nur die Suche nach den
passenden Paaren. Gegen `gaussian/direct` mit einem Worker (61,9 s bis 10⁸) ist C2 etwa doppelt
so schnell, gegen den Prototyp ab 1 (10,5 s) dreimal so langsam. Offene Hebel: Sieb nur bis
X/3 für k und kleinere Katheten, Fall a ungerade mit gerader Zerlegungsseite auf gerades c
beschränken, Vorbereitung verkleinern. B1 scheidet aus, weil Fall B je Paket alle Flächenpaare
bis U durchläuft. B2 entspricht für ungerade a im Wesentlichen Gauß direkt.

## Sprachvergleich C++ und Swift

[Swift-Fassung](flaeche.swift) von C2, Zeile für Zeile nach `flaeche.cpp` übertragen, mit
denselben Schritten, Zählern und Ausgaben. Die Ziegellisten sind bis 10⁸ gleich (1.884).
Die Messung trennt die Sprache vom Verfahren. Apple clang 21 (`-O3`) und Swift 6.4.4 (`-O`),
ein Thread, MacBookPro18,1, interne Zeit inklusive Vorbereitung:

| Fassung | bis 2·10⁷ (Median aus 3) | bis 10⁸ | Faktor zu C++ |
|---|---:|---:|---:|
| C++ | 4,88 s | 30,5 s | 1,0 |
| Swift, direkt übertragen | 15,36 s | – | 3,1 |
| Swift, angepasst | 9,07 s | 56,0 s | 1,8 |

Mit `-Ounchecked`, also ohne Überlauf- und Bereichsprüfungen, wurde die direkte Übertragung
nur 8 % schneller. Die Prüfungen sind nicht der Hauptgrund. Das Time-Profil zeigte zuerst
32 % Kopierzeit (`memmove`): Swift kopiert feste Listen (`InlineArray`) bei Übergabe und
Zuweisung vollständig, C++ optimiert diese Kopien weg. Drei Anpassungen, die erste auch in C++:

1. Listen mit 12 statt 20 Plätzen; eine Zahl bis 10⁸ hat höchstens 8 verschiedene
   Primfaktoren. C++ blieb dabei gleich schnell, Swift 15,4 → 10,9 s.
2. In `Plan.init` die Bedingungen ohne `||` und `&&`. Deren rechte Seite ist eine
   Autoclosure; mit `borrowing`-Parametern meldete der Compiler, dass sie die Parameter
   einfängt. 10,7 → 9,1 s.
3. `&*=` für die Primzahlpotenz, deren Grenze feststeht. Kein messbarer Unterschied.

Profil bei 10⁷ nach den Anpassungen, in Millisekunden Rechenzeit:

| Funktion | C++ | Swift | Faktor |
|---|---:|---:|---:|
| `walk` (Teilerweg) | 835 | 1.112 | 1,3 |
| `Plan.init` (Pläne mischen) | 584 | 1.215 | 2,1 |
| gesamt | 2.269 | 4.103 | 1,8 |

**Einordnung.** Der rekursive Teilerweg mit reiner Ganzzahlrechnung ist in Swift 30 %
langsamer. Den größeren Abstand verursacht der Umgang mit kleinen festen Listen. Für die
Umsetzung im Core folgt daraus: Pläne nicht als Wert weiterreichen oder kopieren, sondern in
wiederverwendeten Puffern halten, keine Kurzschlussoperatoren in den heißen Mischschleifen,
und den Abstand zu `flaeche.cpp` mit denselben Zählern messen. Gegen `gaussian/direct`
(61,9 s bis 10⁸) liegt selbst die angepasste Swift-Fassung von C2 vorn.

## Suchweg im Core

Variante C2 als `divisor/direct` in
[`DivisorDirectSearch.swift`](../../../Sources/Core/Algorithms/Divisor/DivisorDirectSearch.swift),
Branch `experiment/teilerverfahren`. Die Vorbereitung erzeugt die primitiven Kathetenpaare bis
zur oberen Grenze samt Faktortabelle. Ein Paket zerlegt seine größten Kanten blockweise mit
`SegmentedFactorSieve`. Ohne Optionsachsen, Tripelzählung und Filterstatistik; Abbruch,
Fortschritt (je Block) und Signposts wie bei den anderen Wegen.

**Prüfung.** Bis 10⁷ dieselben 704 Ziegel wie `flaeche --all`, bis 10⁸ dieselben 1.884 wie
`gaussian/direct`. Die Suchwegtests laufen über alle Wege aus `Path.all`; dazu der Vergleich mit
`gaussian/direct` in Ausschnitten ab 12.345, 500.000 und 2 Mio., mit kleinen Paketen und bis zu
drei Workern (`Tests/Core/Unit/DivisorSearchTests.swift`).

**Optimierung.** Release-CLI bis 10⁷, ein Worker, ein Paket, Median aus drei bis fünf Läufen:

| Schritt | Dauer |
|---|---:|
| Erste Fassung (Hilfen als Methoden: `self` je Aufruf kopiert) | 16,3 s |
| Hilfen statisch, Puffer als Arrays | 4,27 s |
| Puffer als Zeiger in einer temporären Allokation | 3,55 s |
| Teilerweg ohne Divisionen: `e = N / d`, Schranken als Produkte (`d ≥ e ⇔ d² ≥ N`) | 3,50 s |
| Schranken der Kinder im Elternknoten prüfen, Schleife bricht bei zu großem `d` ab | 3,14 s |
| Merkzeichen „teilt k“ beim Zusammenführen statt linearer Suche | 2,81 s |
| Paare bis zur Blockgröße in der ersten Schleife (einmal je Block zerlegt) | 2,72 s |

Ohne messbaren Gewinn und daher verworfen: Stufen nach Potenz sortieren (3,27 bzw. 3,59 s statt
3,14 s), die Zweierpotenz im Fall „a ungerade“ auf d und e verteilen (c muss dort gerade sein),
Restfilter modulo 64 vor dem Quadrattest. Der Teilerweg ruft sich nach dem Umbau vor allem für
Knoten auf, die die Schranken passieren; Zeit kosten jetzt Aufruf und Rücksprung.

**Messung.** Release-CLI, MacBookPro18,1, Bereich 1 bis 10⁸, ohne Ablage, je ein Lauf:

| Lauf | Worker | Pakete | Dauer |
|---|---:|---:|---:|
| `divisor/direct`, erste Fassung | 1 | 1.000 | 60,6 s |
| `divisor/direct` | 1 | 1.000 | 40,9 s |
| `gaussian/direct` | 1 | 1.000 | 59,2 s |
| `divisor/direct`, `--tune` | 10 | 1.000 | 6,6 s |
| `gaussian/direct`, `--tune` | 10 | 1.000 | 9,5 s |
| `flaeche.cpp --packages` | 1 | 1.000 | 37,1 s |

Performancetest `testDivisorDirect` bis 500.000, ein Worker: 0,078 s gegenüber 0,156 s für
`testGaussianDirect`; als Baseline eingetragen.

**Einordnung.** Mit einem Worker ist der Teilerweg bis 10⁸ rund 30 % schneller als Gauß direkt,
mit `--tune` ebenso. Der Abstand zum C++-Prototyp beträgt noch etwa 10 %. Die Liste der
Kathetenpaare wächst linear mit der Grenze (16 B je Paar, bis 10⁸ rund 290 MB); für Läufe nahe
`maximumEdge` müsste ein Paket nur die Paare erzeugen, die es braucht.

## Verwandte Arbeit

Robert D. Matson, „Results of computer search for a perfect cuboid“ (2015),
beschreibt den Algorithmus von Bill Butler
([durangobill.com/IntegerBrick.html](http://www.durangobill.com/IntegerBrick.html))
mit eigenen Erweiterungen. Die lokale Kopie liegt außerhalb von git unter
`misc/Archiv/docs/InternetSuche/S58.pdf`.

**Gemeinsamer Kern.** Beide Verfahren bestimmen die Partner einer Kante aus
den Teilern ihres Quadrats, nicht durch Probieren. Butler bildet zur
ungeraden Kante X die geraden Partner Y = (X² − i²)/(2i) aus Teilertripeln
D₁·D₂·D₃ = X mit i = D₁²·D₃. Das Teilerverfahren bildet zur geraden Kante u
die ungeraden Partner w = |d − N/d| mit N = (u/2)². Grundlage ist in beiden
Fällen (h − w)(h + w) = Quadrat einer Kathete. Matson schließt die größten
Y-Werte mathematisch aus. Das Teilerverfahren bricht Zweige mit w > X ab.

| | Butler/Matson | Teilerverfahren |
|---|---|---|
| Ziel | perfekter Quader, auch die Raumdiagonale ganzzahlig | alle primitiven Ziegel bis zur größten Kante X |
| Ausgangskante | eine ungerade Kante X | ein Paar gerader Kanten u, v |
| Erzeugt | alle geraden Partner Y von X, ohne obere Grenze | nur ungerade Kandidaten w ≤ X |
| Prüfung | Paare aus der Y-Liste: ist Y₁² + Y₂² ein Y₃² derselben Liste? Hash-Tabelle, Teilbarkeit durch 16 oder 19 | ein Quadrattest v² + w² je Kandidat |
| Primitivität | nicht vorab | über die Exponentenwahl vor dem Test |
| Aufteilung | nach ungerader Kante, Bereiche getrennt | ab 1, nach größter Kante offen |

Die Partnerbildung aus Primfaktoren nutzt auch Gauß im Core. Neu am
Teilerverfahren sind der Start beim Paar gerader Kanten mit einem Quadrattest
je Kandidat statt Paarbildung in einer Partnerliste und die vorab gesicherte
Primitivität.

**Anregungen.**

- Butlers Aufteilung nach der ungeraden Kante trennt Bereiche sauber. Sie
  liefert aber Aussagen über die ungerade Kante, nicht über die größte Kante a
  des Suchvertrags.
- Matson nennt Teilbarkeitsregeln. Am Bestand von 7.045 Ziegeln in
  `Daten/dev.sqlite` gelten ausnahmslos: eine gerade Kante durch 16, eine
  Kante durch 9 und eine weitere durch 3, eine durch 5, eine durch 11. Die
  Regel mit 7 erfüllen nur 5.146 Ziegel; sie gilt für perfekte Quader, nicht
  für alle Ziegel. Die 16er-Regel filtert im Teilerverfahren nichts, weil
  v = 4t·2mn stets durch 16 teilbar ist. Ob 5 und 11 Kandidaten vor dem
  Quadrattest messbar einsparen, ist nicht geprüft.
- Matson rechnet mit bis zu 180 Bit Genauigkeit. Aus demselben Grund prüft
  das Teilerverfahren Quadrate ganzzahlig.

## Reproduktion

```sh
sh docs/Experimente/Teilerverfahren/teiler.sh --check
python3 -B docs/Experimente/Teilerverfahren/pruefe.py
python3 -B docs/Experimente/Teilerverfahren/vergleich.py 100000000
```
