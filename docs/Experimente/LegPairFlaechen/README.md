# Flächenpaare primitiver Euler-Ziegel

## Bestand und Methode

Stand 17.12.2026, `Daten/dev.sqlite`, 7.045 verschiedene Ziegel aus `bricks`.
Die Auswertung zählt jede Fläche je Ziegel einmal, unabhängig von der Anzahl
der Fundreihen. Sie erfasst nur Flächen gefundener Ziegel. Der Tripelzähler
der Suche erfasst auch Paare, die keinen Ziegel liefern.

Das [Skript](legpair-flaechen.py) öffnet die Ablage nur lesend. Aufruf im
Projektverzeichnis mit Python ab 3.9

```sh
python3 docs/Experimente/LegPairFlaechen/legpair-flaechen.py Daten/dev.sqlite
```

Für jedes Paar ist der ggT der beiden Kanten der Skalierungsfaktor. Die Division
beider Kanten durch diesen Faktor ergibt die primitive Grundform. Das Skript
prüft Teilerfremdheit, ganzzahlige Diagonale mit ganzzahliger Quadratwurzel
und exakte Rückskalierung. Die drei Faktoren sind paarweise teilerfremd,
denn jeder gemeinsame Teiler zweier Faktoren würde alle drei Kanten teilen.
Alle Prüfungen bestanden.

## Häufigkeiten

- 21.135 Flächen, davon 1.538 primitiv und 19.597 skaliert (92,7 %).
- 21.115 verschiedene Paare. 21.095 erscheinen einmal, 20 jeweils zweimal.
- 14.929 primitive Grundformen. 4.541 kommen in mehreren Ziegeln vor.
  Am häufigsten ist das Paar (748, 195) mit 20 verschiedenen Ziegeln.
- 5.523 Ziegel haben keine primitive Fläche, 1.506 haben eine und 16 haben zwei.
  Drei sind ausgeschlossen. Zwei ungerade Katheten hätten eine Quadratsumme
  mit Rest 2 modulo 4. Deshalb sind mindestens zwei der drei Kanten gerade
  und ihr Paar ist skaliert.

## Ziegel mit zwei primitiven Flächen

Die einzige skalierte Fläche enthält beide geraden Kanten. In diesem Bestand
haben die 16 Faktoren den ggT 120. Der Faktor 1.560 kommt viermal vor.
Die Teilbarkeit durch 120 gilt allgemein, wie der folgende Beweis zeigt.

| a | b | c | Faktor ab | Faktor ac | Faktor bc |
|---:|---:|---:|---:|---:|---:|
| 15798809 | 15748920 | 15301440 | 1 | 1 | 3960 |
| 48854520 | 47519081 | 21459360 | 1 | 1560 | 1 |
| 73015800 | 72418321 | 43354080 | 1 | 30360 | 1 |
| 74614631 | 28020960 | 18043800 | 1 | 1 | 212280 |
| 91541791 | 91069680 | 78825600 | 1 | 1 | 4080 |
| 208260000 | 38181000 | 8430569 | 3471000 | 1 | 1 |
| 267471360 | 207687480 | 2058481 | 29640 | 1 | 1 |
| 557287200 | 359216039 | 102169320 | 1 | 9288120 | 1 |
| 754787880 | 718845600 | 82452409 | 35942280 | 1 | 1 |
| 759400800 | 298104079 | 37679400 | 1 | 103800 | 1 |
| 899110080 | 512751161 | 262240440 | 1 | 37462920 | 1 |
| 1177094880 | 755734200 | 214314881 | 1560 | 1 | 1 |
| 1256611279 | 1040364000 | 248556360 | 1 | 1 | 1560 |
| 1414327200 | 319454911 | 170459640 | 1 | 1560 | 1 |
| 1561596751 | 393062880 | 302275800 | 1 | 1 | 5640 |
| 1647078631 | 913848000 | 522784080 | 1 | 1 | 315120 |

## Beweis der Teilbarkeit durch 120

Sei x die ungerade Kante, seien y und z die beiden geraden Kanten. Die
Flächen (x, y) und (x, z) seien primitiv. Zu zeigen ist, dass 120 den
Skalierungsfaktor ggT(y, z) der dritten Fläche teilt.

Für jede der beiden primitiven Flächen mit gerader Kathete t und Diagonale d
gilt (d + t)(d − t) = x². Beide Faktoren sind positiv, ungerade und
teilerfremd. Ein gemeinsamer Primteiler müsste d und t und damit auch x
teilen. Weil ihr Produkt ein Quadrat ist, sind beide selbst Quadrate.
Es gibt daher teilerfremde ungerade Zahlen r und s mit

    d + t = r²,    d − t = s²,    x = rs,    2t = r² − s².

Die Faktoren r und s können für y und z verschieden sein. Ihr Produkt x
ist dasselbe. Genau das verbindet die beiden Flächen.

### Faktor 8

Ungerade Quadrate sind modulo 16 entweder 1 oder 9. Also ist t durch 4
teilbar. Ist x² modulo 16 gleich 1, haben r² und s² denselben Rest und
t ist durch 8 teilbar. Ist x² modulo 16 gleich 9, unterscheiden sich die
Reste und t hat Rest 4 modulo 8. Dieser zweite Fall würde y/4 und z/4
beide ungerade machen. Die dritte Diagonale ist ebenfalls durch 4 teilbar,
doch die Summe zweier ungerader Quadrate ist modulo 4 gleich 2 und damit
kein Quadrat. Es bleibt nur der erste Fall für beide Kanten.

### Faktor 3

Wäre x durch 3 teilbar, wären wegen der beiden primitiven Flächen weder y
noch z durch 3 teilbar. Dann hätte y² + z² den unmöglichen Quadratrest 2
modulo 3. Also ist x teilerfremd zu 3. Aus x² + t² = d² folgt nun für
beide Flächen, dass t durch 3 teilbar sein muss.

### Faktor 5

Aus der Faktorisierung folgt 4t² = r⁴ + s⁴ − 2x². Modulo 5 hat jede
vierte Potenz einer zu 5 teilerfremden Zahl den Rest 1.

- Teilt 5 die Kante x, ist genau einer der Faktoren r und s durch 5 teilbar.
  Dann gilt 4t² ≡ 1 und damit t² ≡ 4 modulo 5.
- Andernfalls gilt 4t² ≡ 2 − 2x² modulo 5.

In beiden Fällen haben y² und z² denselben Rest modulo 5. Von den
Quadratresten 0, 1 und 4 ergibt nur 0 bei Verdopplung wieder einen
Quadratrest. Da y² + z² ein Quadrat ist, sind y und z beide durch 5 teilbar.

### Schluss und Reichweite

Da 8, 3 und 5 paarweise teilerfremd sind, teilen sie gemeinsam beide geraden
Kanten mit ihrem Produkt 120. Der Beweis setzt keine Suchgrenze voraus.
Die 16 Beispiele haben zusammen den ggT 120 für ihre Skalierungsfaktoren.
Damit ist 120 der größte universelle gemeinsame Teiler. Ob der Faktor 120
selbst bei einem Ziegel auftritt, ist eine andere Frage.

Die Voraussetzung zweier primitiver Flächen ist wesentlich. Beim primitiven
Ziegel (240, 117, 44) beträgt der ggT der geraden Kanten nur 4.
