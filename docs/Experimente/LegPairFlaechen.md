# Flächenpaare primitiver Euler-Ziegel

## Bestand und Methode

Stand 17.12.2026, `Daten/dev.sqlite`, 7.045 verschiedene Ziegel aus `bricks`.
Die Auswertung zählt jede Fläche je Ziegel einmal, unabhängig von der Anzahl
der Fundreihen. Sie erfasst nur Flächen gefundener Ziegel. Der Tripelzähler
der Suche erfasst auch Paare, die keinen Ziegel liefern.

Das [Skript](legpair-flaechen.py) öffnet die Ablage nur lesend. Aufruf im
Projektverzeichnis mit Python ab 3.9

```sh
python3 docs/Experimente/legpair-flaechen.py Daten/dev.sqlite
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
Ob die Teilbarkeit durch 120 allgemein gilt, bleibt offen.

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
