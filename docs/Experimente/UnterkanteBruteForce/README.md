# Dynamische Unterkante bei Brute Force

## Herleitung

Für die größere Kathete a und ihren Partner x ist die ganzzahlige Diagonale
mindestens a + 1. Damit gilt x² ≥ 2a + 1. Die erste mögliche Kathete ist
`floor(sqrt(2a)) + 1`. Das strikte Plus eins ist auch bei quadratischem
Wurzelargument nötig. Bei a = 8 scheidet x = 4 aus, bei a = 4 bleibt x = 3.

Direkt müssen sowohl b als auch c zu a passen. Beide Schleifen nutzen daher
denselben Start, mindestens `minEdge` und höchstens a für ein leeres Intervall.
Das gilt auch für skalierte Ziegel. SidePairs nutzt die Schranke beim Erzeugen
der Paare. Die ausgeschlossenen Werte entfallen vor der Kandidatenzählung.
Die nachträgliche Zählung übersprungener ungerader b beginnt ebenfalls dort.

Bei ungeradem a ist die Diagonale ungerade, also mindestens a + 2.
Die zweite Variante verwendet deshalb `floor(sqrt(4a + 3)) + 1` für ungerade a.
Vor der Partnerwahl steht die Teilbarkeit beider Kanten durch vier nicht fest.
Euklid und Gauß erzeugen bereits gültige Paare. Die Schranke spart dort keine
Prüfung eines ungültigen Paars. Eine Untergrenze für skalierte Kanten direkt
auf primitive Erzeuger anzuwenden könnte gültige Skalierungen verlieren.

## Messung am 17.12.2026

MacBookPro18,1, 10 Kerne, macOS 27.2.1, Release, ein Worker, Bereichsgröße
20.000, Fortschritt und Tripelzahl an, Paritäts- und Residuenfilter aus.
Kandidaten separat mit Filterstatistik gezählt. Zeiten ohne Filterstatistik,
je Reihe Median aus zwölf Läufen nach Aufwärmen, jede Startreihenfolge zweimal.
Reihe 3 prüft die vereinfachte Basisformel im übernommenen Code.

| Suchweg und Bereich | Variante | Kandidaten | Reihe 1 (ms) | Reihe 2 (ms) | Reihe 3 (ms) |
| --- | --- | ---: | ---: | ---: | ---: |
| Direkt 1–15.000 | Referenz | 207.256.458 | 168,5 | 168,5 | 168 |
| Direkt | Basis | 202.808.447 | 165 | 165 | 165 |
| Direkt | Parität | 202.189.634 | 165 | 165 | 164 |
| SidePairs 1–20.000 | Referenz | 149.995.000 | 172,5 | 170,5 | 171 |
| SidePairs | Basis | 148.002.401 | 146 | 144 | 146 |
| SidePairs | Parität | 147.450.083 | 168,5 | 167 | 169 |

Alle Varianten liefern direkt 24 Ziegel, bei SidePairs 29 Ziegel und 23.569
Tripel. Die Basis spart direkt rund 2 %, bei SidePairs rund 15 % Laufzeit.
Bei SidePairs sinkt die Kandidatenzahl nur um 1,33 %. Die Ursache des größeren
Zeitgewinns ist offen. Die Messung gilt für diese Builds und Eingaben.
Die einfache Basis wird für beide Wege übernommen.

## Wiederholen

1. Das Scheme `EulerZiegelCLI (Release)` für den Stand `d8f993f`, den
   übernommenen Stand und die Paritätsvariante jeweils in Release bauen.
   Pro Variante den gesamten Release-Produktordner separat halten.
2. Für die Paritätsvariante in `firstPartner` vor der Rückgabe
   `let h = a & 1 == 1 ? 2 : 1` setzen und als Wurzelargument
   `UInt64(h * (2 * a + h) - 1)` verwenden. Für die ursprüngliche Basis
   denselben Ausdruck mit konstantem `h = 1` verwenden.
3. `python3 docs/Experimente/UnterkanteBruteForce/unterkante-vergleich.py ref/eulerziegel basis/eulerziegel paritaet/eulerziegel`
   mit den jeweiligen Binärpfaden ausführen. Das Skript vergleicht vor der
   Messung alle sechs Suchwege und bei Brute Force alle vier Filterkombinationen.
   Es prüft leere Intervalle, den Grenztreffer bei 240 mit Mindestkante 44
   und dessen Ausschluss bei 45, getrennte Bereiche sowie 1–2.000.
   Tripelzahlen werden je Suchweg gegen die Referenz geprüft.
