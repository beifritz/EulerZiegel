# Forschungslog

Datierte Kurzeinträge zu Experimenten, Messungen und mathematischen Beobachtungen,
neueste oben. Ausführliche Auswertungen und Skripte stehen im [Experimentverzeichnis](Experimente/README.md).
Codeänderungen und Entscheidungen stehen im [Changelog](../CHANGELOG.md), offene
Aufgaben in den [ProjectNotes](ProjectNotes.md).

Beobachtungen gelten für die genannten Grenzen und Builds; sie sind keine Beweise.
Ältere Messwerte sind nicht automatisch Messwerte des aktuellen Core.

## 2026-12-31 – Teilerverfahren als Suchweg `divisor/direct`

- Variante C2 im Core ([Suchweg im Core](Experimente/Teilerverfahren/README.md#suchweg-im-core)):
  bis 10⁸ dieselben 1.884 Ziegel wie `gaussian/direct`. Ein Worker 40,9 s gegenüber 59,2 s,
  `--tune` 6,6 s gegenüber 9,5 s (M1 Pro, Release); C++-Prototyp 37,1 s.
- Swift-Lehren aus der Optimierung (bis 10⁷ von 16,3 über 4,27 auf 2,72 s): Hilfen mit `inout`
  auf Eigenschaften statisch halten, Puffer als Zeiger statt Arrays, Schranken im Elternknoten
  prüfen. Divisionen durch Produkte zu ersetzen brachte kaum etwas; Restfilter vor dem Quadrattest
  und Paritätsregel für die 2 ohne messbaren Gewinn.

## 2026-12-31 – Teilerverfahren, Trefferprognose ohne Zeitgewinn

- Teilerverfahren ([Experiment](Experimente/Teilerverfahren/README.md)): Jeder primitive Ziegel hat
  genau ein Paar gerader Kanten u, v. Die ungerade Kante folgt aus den Teilern d von m² mit
  u = 2^s·m als w = |d − (u/2)²/d|. Gemeinsame ungerade Primfaktoren von u und v dürfen nur
  vollständig auf einer Seite liegen; das sichert die Primitivität vor dem Quadrattest.
  C++-Prototyp bis 10⁸: 1.884 Ziegel, gleich wie `Daten/dev.sqlite`, 1.127 Grenzen von N(X) bestätigt.
- Ein Worker, Ausgabe aller Ziegel: Teiler 10,5 s, `gaussian/direct` 61,9 s (Faktor 5,9),
  bis 2·10⁷ Faktor 6,3. Primfaktoren je Grundfläche statt über eine Siebtabelle mit X/4 Einträgen
  zu zerlegen, sparte 33 %. Offen: Pakete nach größter Kante, weil auch w die größte sein kann.
- Ganzzahliger Quadrattest nötig: `sqrt(double)` kann ab Quadratsummen über 2⁵³ (Kanten ab
  etwa 9,5·10⁷) ein Quadrat verfehlen.
- Trefferprognose (Gauß direkt bis 3·10⁷, Pakete zu 250 Kanten, lokale Ablage außerhalb des Repos):
  Mit Paketzeiten werden die 80-%-Intervalle für das nächste Trefferpaket nur 1 % schmaler als
  aus der Funddichte allein (beide 141 von 175). Die Trefferchance steigt beim Warten nicht
  verlässlich. Fibonacci- und Goldener-Schnitt-Muster in Fundabständen liegen im Rahmen
  lokaler Zufallsmischungen.
- c/b ist um 0,5 nicht spiegelsymmetrisch: Median 0,4997, aber 190 zu 285 Ziegel in den
  Randklassen (7.045 Ziegel aus `Daten/dev.sqlite`). Kein primitiver Ziegel erfüllt a = b + c,
  weil a + b + c ungerade ist.

## 2026-12-29 – Ecke des kleinsten Ziegels: schräge Fläche kein Heron-Dreieck

- Holzmodell der Ecke 240 × 117 × 44 (README): Die Flächendiagonalen 267, 244 und 125 bilden die
  schräge Fläche. Nach dem Satz von de Gua ist ihr Flächenquadrat die Summe der Quadrate der drei
  rechtwinkligen Flächen: 14.040² + 5.280² + 2.574² = 231.625.476, kein Quadrat (F ≈ 15.219,3).
  Die Fläche ist also nicht ganzzahlig. Offen: ob das für primitive Ziegel allgemein gilt.
- Messung: Gauß direkt bis 10⁸ mit `--tune` (10 Worker, Paketgröße 100.000), Release, MacBookPro18,1:
  1.884 Ziegel in 9,9 s (10,09 Mio. Kanten/s). Zählwerte N(X) bis 10⁹ aus der Dev-Datenbank im README.

## 2026-12-28 – Laufzeitwächter: Ausrichtungseffekt bei Brute Force SidePairs

- M21: `testBruteForceSidePairsParityResidues` 0,30 s statt 0,175 s (+72 %, Streuung unter 0,3 %),
  die übrigen 29 im Rahmen. Bisect: 0,174 s bis `dce082c`, 0,301 s ab `c8ce6c7` (K6/K7, zwei
  ungelesene Fortschrittsfelder entfernt, ohne Bezug zum Hotpath).
- Die Spezialisierung `FindPairs.run<NoHooks, ProfileMinimum, NoOddPairs, SquareResidues>` ist in
  beiden Builds Byte für Byte gleich (552 Zeilen). Sie beginnt nur bei `0x9f88` statt `0xa5c4`,
  liegt also 4 Byte versetzt zu den 16- und 64-Byte-Grenzen. Gleiche Spezialisierungen in beiden Builds.
- `-Xllvm -align-loops=32/64` änderte nichts. `-Xllvm -align-all-functions=6` (Funktionen auf
  64 Byte): 0,175 s, alle 30 Wächter im Rahmen. Entscheidung [VI]: Schalter am Target `EulerZiegelCore`.
- Den geänderten Schalter übernahm ein inkrementeller Build nicht (113 von 1459 Funktionen
  ausgerichtet), erst ein frischer `-derivedDataPath` (1459 von 1459). Nach Änderungen an
  `OTHER_SWIFT_FLAGS` daher frisch bauen, bevor gemessen wird.

## 2026-12-26 – Laufzeitwächter: Brute Force mit Add-ons langsamer

- M19 Schritt 1: Schema `EulerZiegelPerformance` auf MacBookPro18,1 gegen die XCTest-Baselines,
  28 von 30 im Rahmen. `testBruteForceDirectAddOns` 0,214 s statt 0,169 s (+27 %),
  `testBruteForceSidePairsAddOns` 0,225 s statt 0,170 s (+33 %), Streuung unter 0,5 %.
  Ohne Add-ons und mit Filterstatistik unverändert.
- Bisect über `Sources/Core` von `afa07d9` (0.7.0, alle grün) bis `develop`, Maß
  „mit Add-ons / ohne“ bei Brute Force direkt: 1,00 bis `2cf8fb3`, 1,49 ab `ff277b6`.
  Ursache: `hooks.checkpoint` je Schritt der b-Schleife (direkt auch der c-Schleife), damit
  ein Stop innerhalb großer Kanten greift. Mit Abbruch-Add-on bleibt dort ein werfender
  Aufruf in der innersten Schleife, auch wenn nur jeder 256. Schritt prüft.
- Behoben: Brute Force direkt mit Add-ons 0,214 → 0,167 s, SidePairs 0,225 → 0,170 s; ohne
  Add-ons unverändert, alle 30 Messungen im Rahmen. Kein Erfolg brachten Blöcke zu 256 über
  Closures (SidePairs 0,53 s, auch ohne Add-ons), ausgeschriebene Blöcke (direkt ohne Add-ons
  0,205 s) und ein schleifeninvarianter Schalter (0,201 s, kein Loop Unswitching). Untergrenze
  ohne jede Prüfung in b und c: 0,167 s; `partner` kostete etwa 18 %, `checkpoint` in c etwa 8 %.

## 2026-12-26 – Paketzeiten: Ziegel/s je Suchweg über a

[Experiment Paketzeiten](Experimente/Paketzeiten/README.md): Rechenzeit je Paket in
`package_times`, alle sechs Suchwege bis 10⁶, Euklid SidePairs und Gauß bis 10⁸ (M1 Pro, 8 Worker).
Ziegel/s fällt überall mit a. Bei Euklid und Gauß nur durch die sinkende Funddichte (Kanten/s
konstant 0,6–1,7 Mio. je Worker), bei Brute Force zusätzlich durch Kanten/s ∝ 1/a. Bei 10⁸ je
Worker: Gauß direkt 14 Z/s, Gauß SidePairs 12 Z/s, Euklid SidePairs 9 Z/s. Die Paketgröße wirkt
auf Kanten/s (10⁴ statt 10⁶ kostet bei Euklid SidePairs fast die Hälfte).

## 2026-12-26 – Reichweite der Referenzprüfung

Brute Force direkt ohne Vorfilter (Release-CLI 0.40.0, MacBookPro18,1 mit M1 Pro, `--tune`,
ohne Ablage) von 1 bis X: 0,06 s bei 16.000, 2,4 s bei 128.000, 9,6 s bei 256.000 und
152 s bei 1 Mio. (242 Ziegel). Die Dauer wächst etwa mit X² (Exponent ≈ 2,0 zwischen
256.000 und 1 Mio.), nicht mit X³: Je größter Kante prüft der Weg die Paare (b, c) nur bis
zum Quadrattest. Näherung t(X) ≈ 152 s · (X / 10⁶)²; ein Bereich [X₁, X₂] kostet
t(X₂) − t(X₁). Eine Nacht von 10 h reicht damit für die Referenz von 1 bis etwa 15 Mio.;
ab dort verdoppelt eine weitere Nacht nur noch X² (15 → 22 Mio.). Für das
[Qualitätssiegel](Entwuerfe/Qualitaetssiegel.md) heißt das: Stufe 4 ist bis etwa 10⁷
erreichbar, darüber bleibt Stufe 3 die höchste eigene Stufe.

## 2026-12-23 – Suchraum und Prüfschritte je Suchweg

Bis x = 10⁷ umfasst der Suchraum C(x,3) ≈ 1,7·10²⁰ Tripel. Brute Force direct prüft
1,2·10¹⁴ Quadrate, Brute Force SidePairs 3,8·10¹³, Euklid und Gauß nur 3,6·10⁸
(Paare plus Tripelprüfungen). Das Zählmodell trifft die Filterstatistik von Brute
Force exakt (207.256.458 Kandidaten bei 1–15.000). Mit den gemessenen Raten
(MacBookPro18,1, ein Worker: Brute Force ≈ 1,2·10⁹ bzw. 8,7·10⁸, Euklid SidePairs
≈ 9·10⁷ Schritte/s) sagt es für Brute Force direct 20–100 Mio. mit 10 Workern
≈ 11 Tage voraus; die GUI nannte 10,5 Tage. Hochgerechnet bis 10⁹: Brute Force
direct ≈ 3 Jahre, Euklid SidePairs 1,5–1,8 min. Gauß direct prüft dank der Teilbarkeit
primitiver Ziegel nur etwa ein Drittel der Schritte (exakt gegen die Filterstatistik);
seine Laufzeit folgt t ≈ 1,96·10⁻⁷ s·x + 2,07·10⁻⁸ s·Schritte auf 1 % bis 3·10⁷,
hochgerechnet ≈ 80 s bis 10⁹. Zählung bis 10⁸ und Hochrechnung bis 10¹² mit Klammer aus
konstanter x-Steigung (oben) und konstantem ln-x-Exponenten (unten); die Klammer enthielt in
Rückwärtsproben über zwei Dekaden stets den gezählten Wert. Bei 10¹² mit 10 Workern: Gauß
direct 2–3 Tage, Euklid SidePairs 3–5 Tage, Brute Force ≈ 10⁶ Jahre (jenseits von
`maximumEdge` ≈ 3·10⁹, also reine Suchraumrechnung). Als suchwegübergreifende Kennzahl
dient die Suchraumleistung in Kantenkombinationen/s: bei 10⁷ und einem Worker Euklid SidePairs
4,1·10¹⁹, Gauß direct 3,6·10¹⁹, Euklid direct 3,9·10¹⁸; sie wächst bei Gauß direct von 10⁶ bis
3·10⁷ um den Faktor 600 und ist daher nur bei gleichem Bereich vergleichbar.
[Zählmodell, Messung und Hochrechnung](Experimente/Suchraumanalyse/README.md).

## 2026-12-22 – Lange Läufe neben Xcode

Auf dem M1 Pro verlängerten zehn Worker unter fortlaufender Last den
Release-Build des Core mit `.userInitiated` um 2,92 bis 4,86 s, mit
`.utility` um 0,28 bis 0,44 s. Vier Worker mit `.userInitiated` erledigten
74 bzw. 78 Aufträge gegenüber 10 bzw. 5 mit zehn Hintergrund-Workern.
Alle vollständigen Scans und Prüfungen stimmten mit der Euklid-Referenz überein.
[Versuchsaufbau, Rohdaten und Grenzen](Experimente/LangeLaeufe/README.md).

## 2026-12-22 – Dauertest der CLI mit Pause und kill -9

Der [Dauertest](Experimente/Dauerlauf/README.md) bestand auf dem MacBookPro18,1 (M1 Pro,
Release, `develop` nach `101a53a`) alle Prüfungen: Brute Force direkt bis 400.000 mit
einer Pause und zwei `kill -9` ergab dieselben 400.000 Kanten und 138 Funde wie der
Kontrolllauf, ohne Lücken oder Überlappung.

## 2026-12-21 – Brute Force bis Kante 1.000.000 auf dem iMac14,2

Alle acht [Nachprüfungen](Experimente/iMac14-2/README.md) bestätigten die 242 primitiven
Ziegel der Euklid-Reihe (Release, Core 0.14.0 Build 19, `806d58120d64`).
Mit vier Workern und Paketgröße 10.000 sank die Dauer ohne `lowerBound` durch
Parität von 379,700 auf 250,678 Sekunden. Mit allen drei Filtern dauerte der
Lauf 223,990 Sekunden, mit `--tune` 197,744 Sekunden. Die Abstimmung änderte
Workerzahl und Paketgröße zugleich (8 und 100). Je Profil eine abgeschlossene
Messung. Der unterbrochene erste Versuch von Profil 05 bleibt unberücksichtigt.

## 2026-12-20 – Feste Kosten je Aufruf und Liefertakt im Core

Einzelne Kantenaufrufe kosten je Suchweg sehr unterschiedlich (MacBookPro18,1, -O, ein
Worker, 2.001 Kanten ab 2.000.000): Euklid direkt 9,4 ms ganz gegen 2,38 s einzeln (Faktor 252),
Euklid SidePairs 1,4 ms gegen 1,74 s (1.257), Gauß direkt 1,0 ms gegen 26 ms (27), Gauß SidePairs
1,3 ms gegen 26 ms (20), Brute Force SidePairs 3,39 s gegen 3,44 s (1,01). Der Workerzeit-Versuch
hatte nur Brute Force gemessen. Folge: Teilstücke wachsen ab einer Kante je Aufruf, bis ein Aufruf
ein Viertel Takt dauert. Mit 1 s Takt und einem Paket: Gauß direkt bis 15 Mio. 7,12 s fest gegen
7,11 s im Takt, Euklid SidePairs bis 20 Mio. 11,40 s gegen 9,29 s, gleiche Ziegel. Einzelmessungen
ohne Wiederholung.

## 2026-12-20 – Zeitgesteuerter Schreibpuffer

Ein [Schreibpuffer in der Versuchsfassung von StoredSearch](Experimente/WorkerzeitAblage/README.md#zeitgesteuerter-schreibpuffer)
bestand Frist ohne Folgelieferung, Pause, Stop, vollen Puffer, Schreibfehler
und SIGKILL für beide Brute-Force-Wege. Bei 1–400.000 und 1 s Liefertakt
senkte eine Speicherfrist von 10 s die Bestandsbereiche von 216 auf 21
(Direkt) bzw. von 94 auf 8 (SidePairs). Dauer und erste Zeile blieben
unverändert. Je Zustand zwei Läufe mit zehn Workern.

## 2026-12-19 – Taktvergleich mit langen Paketen

[64 optimierte Läufe](Experimente/WorkerzeitAblage/README.md#lange-pakete-mit-1-s-und-10-s-takt)
über 1–400.000 in Paketen zu 40.000 lieferten je Weg dieselben 138 Ziegel.
Fest, Einzelkanten, 1 s und 10 s Takt lagen je Zustand innerhalb von 1,4 %
der Gesamtdauer, mit und ohne SQLite. Der 1-s-Takt ergab bis zu 215 statt
10 Bestandsbereiche. Laden blieb unter 1 ms, die Gauß-Prüfung unter 50 ms.
Eine frühere erste Zeile zeigte sich nur bei Direkt mit vier Workern.

## 2026-12-19 – Pause im Taktversuch nach einem Takt

Der [Workerzeit-Versuch](Experimente/WorkerzeitAblage/README.md#pause-innerhalb-eines-pakets)
baut wieder mit Core 0.18.0. Bei 20 ms Takt bestätigte das GUI-Modell
eine Pause innerhalb eines Pakets 1–50.000 nach rund 18–19 ms für
beide Brute-Force-Wege. Während der Pause kam keine Lieferung. Nach
Fortsetzen, Stop und Wiederaufnahme stimmten die 46 Treffer mit der
normalen Suche überein. Zwei Durchläufe, nur GUI-Modell ohne Fenster.

## 2026-12-19 – Teillieferungen vor dem Speichern bündeln

[Identische Teillieferungen in 16 temporären Datenbanken](Experimente/WorkerzeitAblage/README.md#speicherintervalle-mit-identischen-teillieferungen)
ergaben mit einem simulierten 100-ms-Fenster bei 20-ms-Liefertakt direkt
130 statt 605 Bereiche und mit SidePairs 62 statt 268. Die Gauß-Prüfung
bestätigte alle Bereiche. Bei längeren Fenstern stieg die ungesicherte
Kantenzahl deutlich, der Prüflauf profitierte kaum noch. Der Versuch misst
die Ablage separat und enthält keinen Prozessabsturz.

## 2026-12-19 – Workerzeit bis zum GUI-Modell und zur SQLite-Ablage

[32 optimierte Vergleichsläufe](Experimente/WorkerzeitAblage/README.md)
über 1–100.037 lieferten jeweils dieselben 65 Ziegel. Bei zehn Workern und
SQLite verkürzte sich die Zeit bis zur ersten Tabellenzeile im Modell direkt
von 184 auf 133 ms und bei SidePairs von 90 auf 61 ms. Die Gesamtdauer bei
SidePairs stieg dabei von 0,848 auf 0,919 s. Bei vier Workern war die erste
Zeile schon vor dem 100-ms-Takt verfügbar. Stop während einer langen Kante,
Wiederaufnahme, Schreibfehler und abgebrochene Teilprüfung wurden separat
geprüft. Die Messung schließt das Zeichnen des Fensters nicht ein.

## 2026-12-19 – Workerzeit und erste Datenlieferung

Im [optimierten Einzelversuch](Experimente/Workerzeit/README.md) lieferten vier
Brute-Force-Tasks bei großen Kanten im Sekundentakt 46 statt 4 Teilresultate
direkt und 18 statt 4 mit SidePairs. Die längste Lieferpause direkt sank von
rund 20,48 s auf höchstens 1,21 s. Die Gesamtdauer blieb im Direktversuch
nahe 20,5 s. Gemessen wurde die Übergabe im Speicher, ohne GUI und SQLite.
Der Teilstand mit anschließender Wiederaufnahme ergab dieselben Treffer und
Zähler wie die vollständige Rechnung.

## 2026-12-19 – Brute Force mit langen Paketen an bekannten Kantenlagen

Vier Startpunkte, zwei unabhängige Release-Läufe je Suchweg und feste
Paketgrößen. Für Paketzeiten um 10 bis 60 Sekunden betrug der Fehler
mit der Summe der a-Werte als Arbeitsmaß 0,41 bis 1,38 %, mit einem
einheitlichen Zeitansatz je Kante 53,47 bis 54,84 %. Bei individuell auf
zehn Sekunden zugeschnittenen Paketen lag die mittlere Zielabweichung
je Lauf mit vier Workern bei 0,20 bis 1,83 %, mit zehn bei 3,05 bis 6,56 %.
Die Probe erfasste bereits alle Startpunkte. Mehrere Wellen und unbekannte
Kantenlagen sind offen. [Messwerte und Aufruf](Experimente/PaketzeitKantenlage/README.md).

## 2026-12-19 – Kantenlage bei Brute Force, kurze Pakete

Anwendung 0.17.1, Core 0.14.0, Release auf MacBookPro18,1. Je Zeile zwei
getrennte Läufe mit frischer temporärer SQLite-Datei, Standardoptionen,
`--algo brute-force --workers 10 --range-size 100 --progress on`. Vergleich
nachträglich in Einfügereihenfolge wie in der folgenden Laufzeitanalyse.
Beim Lagemodell ersetzt die Summe der a-Werte eines Pakets die Kantenzahl
als Maß für die Arbeit. Das Modell rechnet mit der tatsächlichen Länge
einschließlich des Teilpakets mit 53 Kanten. Werte sind absolute Zeitfehler
in Prozent der verglichenen Paketzeiten, jeweils erster / zweiter Lauf.

| Modus | Auswahl | Mittel | Gewicht 15/16 | Kantenlage |
|---|---|---:|---:|---:|
| Direkt | 1–80.000 | 45,5 / 48,6 | 29,0 / 27,6 | 31,7 / 29,4 |
| Direkt | 70.001–80.000 | 21,8 / 19,2 | 22,2 / 19,8 | 22,6 / 19,8 |
| Direkt | 1–10.053 und 70.001–80.000 | 63,5 / 64,9 | 26,6 / 33,8 | 23,3 / 31,6 |
| SidePairs | 1–80.000 | 46,1 / 47,8 | 24,7 / 22,1 | 28,7 / 25,1 |
| SidePairs | 70.001–80.000 | 20,7 / 20,9 | 21,6 / 21,6 | 21,4 / 21,6 |
| SidePairs | 1–10.053 und 70.001–80.000 | 60,3 / 60,0 | 25,7 / 26,6 | 27,3 / 27,7 |

Bei großen Lücken hilft die Lage gegenüber dem einfachen Mittel. Das
gewichtete Mittel ist bei SidePairs hier noch genauer. Im engen Abschnitt
gewinnt das einfache Mittel. Jeder Lauf lernt aus seinen eigenen früheren
Paketen. Die Übertragung auf andere Läufe und Paketzeiten von 10 bis 60 s
bleibt offen. Keine Änderung der laufenden Paketvergabe.

## 2026-12-19 – Laufzeitanalyse im Beobachtungsmodus

Release, MacBookPro18,1, macOS 27.2.1, Standardoptionen, 10 Worker,
`--ranges 1-<Bis> --range-size <Paket> --all`, ohne Datenbank. Zeiten in
Sekunden in Ausführungsreihenfolge. Der Fehler bezieht sich auf Paketzeiten,
nicht auf die Restzeit. Alle vier Ausführungen je Zeile lieferten dieselben
Trefferlisten und Tripelzahlen. Die Stichprobe zeigt keinen groben Einbruch,
ist aber für eine Aussage über kleine Laufzeitunterschiede zu kurz.

| Suchweg | Bis | Paket | Aus | An | An | Aus | Fehler der beiden Läufe mit Anzeige |
|---|---:|---:|---:|---:|---:|---:|---:|
| Brute Force direkt | 80.000 | 100 | 1,150 | 1,023 | 1,021 | 1,014 | 49,9 / 49,9 % |
| Brute Force SidePairs | 80.000 | 100 | 0,492 | 0,498 | 0,497 | 0,498 | 48,0 / 48,0 % |
| Gauß direkt | 10.000.000 | 100.000 | 0,657 | 0,657 | 0,659 | 0,656 | 17,2 / 16,5 % |
| Gauß SidePairs | 10.000.000 | 100.000 | 0,806 | 0,796 | 0,816 | 0,786 | 14,8 / 14,7 % |
| Euklid direkt | 800.000 | 100.000 | 0,932 | 0,878 | 0,881 | 0,884 | 19,9 / 19,7 % |
| Euklid SidePairs | 10.000.000 | 100.000 | 0,598 | 0,612 | 0,587 | 0,583 | 22,3 / 17,7 % |

Zusatzprobe mit je einer frischen SQLite-Datei und denselben Auswahlen.
`ranges` in Einfügereihenfolge (`rowid`) auswerten. Vor jedem Paket die
bisherige Zeitsumme durch die bisherige Kantenzahl teilen und mit der
Paketlänge multiplizieren. Danach beide Summen mit dem angegebenen Faktor
gewichten und die aktuellen Werte addieren. Fehler wie in der README ab
Paket zwei. Die Reihenfolge der Ablage kann von der Kantenfolge abweichen.

| Suchweg | Pakete | Faktor 1 | 15/16 | 7/8 | 3/4 |
|---|---:|---:|---:|---:|---:|
| Brute Force direkt | 800 | 46,2 % | 31,7 % | 32,0 % | 33,0 % |
| Brute Force SidePairs | 800 | 47,7 % | 32,2 % | 33,3 % | 34,6 % |
| Gauß direkt | 100 | 17,9 % | 18,0 % | 18,3 % | 18,7 % |
| Gauß SidePairs | 100 | 21,9 % | 22,0 % | 22,3 % | 22,9 % |
| Euklid direkt | 8 | 17,2 % | 16,4 % | 15,6 % | 14,1 % |
| Euklid SidePairs | 100 | 28,9 % | 23,9 % | 21,8 % | 20,1 % |

Jüngere Messwerte stärker zu gewichten hilft hier vor allem Brute Force.
Der Fehler bleibt hoch. Die Messung liefert keine belastbare Grundlage für
eine allgemeine automatische Nachregelung. Die Pakete waren deutlich kürzer
als die Zielzeit von 10 bis 60 Sekunden.

## 2026-12-19 – Kleine Pakete und Fortschritt innerhalb einer Kante

Release auf MacBookPro18,1, macOS 27.2.1, Standardoptionen, 10 Worker,
Bereich ab 1, `--all`, ohne Datenbank. Zeiten in Sekunden in Ausführungsreihenfolge.
Die Trefferlisten und Tripelzahlen stimmten je Suchweg überein. Zwei Messungen
je Zustand reichen nur zum Erkennen grober Einbrüche.

| Suchweg | Bis | Paket | Aus | An | An | Aus |
|---|---:|---:|---:|---:|---:|---:|
| Brute Force direkt | 80.000 | 100 | 1,088 | 1,037 | 1,069 | 1,009 |
| Brute Force SidePairs | 80.000 | 100 | 0,487 | 0,494 | 0,494 | 0,487 |
| Gauß direkt | 10.000.000 | 100.000 | 0,671 | 0,686 | 0,681 | 0,678 |
| Gauß SidePairs | 10.000.000 | 100.000 | 0,848 | 0,855 | 0,814 | 0,793 |
| Euklid direkt | 800.000 | 100.000 | 0,863 | 0,853 | 0,867 | 0,847 |
| Euklid SidePairs | 10.000.000 | 100.000 | 0,588 | 0,581 | 0,571 | 0,576 |

Brute Force direkt mit `--ranges 500000001-500000001 --workers 1 --range-size 1 --progress on`
meldete nach 1,001 s bereits 83 % bei 0/1 abgeschlossenen Paketen. Nach 1,147 s
war das Paket fertig. Der Wert beschreibt die b-Position, keine Restzeit.

## 2026-12-18 – Gemeinsames Meldebudget für alle Suchwege

Euklid SidePairs mit Fortschritt bis 100 Mio. brauchte im Mittel 10,414 s
mit dem gemeinsamen Hook und 10,796 s mit dem festen Meldeabstand im
Suchweg. Je zwei Release-Läufe, kein belastbarer Geschwindigkeitsunterschied.
Alle sechs Suchwege lieferten im Vorher-Nachher-Vergleich identische Listen.
[Messwerte und Gegenproben](Experimente/EuclidFortschritt/README.md#folgeexperiment-am-18122026--meldebudget-im-hook)

## 2026-12-18 – Fortschrittsmeldungen bei Euklid SidePairs gebündelt

Auf zehn Kernen sank die mittlere Release-Laufzeit mit Fortschritt bis
100 Mio. von 46,216 auf 10,561 s. Ohne Fortschritt stieg sie von 10,585
auf 11,105 s (je zwei Läufe). Der gemeinsame Fortschritt wird alle 65.536
Paare aktualisiert, der Abbruch weiter alle 256 Paare geprüft.
Alle Fundlisten und Tripelzahlen stimmten je Obergrenze überein.
[Diagnose, Varianten und Messskript](Experimente/EuclidFortschritt/README.md)

## 2026-12-18 – Fortschrittskosten bei Euklid SidePairs [VI]

CLI-Einzelmessungen in Release auf MacBookPro18,1, macOS 27.2.1, jeweils
ab 1 mit `--tune`, zehn Workern, Abbruch und Tripelzählung an. Mehrzeit
bezogen auf den Lauf ohne Fortschritt.

| Suchweg | maxA | Paketgröße | Fortschritt aus | Fortschritt an | Mehrzeit |
|---|---:|---:|---:|---:|---:|
| Euklid SidePairs (mn) | 100 Mio. | 100.000 | 9,457 s | 42,966 s | +354,3 % |
| Gauß direkt (half, sieve) | 100 Mio. | 100.000 | 7,757 s | 7,940 s | +2,4 % |
| Euklid direkt (mn) | 10 Mio. | 101.011 | 17,319 s | 18,771 s | +8,4 % |

Euklid SidePairs mit `Profiles/Misc/100mil-Release.json` (Reservierung 4),
die direkten Wege mit Standardprofil (Reservierung 0). Bei 100 Mio. jeweils
1.884 Ziegel und 231.918.559 Tripel, bei 10 Mio. 704 Ziegel und 20.107.366
Tripel. Die Zähler stimmen je Messpaar überein. Vollständige Fundlisten
wurden nicht verglichen. [VI] beobachtet die Verlangsamung bei Euklid
SidePairs auch in der GUI. Ursache und Reproduzierbarkeit sind offen.

## 2026-12-17 – Laufabstimmung nach Suchweg

Auf zehn Kernen war Brute Force mit 500er-Paketen und zehn Workern in vier
Fällen deutlich schneller als die Automatik mit zwei Paketen. Kleinere
Pakete verteuerten Euklid SidePairs, Gauß direkt profitierte leicht.
Alle 144 Release-Läufe lieferten je Auswahl gleiche Ziegellisten.
[Messwerte und Skript](Experimente/Laufabstimmung/README.md)

## 2026-12-17 – Dynamische Unterkante bei Brute Force

Die allgemeine Schranke spart in drei Release-Reihen direkt rund 2 % und
bei SidePairs rund 15 % Zeit. Die strengere Schranke für ungerade Kanten
spart zusätzliche Kandidaten, liefert aber keinen konsistenten Zeitvorteil
gegenüber der allgemeinen Schranke. [Messwerte und Prüfung](Experimente/UnterkanteBruteForce/README.md)

## 2026-12-17 – Kleine Diagonalabstände bis zur Core-Grenze

- [Vollständige Suche für Abstände 1 bis 14](Experimente/Diagonalabstaende/README.md)
  bis zur größten Kante 3.037.000.499. Sechs Treffer bei fünf primitiven
  Ziegeln. Für c treten 3, 4, 5, 11 und 14 auf, für b nur 12.
- Bei ungeradem a sind Abstände mit Rest 4 modulo 8 allgemein ausgeschlossen.
  Die übrigen negativen Suchergebnisse gelten nur innerhalb der geprüften Grenze.

## 2026-12-17 – Teilbarkeit der dritten Fläche durch 120

- Bei zwei primitiven Flächen ist der ggT der beiden geraden Kanten immer
  durch 120 teilbar. Der [Beweis](Experimente/LegPairFlaechen/README.md#beweis-der-teilbarkeit-durch-120)
  nutzt die gemeinsame ungerade Kante und Quadratreste modulo 16, 3 und 5.
- Gegenprobe mit `Daten/dev.sqlite` (7.045 Ziegel, 16 passende Fälle).
  Der ggT der 16 Faktoren ist 120. Damit ist kein größerer gemeinsamer
  Teiler für alle solchen Ziegel möglich.

## 2026-12-17 – Dynamische Unterkante für Flächenpaare

- Für die größte Kante a, Partner x und ganzzahlige Diagonale d ist der
  Abstand g = d − a positiv. Aus x² = g(2a + g) folgt für einen bewiesenen
  Mindestabstand h die Unterkante `max(minEdge, isqrt(h*(2*a+h)-1)+1)`.
  Sie gilt für b und c. Das Profil und die Ergebnisreihe behalten ihr minEdge.
- Allgemein gilt h = 1. Bei ungeradem a ist x gerade und d ungerade, also
  h = 2. Sind a und x durch vier teilbar, ist auch d durch vier teilbar,
  also h = 4. In einem primitiven Ziegel gilt das für jedes gerade Kantenpaar,
  weil jede gerade Kante mit der ungeraden ein pythagoräisches Paar bildet.
  Bei (240, 117, 44) ist die Grenze für c mit d = 244 exakt erreicht.
- [Skript](Experimente/DynamischeUnterkante/dynamische-unterkante.py) mit `Daten/dev.sqlite` als Argument.
  Geprüft wurden beide Partner der 7.045 Ziegel sowie alle ganzzahligen Flächenpaare
  bis a = 2.000. Kleinste beobachtete Abstände für c bei geradem a und ungeradem c,
  ungeradem a sowie zwei geraden Kanten sind 3, 14 und 4. Die ersten beiden
  Beobachtungen rechtfertigen keine Verschärfung der bewiesenen Grenzen.
- Brute Force SidePairs ab 1, vor Paritätsprüfung des Partners, mit h = 2 bei
  ungeradem a und sonst h = 1. Bis 1.000 entfallen 28.189 von 374.750 Kandidaten
  (7,522 %), bis 100.000 rund 0,760 %, bis 1.000.000 rund 0,241 %.
  Gezählt wurden Schleifenkandidaten, keine Laufzeiten. Euklid und Gauß erzeugen
  gültige Paare, die die Schranke schon erfüllen. Eine nachträgliche Prüfung
  würde keine dieser Paarungen entfernen.

## 2026-12-17 – Flächenpaare primitiver Euler-Ziegel

- Unter 21.135 Flächen von 7.045 Ziegeln aus `Daten/dev.sqlite` sind 1.538
  primitive und 19.597 skalierte Paare. 4.541 primitive Grundformen kommen
  bei mehreren Ziegeln vor.
- Bei 16 Ziegeln sind zwei Flächen primitiv. Der ggT der 16 übrigen
  Skalierungsfaktoren beträgt 120. [Auswertung und Skript](Experimente/LegPairFlaechen/README.md)


## 2026-12-15 – Brute Force direkt und Universal-Archiv für 0.7.0

- Release-A/B mit positiver Untergrenze als Vorbedingung statt Debug-Assert
  verkürzte die Laufzeit von 0,190 auf 0,172 s. Der isolierte XCTest maß
  0,168 s bei 0,166 s Baseline. [VI] Vorbedingung übernommen.
- Im ersten Gesamtlauf streute eine Einzelmessung von `testBruteForceDirectParity`
  zu stark. Im zweiten bestanden alle 30 Performance-Tests ohne Baseline-Änderung.
- CLI aus der entpackten App auf arm64 und unter Rosetta bis 3.000 jeweils
  10 primitive Ziegel und 2.769 Tripel. Nativ alle sechs Suchwege bis 20.000
  mit 29 Ziegeln, Euklid und Gauß in beiden Modi bis 10 Mio. mit 704 Ziegeln
  und 20.107.366 Tripeln.

## 2026-12-15 – Coverage nach Bereinigung der vier Testhilfen

- 430 Unit-Tests grün. Dieselben 144 CLI-Aufrufe ergaben 53 von 1.484 Testtreffern
  ohne CLI-Treffer. Die vier identifizierten Stellen sind entfallen.
  [Kontrolllauf](Experimente/CoverageZweige/README.md).

## 2026-12-15 – Coverage der Unit-Tests und der CLI

- Stand 380329b, 429 Unit-Tests grün. Zwei Durchläufe mit je 144 CLI-Aufrufen
  ergaben dieselben 67 von 1.499 durch Tests erreichten Quellpositionen ohne
  CLI-Treffer. Die Aufruferprüfung ergab vier interne Kandidaten.
  [Auswertung und Skript](Experimente/CoverageZweige/README.md).

## 2026-12-15 – Vorabbelegung der Seitenpaarlisten

- `develop` 18be566, `EulerZiegelCLI (Release)`, `--mode side-pairs --workers 1
  --progress off`, sonst Standardwerte. Je fünf Läufe mit rotierender Startkapazität
  (0, 2, 4, 8, 16), Median der CLI-Dauer in Sekunden. Spitzenspeicher aus
  `/usr/bin/time -l` (peak memory footprint, dezimale MB).

| Verfahren und Obergrenze | 0 | 2 | 4 | 8 | 16 | MB bei 0 / 8 / 16 |
|---|---:|---:|---:|---:|---:|---:|
| Euklid 10 Mio. | 1,966 | 1,987 | 1,805 | 1,732 | 1,738 | 55,7 / 57,4 / 60,5 |
| Gauß 3 Mio. | 1,479 | 1,482 | 1,434 | 1,415 | 1,404 | 21,6 / 23,3 / 26,4 |
| Brute Force 20.000 | 0,171 | 0,172 | 0,171 | 0,173 | 0,173 | 4,3 / 4,6 / 5,2 |

- Mit Kapazität 8 gegenüber 0 sinken bei Euklid Dauer, Instruktionen und Zyklen um
  11,9 %, 13,5 % und 11,8 %, bei Gauß um 4,3 %, 3,3 % und 4,4 %. Bei Brute Force
  ist kein Zeitgewinn erkennbar. Je Verfahren identische Ziegel- und Tripelzahlen
  für alle Kapazitäten (704 / 20.107.366, 409 / 5.548.480, 29 / 23.569).

## 2026-12-15 – Indexzugriff in der Euklid-Schleife

- Gegen 18be566 mit derselben A/B-Methode wie unten. Je fünf Release-Läufe bis
  10 Mio., ein Worker, 100 Bereiche. Die drei Spalten vergleichen jeweils
  Dauer und Instruktionen mit der unveränderten Schleife, negative Werte sind günstiger.

| Variante | Standard | Ohne Add-ons | Mit Filterstatistik |
|---|---:|---:|---:|
| Paar per Index nach `step` | −0,1 % / +0,01 % | −7,2 % / −0,06 % | +0,2 % / −0,58 % |
| Kleine Kathete erst bei gültigem Skalierungsintervall | −1,0 % / −0,89 % | +6,4 % / +2,15 % | +3,5 % / −0,98 % |
| Vielfache per Addition, nur eine Division | +5,0 % / +0,37 % | +5,3 % / +1,25 % | −2,1 % / −0,77 % |
| Index und Division mit `UInt` | +2,6 % / −3,37 % | −4,4 % / −3,20 % | −0,9 % / −3,59 % |

- Der reine Indexzugriff verschiebt den Ladevorgang hinter `step`, der Compiler
  legt die kleine Kathete aber weiterhin vor der Division auf dem Stack ab.
  Erst das explizit spätere Laden spart diesen Zugriff bei leerem Intervall.
  Die vorzeichenlose Division vermeidet Prüfungen auf den Sonderfall
  `Int.min / -1`. Weniger Instruktionen allein garantieren hier keine kürzere Dauer.

- Kontrolllauf mit vertauschter Startreihenfolge und zehn Läufen je Stand:
  1,975 s für 18be566 und 2,074 s für die vorzeichenlose Variante (+5,0 %).
  Keine Variante verbessert die Standardlaufzeit verlässlich. Die Schleife bleibt
  unverändert. Die beobachteten Speicherzugriffe erklären einen Teil der
  Mehrinstruktionen, die Ursache der Wandzeitschwankungen ist nicht isoliert.
- [VI] Die Laufzeitregression gegenüber v0.5.0 bei Euklid SidePairs mit Add-ons
  ist vorläufig akzeptiert. Die Untersuchung ruht.

## 2026-12-15 – Euklid SidePairs nach einzelnen Add-ons

- `v0.5.0` (93fc91e, eigener Worktree) gegen `develop` (18be566), jeweils
  `EulerZiegelCLI (Release)`. `docs/Experimente/EuclidAddOnVergleich/ab-messung.py`, fünf Läufe je Seite
  in wechselnder Reihenfolge, `--algo euclid --mode side-pairs --ranges 1-10000000
  --workers 1`, Bereichsgröße 100.000, Reservierung 0. Die Wrapper starteten jede
  CLI mit `/usr/bin/time -l`. Median der CLI-Dauer und relative Änderung der
  Prozesszähler. Bei Einzelmessungen waren alle anderen Schalter aus.

| Add-ons | v0.5.0 (s) | develop (s) | Dauer | Instruktionen | Zyklen |
|---|---:|---:|---:|---:|---:|
| Standard | 2,036 | 2,074 | +1,9 % | +2,20 % | +1,68 % |
| Hauptschalter an, alle einzeln aus | 2,066 | 1,972 | −4,5 % | +2,24 % | −3,34 % |
| Fortschritt | 1,948 | 2,077 | +6,6 % | +2,21 % | +5,79 % |
| Tripelzahl | 1,763 | 1,785 | +1,2 % | +2,29 % | +1,29 % |
| Abbruch | 1,929 | 2,083 | +8,0 % | +2,28 % | +6,43 % |
| Filterstatistik | 2,072 | 2,178 | +5,1 % | −1,16 % | +4,59 % |
| Hauptschalter aus | 2,134 | 1,993 | −6,6 % | −1,32 % | −6,60 % |
| Signposts | 1,985 | 1,969 | −0,8 % | +2,25 % | −0,24 % |

- Kein einzelner Schalter erklärt die Mehrinstruktionen. Sie treten in der
  Spezialisierung für `RuntimeHooks` auf. `NoHooks` und `FilterCountingHooks`
  haben eigene Schleifen. Im arm64-Code (`otool -tvV`) von `scan` liegt die kleine
  Kathete vor `step` auf dem Stack und die Bereichsobergrenze wird für Vergleich
  und Division wiederholt geladen. Bei `primitiveScan` in v0.5.0 bleibt die Grenze
  im Register. Die Wandzeit allein belegt keinen konstanten Rückstand von 5–7 %.

## 2026-12-15 – Core nur mit primitiven Ziegeln (`experiment/primitive-core`)

- Release bis 10 Mio.: Euklid direct/side-pairs und Gauß direct/side-pairs je 704
  primitive Ziegel und 20.107.366 Tripel (Seitenpaare ohne Kathete ≡ 2 mod 4). Brute
  Force direct/side-pairs bis 20.000 je 29 Ziegel, side-pairs 23.569 Tripel.
- Vielfache der 10 primitiven Ziegel bis 3.000 ergeben genau die 39 Ziegel der vollen
  Brute-Force-Suche (Unit-Test).
- A/B gegen v0.5.0 bis 10 Mio., ein Worker, Median aus 5: Gauß direct und side-pairs
  sowie Euklid side-pairs mit `--add-ons off` unverändert (−0,5 bis +0,7 %). Euklid
  side-pairs mit Add-ons +5 bis +7 % Wandzeit bei +0,9 % Instruktionen und gleicher
  Zyklenzahl; ohne `reserve`-Aufruf ebenfalls +5,6 %, also nicht die Reservierung.
  Ursache offen, vermutlich Codeanordnung.
- Perf-Suite (Messbereiche wie bisher, jetzt primitiv): Brute Force side-pairs 22–28 %,
  Gauß 11–21 % schneller als die bisherigen Baselines der vollen Suche; Euklid direct
  2–10 % langsamer (Streuung 3–4 %).

## 2026-12-15 – Euklid SidePairs mit Add-ons

- Release, `--algo euclid --mode side-pairs --ranges 1-10000000 --workers 1 --primitive on --add-ons on --filter-stats off`.
  Je neun Läufe in rotierender Reihenfolge, stets 704 Ziegel. Median der vorhandenen
  Vergleichsbuilds vor und nach Erweiterung der Filterstatistik 1,994 s bzw. 2,033 s.
  Mit expliziter Prüfung von `hooks.countsFilterSteps` vor der Untergrenzenrechnung
  1,983 s (−2,5 % gegenüber 2,033 s). Kein messbarer Rückstand zur Ausgangsversion
  in dieser Reihe. Die Messung isoliert keine einzelne Maschineninstruktion als Ursache.
- Mit Statistik bis 20.000 ergeben sich 37.846 Paarprüfungen, 29 primitive Treffer,
  7.858 ausgelassene Skalierungen, 35.179 durch Parität gesparte Prüfungen und
  140 wegen ggT > 1 verworfene Treffer. Direkte Aufzählung bis 400 bestätigt die
  ausgelassenen Skalierungen für Untergrenzen 1, 6, 7, 50, 123 und 399 bei Bereichsgröße 37.

## 2026-12-15 – Euklid SidePairs mit Add-ons

- Release, `--algo euclid --mode side-pairs --ranges 1-10000000 --workers 1 --primitive on --add-ons on --filter-stats off`.
  Je neun Läufe in rotierender Reihenfolge, stets 704 Ziegel. Median der vorhandenen
  Vergleichsbuilds vor und nach Erweiterung der Filterstatistik 1,994 s bzw. 2,033 s.
  Mit expliziter Prüfung von `hooks.countsFilterSteps` vor der Untergrenzenrechnung
  1,983 s (−2,5 % gegenüber 2,033 s). Kein messbarer Rückstand zur Ausgangsversion
  in dieser Reihe. Die Messung isoliert keine einzelne Maschineninstruktion als Ursache.
- Mit Statistik bis 20.000 ergeben sich 37.846 Paarprüfungen, 29 primitive Treffer,
  7.858 ausgelassene Skalierungen, 35.179 durch Parität gesparte Prüfungen und
  140 wegen ggT > 1 verworfene Treffer. Direkte Aufzählung bis 400 bestätigt die
  ausgelassenen Skalierungen für Untergrenzen 1, 6, 7, 50, 123 und 399 bei Bereichsgröße 37.

## 2026-12-15 – Nur primitive Ziegel (`experiment/primitive-bricks`)

- Bis 10 Mio. sind 704 von 180.953 Ziegeln primitiv. Bei allen 704 ist genau eine Kante
  ungerade, genau zwei durch 3 und genau zwei durch 4 teilbar, mindestens eine durch 5, 9,
  11 und 16; keine hat drei primitive Flächen, 514 keine einzige. Bewiesen sind: genau eine
  ungerade Kante, beide geraden Kanten ≡ 0 (mod 4); damit enthalten Zeilen mit
  `a ≡ 2 (mod 4)` keinen primitiven Ziegel.
- Paarprüfungen bis 10 Mio. (Modell, exakt wie die Gauß-Zählung): alle 333.396.507;
  genau eine ungerade Kante 43,8 %; zusätzlich gerade Kanten ≡ 0 (mod 4) 31,5 %;
  zusätzlich ggT der Skalierungen `gcd(k_b, k_c) = 1` 11,5 %. Es gilt
  `gcd(a,b,c) = gcd(k_b, k_c)` mit `k_b = gcd(a,b)`, der Skalierung der Fläche.
- Gauß direct mit `bricks=primitive` (Zeilen `a ≡ 2 mod 4` überspringen, je gerader Kante
  nur ungerade × durch 4 teilbare Partner, Treffer mit ggT > 1 verwerfen): genau die 704
  primitiven Ziegel, auch mit `--min-edge`. Release, 1 Worker, Add-ons aus, Median aus 5:
  5,884 → 4,640 s (−21,1 %); Skalierungen 162,7 → 120,3 Mio., Paarprüfungen 333 → 105 Mio.
- Anteil der Paarprüfungen an der Laufzeit (Variante ohne Paarschleife): `all` 5,875 /
  5,298 s (9,8 %), `primitive` 4,656 / 4,454 s (4,3 %), etwa 1,7 ns je Prüfung. Der Gewinn
  stammt vor allem aus den übersprungenen Zeilen. Eine Skalierungsmaske für den ggT spart
  höchstens etwa 3 % und wird nicht umgesetzt.
- Euklid side-pairs mit `bricks=primitive` (Skalierungen `k ≡ 2 mod 4` überspringen, Zeilen
  getrennt nach ungeraden und geraden Partnern, Treffer mit ggT > 1 verwerfen): genau die
  704/375/141 primitiven Ziegel der Kontrollbereiche. Bis 10 Mio., 1 Worker: 2,617 → 2,049 s
  (−21,7 %). Anteil der Paarschleife: `all` 39,4 %, `primitive` 32,2 %.
- Euklid, Skalierungsmaske (Stufe B, verworfen): Primteilermaske 3 bis 53 der Skalierung
  in den oberen 16 Bit jedes Eintrags, Paar übersprungen bei gemeinsamem Bit (Modell bis
  1 Mio.: 75 → 49 % der Paarprüfungen). Median aus 5, bis 10 Mio.: Stufe A 2,079 s,
  mit Maske 2,242 s (+8 %), gleiche Struktur mit Maske 0 2,034 s. Die Struktur kostet nichts,
  der zusätzliche schlecht vorhersagbare Sprung kostet mehr als die eingesparten, gut
  überlappenden Quadratprüfungen. Mit getrennten Maskenfeldern (zweites Array je Zeile)
  waren es sogar +62 %.
- Gauß side-pairs mit `bricks=primitive` (gemeinsame `PrimitiveSidePairTable` mit Euklid;
  Kanten und Partner `≡ 2 (mod 4)` entfallen): genau die 704/375/141 primitiven Ziegel.
  Bis 10 Mio., 1 Worker: 6,680 → 5,588 s (−16,3 %), langsamer als Gauß direct primitiv
  (4,64 s), weil die Partner einer Kante ohnehin zusammen anfallen und die Tabelle nur
  Aufwand hinzufügt. Euklid nach dem Auslagern der Tabelle unverändert (2,008 / 1,993 s).
- Entscheidung [VI]: Statt der Suchweg-Option `bricks` gilt eine globale Sucheinstellung
  `primitiveOnly` (Profil `search.primitiveOnly`, CLI `--primitive on|off`, GUI ein Schalter
  bei den Sucheinstellungen), Standard `true`. Wege mit Schnellpfad (`SearchesPrimitiveBricks`)
  suchen selbst primitiv, die übrigen filtern je Bereich im Dispatcher. Die Einstellung gehört
  nicht zur Ergebnisreihe; der Ansichtsfilter der GUI und die Schema-Migration entfallen.
  Bis 20.000 liefert Brute Force 29 primitive von 320 Ziegeln.

## 2026-12-15 – Deployment-Ziel macOS 15 (Release)

- Release-CLI, 1 Worker, Add-ons aus, Median aus 5 Läufen alt (Ziel 27.0) / neu (15.0):
  Euklid side-pairs bis 10 Mio. 2,670 / 2,630 s; Euklid direct bis 3 Mio. 9,697 / 9,667 s;
  Gauß side-pairs bis 3 Mio. 1,775 / 1,787 s; Gauß direct 1,502 / 1,509 s; Brute Force
  side-pairs bis 20.000 0,218 / 0,218 s, direct 0,274 / 0,273 s. Unterschiede im Rauschen.

## 2026-12-14 – Filterstatistik der Gauß-Suche (Release)

- Bis 1 Mio., `masks=half`: Skalierungen 13.970.034, davon unbrauchbar 4.492.491 (32 %);
  Masken 23.803.839, keine verworfen; Partner 2.269.788 (= Tripel); erzeugte Gegenkatheten
  `b > a` 21.534.051; Paarprüfungen 18.978.874; Treffer 17.873 (= Ziegel). Mit `masks=all`
  doppelt so viele Masken, die Hälfte verworfen; alle anderen Werte gleich.
- Etwa 90 % der erzeugten Gegenkatheten liegen über `a`: Jede Zerlegung liefert eine
  Gegenkathete, verwendbar ist sie nur, wenn sie kleiner als `a` ist. Paarprüfungen gibt es
  etwa 8-mal so viele wie Partner.
- Mit `--min-edge 1000`, Bereich 1.000–100.000: 4.235 Partner unter der Untergrenze.
- Release-CLI, 1 Worker, Median alt/neu abwechselnd: bis 10 Mio. (9 Läufe) ohne Statistik
  direct 5,879 / 5,881 s, side-pairs 6,738 / 6,747 s; bis 3 Mio. (5 Läufe) mit Statistik
  direct +10,7 %, side-pairs +8,3 %; Euklid side-pairs −0,7 %.
- `FilterCounter` mit `switch` über 14 Fälle: indirekte Sprungtabelle, BF/SidePairs bis
  20.000 mit Statistik 0,65 → 0,78 s. Mit Zählerfeld 0,63 s. BF direct bis 25.000 ohne
  Add-ons +1,8 % bei identischem Maschinencode (nur um 0xdc Bytes verschoben): Code-Layout.

## 2026-12-14 – Paritätszählung der direkten Brute Force (Release)

- Bis 2.000 mit `residues=on`: mit `parity=on` 3.346.862 Kandidaten, davon 865.967
  Paritätsablehnungen (26 %); ohne Parität 3.347.642 Kandidaten. Ziegel unverändert (23).
- Release-CLI bis 40.000, 1 Worker, Median aus 9 Läufen alt/neu abwechselnd: Add-ons aus
  1,144 / 1,128 s; Standard ohne Statistik 1,737 / 1,736 s; mit Statistik 4,084 / 4,075 s;
  `parity=off` 1,250 / 1,250 s.
- Perf-Tests (Release, 10 Iterationen): direkt bis 15.000 ohne Filter 0,169 s, `parity`
  0,151 s, `residues` 0,197 s, beide 0,231 s; SidePairs bis 20.000 ohne Filter 0,224 s,
  `parity` 0,217 s, `residues` 0,242 s, beide 0,245 s. Der Residuenfilter verlangsamt hier
  beide Modi.

## 2026-12-14 – Untergrenze der kleinsten Kante

- Bewiesen: Bei jedem Ziegel `a > b > c` gilt `c² = (e−a)(e+a) ≥ 2a+1` mit der
  Flächendiagonale `e`, also `c ≥ √(2a+1)` (ebenso `b`). Folgerung: Eine Reihe „ab L“
  stimmt für `a > (L²−1)/2` mit „ab 1“ überein.
- Beobachtet (zentrale Datenbank, 1.884 primitive Ziegel): kleinstes `c/√(2a+1)` = 1,73
  bei (6336, 748, 195); kleinstes `c/a` = 0,00157 bei (27.505.711, 19.483.200, 43.248);
  kleinstes `b/a` = 0,0099 bei (64.886.900, 642.915, 140.448). Eine feste Schranke für
  `b/a` oder `c/a` ist nicht bekannt.
- `--start 1000 --end 2000` alt (alle Kanten ≥ 1000): 4 Ziegel; neu (nur `a`): 13.

## 2026-12-14 – Zentrale Datenbank und Prüfläufe (Release-CLI, 8 Worker)

- Euklid SidePairs bis 20 Mio. in zwei Etappen (1,73 s, 1,79 s) und Gauß direkt bis
  20 Mio. (2,19 s), Bereiche zu 1 Mio.: je 943 primitive Ziegel in 20 Bereichen;
  `bricks` enthält 943 Ziegel, `findings` beide Reihen. Datei 278.528 Byte.
- Prüfläufe, alle Bereiche übereinstimmend: Euklid-Reihe mit Gauß SidePairs (nach
  Ctrl-C mit 1 geprüftem Bereich fortgesetzt, 19 Bereiche in 2,80 s) und Gauß direkt
  (2,25 s); Gauß-Reihe mit Euklid SidePairs (2,71 s). Eigenprüfung der Euklid-Reihe
  mit Hinweis.
- Kontrollwerte ohne Ablage bis 10 Mio. unverändert: 180.953 Ziegel, 26.809.924 Tripel.

## 2026-12-14 – Ergebnisablage in SQLite (Release-CLI, 8 Worker)

- Gleiche Läufe wie mit JSON: bis 10 Mio. in zwei Etappen 704 primitive Ziegel in
  100 Bereichen, identisch mit dem Gesamtlauf; Datei 102.400 Byte (WAL-Modus).
  Läufe 0,87 s und 0,46 s (Kernsuche laut Ablage 0,35 s und 0,44 s).
- Abbruch bis 60 Mio.: Während des Laufs liest `sqlite3` den Bestand (4 Bereiche,
  Lauf `running`); nach Ctrl-C 10 Bereiche und `cancelled`, Fortsetzung ergibt
  1.512 primitive Ziegel in 60 Bereichen.
- Speicherexperiment abgeschlossen; Prototyp unter dem Tag `archive/datenspeicherung`.

## 2026-12-14 – Ergebnisablage als JSON (Release-CLI, 8 Worker)

- Euklid SidePairs bis 10 Mio. in zwei Etappen (5 Mio., dann 10 Mio.): 704 primitive
  Ziegel in 100 Bereichen, identisch mit den primitiven Ziegeln des Gesamtlaufs
  (180.953 Ziegel); Datei 26.109 Byte. Läufe 0,76 s und 0,48 s gegenüber 1,61 s für
  den Gesamtlauf ohne Ablage.
- Abbruch mit Ctrl-C bis 60 Mio.: 9 Bereiche abgelegt, Lauf `cancelled`; Fortsetzung
  ergänzt 9.000.001...60.000.000, danach 1.512 primitive Ziegel in 60 Bereichen.

## 2026-12-14 – Identität, Bereichsabdeckung, Wiederaufnahme

- Primitive Ziegel sind über die kanonischen Kanten eindeutig; Abdeckung wird über
  abgeschlossene Bereichsgrenzen festgehalten, nicht über eine Sortierung.
- Wiederaufnahme braucht die globale Untergrenze: Für `1...240` liegt `(240, 117, 44)`
  im Bereich `200...240`, ein eigener Suchvertrag `200...240` fände ihn nicht.
- SQLite-Prototyp bis 100.000: 65 primitive Ziegel, Datei 32.768 Byte.
- Auswertung: [DatenspeicherungStand](Experimente/Datenspeicherung/README.md).

## 2026-12-14 – Laufzeitniveaus Euklid SidePairs

- Euklid SidePairs (10 Mio., ein Worker) liegt je Build bei ≈ 2,4 s oder ≈ 2,6 s,
  ohne Änderung am Suchcode. Ursache: Registerbelegung der äußeren Skalierschleife;
  `@inline`-Attribute ändern das Niveau nicht.
- Folgerung: Euklid SidePairs nur vorher/nachher unter gleichen Bedingungen vergleichen.
- Auswertung: [EuclidSidePairsLaufzeitniveaus](Experimente/EuclidSidePairsLaufzeitniveaus/README.md).

## 2026-12-13 – Optionen als Typen (`experiment/addon-modules`)

- Brute-Force-Filter, Gauß-Masken/-Zerlegung und Euklid-Erzeugung als Typen; alle
  Varianten liefern bis 10 Mio. 180.953 Ziegel und 26.809.924 Tripel.
- Euklid `mn-step` ohne messbaren Vorteil; `berggren` bei SidePairs langsamer
  (+11 % im Performance-Schema, +28 % bis 10 Mio.).
- Auswertung: [AddonModulesAuswertung](Experimente/AddonModules/README.md).

## 2026-12-12 – Gauß ohne Seitenpaartabelle (`experiment/gauss-direct`)

- `gaussian/direct` liefert dieselben Ziegel wie `gaussian/side-pairs`, ist schneller
  und braucht bis 100 Mio. 62 % weniger Speicher (318 statt 842 MB).
- Auswertung: [GaussDirektAuswertung](Experimente/GaussDirekt/README.md).

## 2026-12-12 – Generisch gegen existenziell (Lernbeispiel)

- Vereinfachtes Modell, n = 6.000: generisch ≈ 0,026 s, mit `any` und Laufzeitwahl
  ≈ 0,047 s. Grundlage der Regel „keine Existentials in inneren Schleifen“.
- Beispiele: [ProtocolLesson.swift](Experimente/ProtocolLesson/ProtocolLesson.swift),
  [CapabilityLesson.swift](Experimente/ProtocolLesson/CapabilityLesson.swift).

## 2026-12-11 – Add-ons über Hooks (`experiment/addons`)

- Add-ons als Hook-Typen mit eigener Spezialisierung ohne Add-ons (`NoHooks`);
  Filterstatistik kostet etwa das 2,5-Fache der Laufzeit und bekommt eine eigene
  Spezialisierung.
- Auswertung: [AddonsAuswertung](Experimente/Addons/README.md).

## 2026-12-10 – Flächenerzeuger primitiver Ziegel (Gauß)

- Jede Fläche als `k · w²` mit primitivem Gaußschen Erzeuger `w`; einige Erzeuger
  (z. B. `22+17i`, `59+40i`, `88+7i`) treten gehäuft auf. Grundlinie nach
  Erzeugernorm noch nicht gewichtet.
- Auswertung: [GaussAuswertung](Experimente/Gauss/README.md), Programme
  [GaussAuswertung.swift](Experimente/Gauss/GaussAuswertung.swift) und
  [GaussMessung.swift](Experimente/Gauss/GaussMessung.swift).
