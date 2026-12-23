# Suchraumanalyse

## Ziel

Vor einem Scan abschätzen, welchen Suchraum und Prüfaufwand ein Suchweg bis zur
größten Kante x vor sich hat, und daraus eine Laufzeit vorausberechnen:

```latex
t(x) \approx \frac{\text{Schritte}_{\text{Suchweg}}(x)}{\text{Rate}_{\text{Rechner}} \cdot \text{Worker}}
```

Die Schritte folgen allein aus der Mathematik der Schleifen, die Rate ist eine
Messkonstante je Suchweg und Rechner. Als suchwegübergreifende Vergleichsgröße
dient die [Suchraumleistung](#suchraumleistung) in Kantenkombinationen je Sekunde. Idee [VI] vom 23.12.2026, siehe
[Ideen-Eingang](../../ProjectNotes.md#ideen-eingang).

## Umfang

- Ohne Parität, Residuen und Unterkante (`lowerBound=off`, `minEdge` 1).
- Brute Force, Euklid SidePairs, Gauß SidePairs und Gauß direct; Euklid direkt nur gemessen,
  eigenes Kostenmodell offen.
- Eine Rate je Suchweg aus Läufen mit einem Worker; mehrere Worker werden ideal skaliert angenommen.

## Dateien

- [`suchraum.py`](suchraum.py) zählt die Schritte exakt nach den Schleifen des Core,
  Aufruf `python3 -I suchraum.py 1000 1000000`. 10⁷ in etwa 15 s, 10⁸ in gut 2 min (1,2 GB).
- [`hochrechnung.py`](hochrechnung.py) rechnet die Zählung über 10⁸ hinaus mit Fehlerklammer
  hoch, Aufruf `python3 -I hochrechnung.py`.
- [`messen.sh`](messen.sh) misst die Laufzeiten mit der Release-CLI, ohne Datenbank.

## Zählmodell

Pythagoreische Paare (a, b) mit b < a ≤ x entstehen über Euklids Formel mit allen
Vielfachen. Daraus folgen:

| Größe | Bedeutung |
|---|---|
| C(x,3) | kombinatorischer Suchraum: Kantenkombinationen a > b > c |
| P | pythagoreische Paare (a, b), auch nicht primitive |
| Σb | Summe der kleineren Kante dieser Paare |
| T | Tripelprüfungen: Summe über a von C(k_a, 2), k_a = Partner von a |
| P_G | Gauß direct: behaltene Partner der Kanten a ≢ 2 (mod 4), gleich der Tripelzahl |
| T_G | Gauß direct: Paarprüfungen (ungerades a: alle Partnerpaare; a ≡ 0 mod 4: ungerade × durch 4 teilbare Partner) |

Schritte (Quadratprüfungen) je Suchweg:

```latex
\begin{aligned}
\text{BF direct} &= \tbinom{x}{2} - 1 + \Sigma b - P + T \\
\text{BF SidePairs} &= \tbinom{x}{2} - \tbinom{\lceil x/2 \rceil}{2} + T \\
\text{Euklid/Gauß SidePairs} &= P + T \\
\text{Gauß direct} &= P_G + T_G
\end{aligned}
```

Brute Force direct prüft je a alle b < a, je Paar alle c < b und je passendem
(a, c) zusätzlich (b, c). Brute Force SidePairs überspringt Paare zweier
ungerader Kanten, weil a² + b² ≡ 2 (mod 4) nie ein Quadrat ist. Euklid und Gauß
erzeugen die Paare, statt sie zu suchen. Gauß direct nutzt zusätzlich, dass ein
primitiver Ziegel genau eine ungerade Kante hat und beide geraden durch 4 teilbar
sind: Kanten a ≡ 2 (mod 4) entfallen, bei a ≡ 0 (mod 4) wird nur ein ungerader mit
einem durch 4 teilbaren Partner geprüft.

**Gegenprobe** mit der Filterstatistik aus [Unterkante bei Brute Force](../UnterkanteBruteForce/README.md)
(Referenz ohne Unterkante): Brute Force direct 1–15.000 zählte 207.256.458
Kandidaten, das Modell ergibt 207.256.458. SidePairs 1–20.000 zählte 149.995.000
Paarprüfungen, das Modell ohne T ergibt 149.995.000. Gauß direct 1–10⁶ mit
`--filter-stats` zählte 1.702.370 Tripel und 6.025.547 Paarprüfungen, das Modell
ergibt P_G = 1.702.370 und T_G = 6.025.547.

## Ergebnisse: Schritte

| x | C(x,3) | P | T | BF direct | BF SidePairs | Euklid/Gauß SidePairs | Gauß direct |
|---|---|---|---|---|---|---|---|
| 10³ | 1,7·10⁸ | 1.034 | 1.728 | 8,1·10⁵ | 3,8·10⁵ | 2.762 | 1.325 |
| 10⁵ | 1,7·10¹⁴ | 185.864 | 994.413 | 1,0·10¹⁰ | 3,8·10⁹ | 1,2·10⁶ | 4,6·10⁵ |
| 10⁶ | 1,7·10¹⁷ | 2.269.788 | 18.978.874 | 1,1·10¹² | 3,8·10¹¹ | 2,1·10⁷ | 7,7·10⁶ |
| 3·10⁶ | 4,5·10¹⁸ | 7.397.939 | 75.151.393 | 1,0·10¹³ | 3,4·10¹² | 8,3·10⁷ | 2,9·10⁷ |
| 10⁷ | 1,7·10²⁰ | 26.809.924 | 333.396.507 | 1,2·10¹⁴ | 3,8·10¹³ | 3,6·10⁸ | 1,3·10⁸ |
| 3·10⁷ | 4,5·10²¹ | 86.316.349 | 1.279.847.155 | 1,1·10¹⁵ | 3,4·10¹⁴ | 1,4·10⁹ | 4,7·10⁸ |
| 10⁸ | 1,7·10²³ | 309.224.756 | 5.512.440.813 | 1,3·10¹⁶ | 3,8·10¹⁵ | 5,8·10⁹ | 2,0·10⁹ |

Kein Suchweg durchläuft C(x,3). Brute Force wächst mit x² (direct ≈ 1,19·x²,
SidePairs ≈ 0,375·x²), Euklid und Gauß etwa wie x log x (Faktor ≈ 16 bis 17 je Dekade).
Bei x = 10⁷ liegen zwischen Suchraum und Euklid zwölf Größenordnungen. Gauß direct
spart gegenüber P + T etwa zwei Drittel der Schritte durch die Teilbarkeit primitiver Ziegel.

## Messung am 23.12.2026

MacBookPro18,1 (M1 Pro, 8 + 2 Kerne), macOS 27.2.1, Release-CLI 0.25.0 auf
`develop` nach `37ca56c`, ein Worker, ein Paket, Add-ons aus, Einzelläufe
(zwei Durchgänge, Abweichung bis 10 %).

| Suchweg | Bereich | Dauer | Schritte/s |
|---|---|---|---|
| brute-force/direct | 1–20.000 / 1–40.000 | 0,31 / 1,25 s | ≈ 1,2·10⁹ |
| brute-force/side-pairs | 1–30.000 / 1–60.000 | 0,39 / 1,54 s | ≈ 8,7·10⁸ |
| euclid/side-pairs | 1–10⁶ / 1–10⁷ | 0,21–0,25 / 3,9–4,2 s | ≈ 8,6–10·10⁷ |
| gaussian/direct | 1–10⁶ / 3·10⁶ / 10⁷ / 3·10⁷ | 0,35 / 1,20 / 4,59 / 15,4 s | siehe unten |
| gaussian/side-pairs | 1–10⁶ / 1–10⁷ | 0,44–0,45 / 5,5–5,7 s | 4,7 → 6,5·10⁷ |
| euclid/direct | 1–10⁷ | 41,9–43,4 s | 8,6·10⁶ (anderes Kostenmodell) |

Brute Force und Euklid SidePairs zeigen bei beiden Größen dieselbe Rate; dort
beschreibt das Modell die Arbeit. Bei Gauß steigt die Rate mit x, weil die
Erzeugung der Partner (Sieb, Faktorisierung, Gaußsche Teiler) je Kante a anfällt.

**Gauß direct** bekommt deshalb einen Anteil je Kante und einen je Schritt.
Ausgeglichen über die vier Messpunkte (je zwei Läufe, relative kleinste Quadrate):

```latex
t(x) \approx \alpha\,x + \beta\,(P_G + T_G), \quad
\alpha \approx 1{,}96\cdot10^{-7}\,\text{s} \;(5{,}1\cdot10^{6}\ \text{Kanten/s}), \quad
\beta \approx 2{,}07\cdot10^{-8}\,\text{s} \;(4{,}8\cdot10^{7}\ \text{Schritte/s})
```

| x | gemessen | Modell | Anteil je Kante |
|---|---|---|---|
| 10⁶ | 0,353 s | 0,356 s | 55 % |
| 3·10⁶ | 1,204 s | 1,195 s | 49 % |
| 10⁷ | 4,585 s | 4,551 s | 43 % |
| 3·10⁷ | 15,42 s | 15,54 s | 38 % |

Bei 10⁶ zählt die Filterstatistik 20,5 Mio. Masken und 10,3 Mio. Skalierungen
für 1,7 Mio. behaltene Partner; diese Erzeugung steckt im Anteil je Kante. Mit
wachsendem x überwiegen die Paarprüfungen.

**Probe an einem echten Lauf:** brute-force/direct von 20 Mio. bis 100 Mio. mit
10 Workern ergibt nach Modell und Rate

```latex
1{,}19\,(10^{16} - 4\cdot10^{14}) \,/\, (1{,}2\cdot10^{9}\cdot 10) \approx 9{,}5\cdot10^{5}\,\text{s} \approx 11\ \text{Tage};
```

die Restzeitanzeige der GUI nannte im selben Lauf „noch ca. 251h“ (10,5 Tage).

## Suchraumleistung

**Begriff:** Eine Kantenkombination (Spitzname Zuckerwürfel, ZW) ist eine Wahl
1 ≤ c < b < a ≤ x, gleich ob ein Suchweg sie prüft oder mathematisch ausschließt.
Sie ist weder Ziegel noch Prüfschritt. Ihre Zahl hängt nur vom Bereich ab:

```latex
N(x)=\binom{x}{3}=\frac{x(x-1)(x-2)}{6}, \qquad N(L,U)=\binom{U}{3}-\binom{L-1}{3}
```

Die Suchraumleistung ist die Zahl der in einer Sekunde abgearbeiteten
Kantenkombinationen, kurz Kombinationen/s (ZW/s). Sie zerfällt in die Rate des
Rechners und die mathematische Reduktion des Suchwegs:

```latex
v_{\mathrm{ZW}}(x)=\frac{N(x)}{t(x)}=r\cdot\frac{N(x)}{S(x)}
```

mit r = Schritte/s (Hardware und Implementierung, annähernd konstant) und
S = Schritte des Suchwegs. Kombinationen je Schritt bei x = 10⁷:

| Suchweg | N/S |
|---|---|
| Brute Force direct | 1,4·10⁶ |
| Brute Force SidePairs | 4,4·10⁶ |
| Euklid/Gauß SidePairs | 4,6·10¹¹ |
| Gauß direct | 1,3·10¹² |

**Messwerte** (Messung oben, ein Worker):

| Suchweg | Bereich | Dauer | Kombinationen/s |
|---|---|---|---|
| brute-force/direct | 1–20.000 / 1–40.000 | 0,31 / 1,25 s | 4,3·10¹² / 8,5·10¹² |
| brute-force/side-pairs | 1–30.000 / 1–60.000 | 0,39 / 1,54 s | 1,2·10¹³ / 2,3·10¹³ |
| euclid/side-pairs | 1–10⁶ / 1–10⁷ | 0,23 / 4,05 s | 7,3·10¹⁷ / 4,1·10¹⁹ |
| gaussian/direct | 1–10⁶ / 10⁷ / 3·10⁷ | 0,353 / 4,59 / 15,4 s | 4,7·10¹⁷ / 3,6·10¹⁹ / 2,9·10²⁰ |
| gaussian/side-pairs | 1–10⁶ / 1–10⁷ | 0,445 / 5,6 s | 3,8·10¹⁷ / 3,0·10¹⁹ |
| euclid/direct | 1–10⁷ | 42,6 s | 3,9·10¹⁸ |

**Einordnung:**

- Die Kennzahl ist keine Hardwareleistung und nicht konstant. N wächst mit x³, die
  Schritte mit x² (Brute Force) bzw. etwa x^1,2 (Euklid, Gauß). Brute Force gewinnt
  daher linear mit x (v ≈ 0,14·r·x), Gauß direct mit etwa x^1,8; zwischen 10⁶ und 3·10⁷
  steigt sie bei Gauß um den Faktor 600.
- Vergleichbar sind Werte nur bei gleichem Bereich, Suchziel (primitive Ziegel),
  Suchweg mit Optionen, Rechner, Workerzahl und Zeitmessung (hier: Lauf ohne
  Datenbank, Add-ons aus). Bei gleichem Bereich ist das Verhältnis zweier
  Suchraumleistungen das umgekehrte Verhältnis ihrer Laufzeiten.
- Schritte/s bleibt die Messgröße für die Prognose. Eine Geschwindigkeitsfunktion
  folgt nur über das Schrittmodell, etwa für Gauß direct
  ```latex
  v_{\mathrm{ZW}}(x)=\frac{\binom{x}{3}}{\alpha x+\beta\,(P_G+T_G)}
  ```
  und liefert damit keine eigene Prognose, aber eine anschauliche Zielgröße:
  mit 10 Workern bis 10⁹ ≈ 2·10²⁴, bis 10¹² ≈ 8·10²⁹ Kombinationen/s.

## Hochrechnung

**Verfahren:** Bis 10⁸ sind die Schritte gezählt, darüber rechnet
[`hochrechnung.py`](hochrechnung.py) aus den beiden größten Stützstellen weiter.
Die Zählgrößen wachsen nicht mit festem Exponenten: Die Steigung in x fällt
(Gauß direct 1,26 → 1,20, Euklid 1,30 → 1,21), der Exponent in ln x steigt
(Gauß 2,5 → 3,3). Daraus folgt eine Klammer:

```latex
x\,\frac{v_1}{x_1}\Bigl(\frac{\ln x}{\ln x_1}\Bigr)^{q}
\;\le\; v(x) \;\le\;
v_1\Bigl(\frac{x}{x_1}\Bigr)^{s}
```

mit s und q aus den Stützstellen 3·10⁷ und 10⁸. Die Partnerzahl einer Kante folgt
etwa d(a²); nach dem Mittelwertsatz für multiplikative Funktionen wächst T daher
asymptotisch wie x·(ln x)⁸ (d(p²)² = 9, Abschätzung [CA]). Bis 10¹² wirken praktisch
noch die niedrigen Glieder; der Exponent q steigt deshalb weiter und die Klammer bleibt gültig.

**Rückwärtsprobe:** Aus 3·10⁵/10⁶ gerechnet enthält die Klammer die gezählten Werte
bei 10⁷ und 10⁸; das Mittel liegt bei 10⁸ um +3,7 % (P + T) bzw. +1,1 % (Gauß direct)
daneben. Aus 3·10⁷ vorhergesagt lag 10⁸ bei P + T = 5,79–5,89·10⁹ (gezählt 5,82·10⁹)
und G = 1,94–1,97·10⁹ (gezählt 1,96·10⁹).

**Zeiten** mit 10 Workern, ideal skaliert. Spanne = Klammer der Schritte und bei
Euklid die Ratenspanne 8,6–10·10⁷/s; bei Brute Force sind die Schritte praktisch
exakt (≈ 1,19·x² bzw. 0,375·x²), die Unsicherheit liegt in der Rate (±10 %).

| x | BF direct | BF SidePairs | Euklid SidePairs | Gauß direct |
|---|---|---|---|---|
| 10⁷ | ≈ 2,8 h | ≈ 1,2 h | < 1 s | < 1 s |
| 10⁸ | ≈ 12 Tage | ≈ 5 Tage | 6–7 s | ≈ 6 s |
| 10⁹ | ≈ 3,1 Jahre | ≈ 1,4 Jahre | 1,5–1,8 min | 80–82 s |
| 1,75·10⁹ (maxA) | ≈ 10 Jahre | ≈ 4 Jahre | 3–3,5 min | ≈ 2,5 min |
| 3,04·10⁹ (`maximumEdge`) | ≈ 29 Jahre | ≈ 13 Jahre | 5,5–7 min | ≈ 5 min |
| 10¹⁰ | ≈ 310 Jahre | ≈ 140 Jahre | 22–29 min | 18–20 min |
| 10¹¹ | ≈ 31.000 Jahre | ≈ 14.000 Jahre | 5–8 h | 4–5 h |
| 10¹² | ≈ 3 Mio. Jahre | ≈ 1,4 Mio. Jahre | 3–5 Tage | 2–3 Tage |

maxA ist das Ende des Profils `maxA-Release` (1.753.413.056). Die Spanne wächst mit dem Abstand zur letzten Zählung: ±2 % bei 10⁹, ±10 % bei
10¹¹, ±20 % bei 10¹². Nicht enthalten sind Änderungen der Rate selbst (Cache,
Speicher, Sieb über größere Primzahlen); dafür fehlen Messungen über 3·10⁷.

**Grenzen des Core:** Quadratsummen sind `UInt64`, die größte Kante ist daher
`maximumEdge` ≈ 3,04·10⁹. Ab 10¹⁰ sind die Zeilen eine Rechnung über den Suchraum,
kein heute ausführbarer Lauf. Bei SidePairs dürfte zudem eher der Speicher der
Seitenpaartabelle die Grenze sein als die Zeit. Gauß direct hält je Bereich nur
die Partner einer Kante und ist damit für große x der günstigste Weg.

## Grenzen und offene Schritte

1. Parität, Residuen, `lowerBound` und `minEdge` als Dichten ins Modell aufnehmen
   und mit `--filter-stats` gegenprüfen.
2. Kostenmodell für Euklid direkt ergänzen; bei Gauß SidePairs den Anteil je Kante wie bei Gauß direct bestimmen.
3. Raten über 3·10⁷ messen (bis `maximumEdge`), damit die Hochrechnung nicht nur
   die Schritte, sondern auch die Rate absichert.
4. Mehrere Worker messen statt ideal skalieren.

Später andocken: eine reine Funktion je Suchweg-Typ (wie Optionsachsen und
Filterzählergruppen), die vor dem Start Schritte vorausberechnet; das wäre eine
Core-Änderung.
