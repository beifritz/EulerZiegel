# Suchraumanalyse

## Ziel

Vor einem Scan abschätzen, welchen Suchraum und Prüfaufwand ein Suchweg bis zur
größten Kante x vor sich hat, und daraus eine Laufzeit vorausberechnen:

```latex
t(x) \approx \frac{\text{Schritte}_{\text{Suchweg}}(x)}{\text{Rate}_{\text{Rechner}} \cdot \text{Worker}}
```

Die Schritte folgen allein aus der Mathematik der Schleifen, die Rate ist eine
Messkonstante je Suchweg und Rechner. Idee [VI] vom 23.12.2026, siehe
[Ideen-Eingang](../../ProjectNotes.md#ideen-eingang).

## Umfang

- Ohne Parität, Residuen und Unterkante (`lowerBound=off`, `minEdge` 1).
- Brute Force, Euklid SidePairs und Gauß; Euklid direkt nur gemessen, eigenes Kostenmodell offen.
- Eine Rate je Suchweg aus Läufen mit einem Worker; mehrere Worker werden ideal skaliert angenommen.

## Dateien

- [`suchraum.py`](suchraum.py) zählt die Schritte exakt nach den Schleifen des Core,
  Aufruf `python3 -I suchraum.py 1000 1000000`. Bis 10⁷ in wenigen Sekunden.
- [`messen.sh`](messen.sh) misst die Laufzeiten mit der Release-CLI, ohne Datenbank.

## Zählmodell

Pythagoreische Paare (a, b) mit b < a ≤ x entstehen über Euklids Formel mit allen
Vielfachen. Daraus folgen:

| Größe | Bedeutung |
|---|---|
| C(x,3) | kombinatorischer Suchraum aller Tripel a > b > c |
| P | pythagoreische Paare (a, b), auch nicht primitive |
| Σb | Summe der kleineren Kante dieser Paare |
| T | Tripelprüfungen: Summe über a von C(k_a, 2), k_a = Partner von a |

Schritte (Quadratprüfungen) je Suchweg:

```latex
\begin{aligned}
\text{BF direct} &= \tbinom{x}{2} - 1 + \Sigma b - P + T \\
\text{BF SidePairs} &= \tbinom{x}{2} - \tbinom{\lceil x/2 \rceil}{2} + T \\
\text{Euklid/Gauß} &= P + T
\end{aligned}
```

Brute Force direct prüft je a alle b < a, je Paar alle c < b und je passendem
(a, c) zusätzlich (b, c). Brute Force SidePairs überspringt Paare zweier
ungerader Kanten, weil a² + b² ≡ 2 (mod 4) nie ein Quadrat ist. Euklid und Gauß
erzeugen die Paare, statt sie zu suchen.

**Gegenprobe** mit der Filterstatistik aus [Unterkante bei Brute Force](../UnterkanteBruteForce/README.md)
(Referenz ohne Unterkante): Brute Force direct 1–15.000 zählte 207.256.458
Kandidaten, das Modell ergibt 207.256.458. SidePairs 1–20.000 zählte 149.995.000
Paarprüfungen, das Modell ohne T ergibt 149.995.000.

## Ergebnisse: Schritte

| x | C(x,3) | P | T | BF direct | BF SidePairs | Euklid/Gauß |
|---|---|---|---|---|---|---|
| 10³ | 1,7·10⁸ | 1.034 | 1.728 | 8,1·10⁵ | 3,8·10⁵ | 2.762 |
| 10⁵ | 1,7·10¹⁴ | 185.864 | 994.413 | 1,0·10¹⁰ | 3,8·10⁹ | 1,2·10⁶ |
| 10⁶ | 1,7·10¹⁷ | 2.269.788 | 18.978.874 | 1,1·10¹² | 3,8·10¹¹ | 2,1·10⁷ |
| 10⁷ | 1,7·10²⁰ | 26.809.924 | 333.396.507 | 1,2·10¹⁴ | 3,8·10¹³ | 3,6·10⁸ |

Kein Suchweg durchläuft C(x,3). Brute Force wächst mit x² (direct ≈ 1,19·x²,
SidePairs ≈ 0,375·x²), Euklid und Gauß etwa wie x log x (Faktor ≈ 17 je Dekade).
Bei x = 10⁷ liegen zwischen Suchraum und Euklid zwölf Größenordnungen.

## Messung am 23.12.2026

MacBookPro18,1 (M1 Pro, 8 + 2 Kerne), macOS 27.2.1, Release-CLI 0.25.0 auf
`develop` nach `37ca56c`, ein Worker, ein Paket, Add-ons aus, Einzelläufe
(zwei Durchgänge, Abweichung bis 10 %).

| Suchweg | Bereich | Dauer | Schritte/s |
|---|---|---|---|
| brute-force/direct | 1–20.000 / 1–40.000 | 0,31 / 1,25 s | ≈ 1,2·10⁹ |
| brute-force/side-pairs | 1–30.000 / 1–60.000 | 0,39 / 1,54 s | ≈ 8,7·10⁸ |
| euclid/side-pairs | 1–10⁶ / 1–10⁷ | 0,21–0,25 / 3,9–4,2 s | ≈ 8,6–10·10⁷ |
| gaussian/direct | 1–10⁶ / 1–10⁷ | 0,35–0,37 / 4,6–4,7 s | 5,8 → 7,9·10⁷ |
| gaussian/side-pairs | 1–10⁶ / 1–10⁷ | 0,44–0,45 / 5,5–5,7 s | 4,7 → 6,5·10⁷ |
| euclid/direct | 1–10⁷ | 41,9–43,4 s | 8,6·10⁶ (anderes Kostenmodell) |

Brute Force und Euklid SidePairs zeigen bei beiden Größen dieselbe Rate; dort
beschreibt das Modell die Arbeit. Bei Gauß steigt die Rate mit x, weil die
Vorbereitung (Sieb) im Modell fehlt.

**Probe an einem echten Lauf:** brute-force/direct von 20 Mio. bis 100 Mio. mit
10 Workern ergibt nach Modell und Rate

```latex
1{,}19\,(10^{16} - 4\cdot10^{14}) \,/\, (1{,}2\cdot10^{9}\cdot 10) \approx 9{,}5\cdot10^{5}\,\text{s} \approx 11\ \text{Tage};
```

die Restzeitanzeige der GUI nannte im selben Lauf „noch ca. 251h“ (10,5 Tage).

## Hochrechnung

10 Worker, ideal skaliert. Bis 10⁷ aus gezählten Schritten, darüber hochgerechnet
(Brute Force mit x², Euklid mit Faktor 17 bis 19 je Dekade).

| x | BF direct | BF SidePairs | Euklid SidePairs |
|---|---|---|---|
| 10⁷ | ≈ 2,8 h | ≈ 1,2 h | < 1 s |
| 10⁸ | ≈ 11,5 Tage | ≈ 5 Tage | ≈ 7–8 s |
| 10⁹ | ≈ 3,2 Jahre | ≈ 1,4 Jahre | ≈ 2–2,5 min |
| 10¹⁰ | ≈ 320 Jahre | ≈ 140 Jahre | ≈ 35–45 min |

Bei SidePairs dürfte ab 10¹⁰ eher der Speicher der Seitenpaartabelle die Grenze
sein als die Zeit.

## Grenzen und offene Schritte

1. Parität, Residuen, `lowerBound` und `minEdge` als Dichten ins Modell aufnehmen
   und mit `--filter-stats` gegenprüfen.
2. Kostenmodell für Euklid direkt und die Vorbereitung bei Gauß ergänzen.
3. Hochrechnung über 10⁷ durch Zählung bei 10⁸ absichern (Speicher des Skripts beachten).
4. Mehrere Worker messen statt ideal skalieren.

Später andocken: eine reine Funktion je Suchweg-Typ (wie Optionsachsen und
Filterzählergruppen), die vor dem Start Schritte vorausberechnet; das wäre eine
Core-Änderung.
