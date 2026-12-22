# Kleine Diagonalabstände bei primitiven Euler-Ziegeln

## Fragestellung

Für die größte Kante a und den Partner x (b oder c) sei g der Abstand der
Flächendiagonale zu a. Welche Abstände von 1 bis 14 kommen vor?
Die Suche umfasst alle primitiven Ziegel bis a = 3.037.000.499
(`EulerCore.maximumEdge`, Stand 17.12.2026).

## Reproduktion

```sh
python3 docs/Experimente/DynamischeUnterkante/dynamische-unterkante.py Daten/dev.sqlite --abstaende
```

Die Datenbank wird nur lesend zum Vergleich benutzt. Der Vergleichsbestand vom
17.12.2026 umfasst 7.045 verschiedene Ziegel mit größter Kante 3.036.602.976.
Die Schranken 1, 2 und 4 sind im [Forschungslog](../../Forschungslog.md#2026-12-17--dynamische-unterkante-für-flächenpaare) begründet.

## Allgemeine Ausschlüsse

Jeder primitive Ziegel hat genau eine ungerade Kante. Zwei ungerade Kanten
ergeben die unmögliche Quadratsumme 2 modulo 4. Drei gerade Kanten hätten
einen gemeinsamen Teiler. Jede gerade Kante ist durch vier teilbar, denn ihr
Quadrat ist die Differenz zweier ungerader Quadrate und durch acht teilbar.

Bei ungeradem a ist g gerade. Aus x² = g(2a + g) folgt, dass die rechte Seite
durch 16 teilbar sein muss. Für g mit Rest 4 modulo 8 enthält g genau zwei
Faktoren 2 und der zweite Faktor 2a + g genau einen. Damit scheiden 4 und 12
für ungerades a allgemein aus. Für g = 2m mit ungeradem m muss a + m durch
vier teilbar sein. Das beschränkt a für die Abstände 2, 6 und 10, schließt
sie aber nicht aus. Bei geradem a und ungeradem x ist g ungerade. Abstand 1
ist für ein einzelnes Paar möglich, etwa (12, 5) mit Diagonale 13.

## Vollständigkeit innerhalb der Grenze

1. Zu festem g alle positiven x bis zur ganzzahligen Wurzel von
   g(2 · maximumEdge + g) prüfen. Die Gleichung der ersten Fläche bestimmt
   a = (x² − g²) / (2g) eindeutig. Nur ganzzahlige a größer als x und
   zulässige Paritäten behalten.
2. Für die fehlende Kante y und die Diagonale e der Fläche (x, y) gilt
   (e − y)(e + y) = x². Jeder mögliche Partner entsteht daher aus einem
   Teiler u von x² unterhalb von x und v = x² / u mit gleicher Parität.
   Dann ist y = (v − u) / 2 positiv. Die Teiler entstehen aus den verdoppelten
   Primexponenten von x.
3. Nur y kleiner als a und verschieden von x zulassen. Die dritte Fläche
   durch ganzzahlige Quadratwurzel und Rückquadrieren prüfen. Der gemeinsame
   ggT aller drei Kanten muss eins sein. Der größere Partner ist b.

Damit werden beide Rollen vollständig erfasst. Der Algorithmus verwendet
keine gerundeten Längen und setzt keine empirische Untergrenze voraus.

## Ergebnisse

Von 307.165 zulässigen Ausgangspaaren führen sechs zu einem Ziegel.
Der Ziegel (720, 132, 85) erscheint in beiden Rollen.

| Abstand | Partner | a | b | c |
|---:|:---:|---:|---:|---:|
| 3 | c | 6.336 | 748 | 195 |
| 4 | c | 240 | 117 | 44 |
| 5 | c | 720 | 132 | 85 |
| 11 | c | 1.584 | 1.020 | 187 |
| 12 | b | 720 | 132 | 85 |
| 14 | c | 693 | 480 | 140 |

Beide Treffermengen stimmen mit der unabhängigen Auswertung der Datenbank
überein. Bis a = 1.000 prüft das Skript außerdem alle möglichen Abstände
gegen eine vollständige Partnersuche ohne Paritätsfilter. Die drei bekannten
Positivkontrollen für die kleinere Kante sind enthalten.

| Parität a / x | Kleinster Abstand bei c | Kleinster Abstand bei b |
|---|---:|---:|
| gerade / ungerade | 3 | 27 im Bestand, Suche belegt nur größer als 14 |
| ungerade / gerade | 14 | 50 im Bestand, Suche belegt nur größer als 14 |
| gerade / gerade | 4 | 12 |

Die Minima für c sind im aktuellen Core-Bereich vollständig abgesichert.
Ob 1 bei geradem a sowie 2, 6, 8 und 10 bei ungeradem a jenseits dieser
Grenze möglich sind, bleibt offen. Die Resultate gelten für vollständige
primitive Ziegel. Ein Filter für alle erzeugten Tripel oder skalierte Ziegel
lässt sich daraus nicht ableiten.
