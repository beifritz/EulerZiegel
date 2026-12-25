# Fortschrittskosten bei Euklid SidePairs – 18.12.2026

## Versuchsaufbau

Ausgangsstand `13d74b3`, Release-CLI, MacBookPro18,1 mit zehn aktiven Kernen,
macOS 27.2.1. Die Läufe verwenden keine Datenbank. Das
[Messskript](EuclidFortschritt.py) ist aus dem Projektverzeichnis aufzurufen.
Eine vor und nach dem Umbau identische Referenzablage für die Listen verwenden.

```sh
python3 docs/Experimente/EuclidFortschritt/EuclidFortschritt.py /Pfad/zur/Release-CLI/eulerziegel /tmp/ez-vergleich vorher
# Nach dem Umbau die CLI in Release neu bauen.
python3 docs/Experimente/EuclidFortschritt/EuclidFortschritt.py /Pfad/zur/Release-CLI/eulerziegel /tmp/ez-vergleich nachher
```

Der Hauptvergleich nutzt `Profiles/CLI-Release/100mil-Release.json --tune`, Generator
mn, Reservierung 4, zehn Worker und 1.000 Pakete zu 100.000 Kanten. Gemessen
wird die von der CLI ausgegebene Dauer in Sekunden. Reihenfolge aus, an,
an, aus. Die Workerreihe verwendet aus Zeitgründen 10 Mio. Kanten und dieselbe
Paketgröße, je ein Lauf aus und an. Die direkte Gegenprobe läuft im Skript
nur mit der Kennung `nachher`. Alle Vergleiche prüfen die vollständige sortierte
Ausgabe mit `--all` und die Tripelzahl gegen die erste Liste derselben Obergrenze.
Die Ausgabeformatierung muss für diesen Textvergleich identisch bleiben.

## Ursache

Jedes Paket durchläuft die ganze vorbereitete Liste primitiver Paare.
Der Aufruf von `hooks.step` liegt vor der Prüfung der oberen Kantengrenze.
Bei aktivem Fortschritt aktualisierte jeder Worker alle 256 Paare den
gemeinsamen Stand unter `NSLock`. Das Intervall der Terminalausgabe
begrenzt die Häufigkeit dieser Schreibzugriffe nicht.

Separate Diagnose am Ausgangsstand in `EulerCore.Progress.update`: zuerst
`lock.try()`, bei Misserfolg mit `ContinuousClock` die Zeit bis zur Rückkehr
von `lock.lock()` messen. Zähler und Zeiten unter der Sperre summieren und
in `ended()` ausgeben. Diese temporäre Instrumentierung beeinflusst das
Timing und war bei den regulären Messungen entfernt.

| Kanten | Worker | Aufrufe von update | Sperre belegt | Wartezeit aller Worker |
|---|---:|---:|---:|---:|
| 10 Mio. | 1 | 698.000 | 1 | 0,000017 s |
| 10 Mio. | 10 | 698.000 | 152.405 | 1,943 s |
| 100 Mio. | 10 | 69.771.000 | 18.504.988 | 271,163 s |

Die Wartezeiten überlappen sich. Ihre Summe ist keine Wanduhrdauer.
Bei 100 Mio. dauerte der instrumentierte Lauf 47,970 s.

## Varianten

- A prüft in jeder Iteration, ob eine Meldung fällig ist. Alle 65.536 Paare
  ruft sie `step` auf, sonst `checkpoint`. Letzterer prüft alle 256 Paare
  den Abbruch.
- B prüft zuerst den 256er-Takt. Nur dann entscheidet sie zwischen `step`
  und `checkpoint`. Der Abbruchtakt ist auch hier unverändert.
- C lagert diese Entscheidung in eine nicht eingebettete Funktion aus.

Der größere Abstand ergibt bei 100 Mio. rechnerisch 273 statt 69.768
Schleifenmeldungen je Paket. Mit Start, Abschluss durch den Hook und
Abschluss durch den Executor sind das 276.000 statt 69.771.000 Aufrufe
von `update`. Bei kurzen Listen gibt es gegebenenfalls nur Start und Ende.

| 100 Mio. | Aus 1 | An 1 | An 2 | Aus 2 |
|---|---:|---:|---:|---:|
| Ausgang | 10,992 | 46,293 | 46,139 | 10,178 |
| A | 12,766 | 12,710 | 12,679 | 12,845 |
| B | 12,689 | 12,815 | 12,565 | 12,648 |
| C | 11,026 | 10,527 | 10,594 | 11,184 |

C wählt dieselben Zeitpunkte wie B. Der Aufruf von `reportStep` alle 256
Paare bleibt mit `@inline(never)` außerhalb des eingebetteten Schleifencodes.
In der untersuchten Release-Binärdatei zeigt `otool -tvV` Aufrufe für die
Laufzeit-Hooks, keinen Aufruf der NoHooks-Spezialisierung. Die beobachteten
[Laufzeitniveaus](../EuclidSidePairsLaufzeitniveaus/README.md) sind ein Grund, die
Variante bei Compilerwechsel erneut zu messen.

Bei eingeschaltetem Fortschritt entfielen im Ausgangsstand 1,204 und 1,173 s
auf die Vorbereitung, 45,089 und 44,966 s auf die Suche. Bei C waren es
1,158 und 1,178 s für die Vorbereitung, 9,369 und 9,416 s für die Suche.
Ohne Fortschritt gibt die CLI nur die Gesamtdauer aus.

| Worker bei 10 Mio. | Ausgang aus | Ausgang an | C aus | C an |
|---:|---:|---:|---:|---:|
| 1 | 1,873 | 1,924 | 1,850 | 1,868 |
| 2 | 1,116 | 1,208 | 1,177 | 1,190 |
| 5 | 0,675 | 0,731 | 0,651 | 0,621 |
| 10 | 0,548 | 0,775 | 0,494 | 0,474 |

## Ergebnis und Grenzen

Mit Fortschritt sank der Mittelwert bei 100 Mio. von 46,216 auf 10,561 s
(rund 77 % weniger). Ohne Fortschritt stieg er von 10,585 auf 11,105 s
(rund 5 %). Zwei Messungen je Einstellung erlauben keine Aussage über
kleine Unterschiede. Insbesondere belegen sie keinen Geschwindigkeitsvorteil
durch das Einschalten der Anzeige. Die Variante C hält die Suchschleife kurz
und beseitigt die hohe Zahl konkurrierender Aktualisierungen.

Gegenproben mit Variante A und CLI-Standardoptionen: Gauß direkt bis
100 Mio. 8,688 s an und 8,431 s aus, Euklid direkt bis 10 Mio. 20,011 s
an und 19,144 s aus. Die kompletten Listen und Tripelzahlen stimmten
für jede Obergrenze in allen Varianten und Gegenproben überein. Bei 100 Mio.
waren es 1.884 Ziegel und 231.918.559 Tripel, bei 10 Mio. 704 Ziegel und
20.107.366 Tripel. Keine separaten GUI-Zeitmessungen.

## Folgeexperiment am 18.12.2026 – Meldebudget im Hook

Vergleich mit `edc6f53` (Variante C) auf demselben Rechner. Der Suchweg
meldet nur noch Index und Schrittzahl. `RuntimeHooks` prüft weiterhin alle
256 Schritte den Abbruch. Bei aktiviertem Fortschritt berechnet
`AddOns.Progress` beim ersten Schritt je Paket die Bitmaske für höchstens
256 Zwischenstände. Das entspricht zusammen mit dem Abbruchtakt einem
Abstand von mindestens 256, aufgerundet zur nächsten passenden Zweierpotenz.
Die Abschlussmeldung ist davon unabhängig. Die Maske gehört jeweils einem
synchron bearbeiteten Paket, es gibt keine zusätzliche gemeinsame Sperre.

[Messskript](EuclidFortschritt.py) wie oben mit demselben neuen Messordner
und den Kennungen `vorher` und `budget` ausführen. Euklid SidePairs,
100 Mio. Kanten, zehn Worker, 1.000 Pakete zu 100.000 Kanten. Dauer in Sekunden.

| Variante | Aus 1 | An 1 | An 2 | Aus 2 |
|---|---:|---:|---:|---:|
| C, fester Abstand 65.536 | 10,769 | 10,766 | 10,826 | 10,446 |
| Hook, hier Abstand 131.072 | 10,620 | 10,755 | 10,072 | 10,051 |

| Worker bei 10 Mio. | C aus | C an | Hook aus | Hook an |
|---:|---:|---:|---:|---:|
| 1 | 1,981 | 1,982 | 1,936 | 1,878 |
| 2 | 1,202 | 1,246 | 1,229 | 1,177 |
| 5 | 0,720 | 0,720 | 0,662 | 0,663 |
| 10 | 0,549 | 0,546 | 0,511 | 0,522 |

Gegenproben mit `--ranges 1-N --algo A --mode M --workers 10 --range-size 100000 --all --progress on`
und Standardoptionen. Je Suchweg Reihenfolge C, Hook, Hook, C.
Bei Brute Force ergibt sich nur ein Paket. Alle Zeiten in Sekunden.

| Suchweg | N | C 1 | Hook 1 | Hook 2 | C 2 |
|---|---:|---:|---:|---:|---:|
| Gauß direkt | 10.000.000 | 0,802 | 0,711 | 0,672 | 0,689 |
| Gauß SidePairs | 10.000.000 | 0,919 | 0,905 | 0,853 | 0,932 |
| Euklid direkt | 2.000.000 | 2,384 | 2,357 | 2,400 | 2,404 |
| Brute Force direkt | 30.000 | 0,689 | 0,691 | 0,689 | 0,688 |
| Brute Force SidePairs | 30.000 | 0,383 | 0,385 | 0,384 | 0,384 |

Die vollständigen Listen und alle ausgegebenen Tripelzahlen stimmen je
Vergleich überein. Mit Fortschritt bei 100 Mio. betrug der Mittelwert
10,796 s für C und rund 10,414 s für den Hook. Die wenigen Wiederholungen
belegen keinen Geschwindigkeitsgewinn. Sie zeigen keine Rückkehr der
hohen Fortschrittskosten. Der gemeinsame Hook ersetzt die Sonderregel.
