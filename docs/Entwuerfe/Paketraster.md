# Paketraster – Aussagen des Core und ihre Gültigkeit in der Ablage [VI]

Entwurf zu M3 Schritt 1. Die Einplanung steht in den [Meilensteinen](../ProjectNotes.md#meilensteine).
Entscheidungen von [VI] am 22.12.2026: F1 bis F5 wie empfohlen, dazu F6
(Reihe als Spalten mit Eindeutigkeit).

**Ziel**

Core und Ablage bleiben zwei getrennte Konzepte mit einer schmalen Schnittstelle.

- **Core (Rechnen):** Er bewegt sich durch den Suchraum. Suchweg, Filter,
  Pakete und Worker bestimmen nur, *wie* gerechnet wird.
- **Ablage (Gültigkeit):** Sie hält fest, *was* als gültig gilt. Im Bild des
  Dateisystems ist eine Reihe ein Ordner und ein Bereich eine Datei.
- **Schnittstelle:** Über sie gehen **Aussagen**:
  „Unter Suchvertrag V enthält a ∈ [x, y] genau diese primitiven Ziegel.“

Eine Aussage wird in drei Stufen gültig:

1. **berechnet:** Ein vollständiger Suchweg hat sie geliefert (`EulerCore.Batch`).
2. **gesichert:** Sie steht samt Funden in der Ablage und zählt zur Abdeckung (`Coverage`).
3. **bestätigt:** Ein Prüflauf mit anderem Suchweg kam zum selben Ergebnis (`EulerCore.Check`).

Am Ende sollen M3 (Sichern nach Abschluss) und M4 (Pakete als Bedieneinheit) auf
dieser Schnittstelle aufbauen, ohne dass die Paketgröße eines Laufs in der
Ablage Spuren hinterlässt.

**Voraussetzungen**

- [Entwurf Ergebnisablage](Ergebnisablage.md) mit den Entscheidungen vom 20.12.2026.
- Glossar: Paket, Paketgröße, Bestandsbereich, Abdeckung, berechnet/gesichert, Prüflauf.
- Code: `Configuration.package(containing:)` und `workRanges` (Core),
  `StoredSearch.joinedWithinPackages` und `StoredCheck` (Storage), Schema in `SQLiteStore`.

### Heutiger Stand

- Ein abgelegter Bereich ist höchstens ein Paket groß. Seine Grenzen folgen der
  Paketgröße des erzeugenden Laufs. Pakete beginnen am Start der Auswahl bzw.
  der fehlenden Lücke, nicht an einem festen Raster.
- `findings.range_start` und `checks.start_edge` verweisen über einen Fremdschlüssel
  auf den Anfang eines abgelegten Bereichs.
- Ein Prüflauf prüft nur ganze abgelegte Bereiche. Teilweise überdeckte bleiben
  liegen (`StoredCheck.partiallyCovered`).
- Bei Paketgröße 1 entsteht je Kante eine Zeile in `ranges`.
- Die Reihe hängt an Suchweg, Optionen und Untergrenze (`Contract.series`).
  Obergrenze und Paketgröße gehören nicht dazu.

### Zwei Eigenschaften, die alles vereinfachen

1. **Aussagen sind in a teilbar.** Jeder Ziegel gehört über seine größte Kante
   zu genau einem a. Aus der Aussage für [x, y] folgt die für jeden Teilbereich,
   indem man die Funde nach a filtert. Es muss nichts nachgerechnet werden.
2. **Aussagen sind in `minEdge` einschränkbar.** Aus der Aussage mit Untergrenze m
   folgt die mit m' > m, indem man die Funde nach c ≥ m' filtert. Umgekehrt geht
   das nicht.

Daraus folgt: Für die Korrektheit braucht die Ablage kein Raster. Sie kann jede
berechnete Aussage auf die noch fehlenden Lücken zuschneiden.

**Umfang**

Nur Entscheidungen und ihre Folgen, kein Code. Die Achse bleibt „größte Kante a“.
Andere Ordnungsachsen (ungerade Kante, kleinste Kante, Richtungen) siehe „Später andocken“.

### F1 – Wer bestimmt die Grenzen eines abgelegten Bereichs?

| | A: der Lauf (heute) | B: festes Raster der Reihe | C: freie Grenzen, zusammengefasst |
| --- | --- | --- | --- |
| Grenzen | Pakete des Laufs | Vielfache einer Rastergröße R je Reihe | beliebig; angrenzende Aussagen desselben Laufs werden vereinigt |
| Paketgröße in der Ablage | ja | nein, aber R | nein |
| Zeilen bei Paketgröße 1 | eine je Kante | eine je Rasterzelle | eine je zusammenhängendem Laufstück |
| Ränder der Auswahl | kein Problem | angeschnittene Zellen brauchen doch freie Grenzen | kein Problem |
| Schema | unverändert | `series` erhält R; Bereiche auf R | Funde und Prüfungen verweisen auf a statt auf einen Bereichsanfang |

Empfehlung [CA]: **C**. B braucht an den Rändern ohnehin freie Grenzen. Bei C
entsteht das Raster nur in der Bedienung (M4) als Planungshilfe, die Ablage selbst
bleibt rasterfrei. Ein Fund gehört dann zur Reihe und zu seinem a, nicht zu einer Zeile.

### F2 – Wo beginnt das Raster der Bedienung (M4)?

- **ab 1:** Zellen [kR + 1, (k + 1)R]. Fortsetzungen und mehrere Läufe treffen
  dieselben Grenzen, unabhängig von Auswahl und Lücken.
- **ab Auswahlstart:** wie heute; jede Fortsetzung verschiebt die Grenzen.

Empfehlung [CA]: **ab 1**. Der Core plant Pakete künftig auf diesem Raster
(Pakete schneiden an Rastergrenzen ab). `PackageTuning` schlägt nur Vielfache von R vor.

### F3 – Was heißt „nur fehlende Bereiche übernehmen“?

- **Suchlauf:** Beim Speichern liest die Ablage die aktuelle Abdeckung. Jede
  gehaltene Aussage wird auf die Lücken zugeschnitten (Eigenschaft 1). Was ein
  anderes Fenster oder ein CLI-Prozess inzwischen abgelegt hat, bleibt unverändert.
- **Prüflauf und Nachprüfung:** Ein Prüfergebnis ist ein Ereignis, keine Abdeckung.
  Es wird immer angehängt, auch wenn ein anderer Prüflauf denselben Bereich schon
  geprüft hat. Gesicherte Funde ändern sich nie, weil Bereiche sich nicht
  überlappen. Ein Prüfergebnis bleibt deshalb dauerhaft gültig.
- **Prüfeinheit:** Bei C prüft der Prüfer in eigenen Paketen und legt das Ergebnis
  je Paket ab (`checks` mit eigenen Grenzen). „Bestätigt“ ist der Teil der Abdeckung,
  den übereinstimmende Prüfungen eines anderen Suchwegs überdecken. Eine Abweichung
  ist dann auf ein Prüfpaket eingegrenzt, nicht auf einen ganzen Bereich.

Empfehlung [CA]: wie beschrieben. Nachprüfung bleibt ein Prüflauf mit `recheck`.

### F4 – Bildet eine kleinere `minEdge` eine eigene Reihe?

- **a) eigene Reihe (heute):** einfach. Doppelte Rechnung, wenn beide Reihen gepflegt werden.
- **b) abgeleitete Sicht:** Eine Reihe mit `minEdge` m beantwortet Fragen für jedes
  m' > m durch Filtern (Eigenschaft 2). Kein Schemaumbau, nur Lesen.
- **c) Streifen nachrechnen:** Nur m ≤ c < m' rechnen. Dafür bräuchte der Core eine
  Obergrenze für c als neue Vertragsachse, die heute kein Suchweg kennt.

Empfehlung [CA]: **a** jetzt beibehalten, **b** als „Später andocken“. M3 Schritt 4
erweitert nur in a. Eine andere `minEdge` ergibt eine neue Reihe, eine Nachfrage
ist nicht nötig. c nur nach eigenem Entwurf.

### F5 – Wie hält ein ungesicherter Lauf seine Pakete?

Als Liste berechneter Aussagen (`EulerCore.Batch`: Grenzen, Ziegel, Rechenzeit) im
Arbeitsspeicher. Das ist der `WriteBuffer` ohne Frist. Speichern führt F3 aus.
Verwerfen leert die Liste. Erweitern hängt weitere Aussagen an. Der Lauf-Eintrag
entsteht erst beim Speichern (Entscheidung vom 20.12.2026).

Empfehlung [CA]: so umsetzen. Die Paketzeiten bleiben Laufdaten (`runs`) bzw.
Forschung ([Paketzeiten](Paketzeiten.md)). Die Ablage braucht sie nicht für die Gültigkeit.

### F6 – Wie ist eine Reihe eindeutig? [VI]

Heute ist `series.name` eindeutig, eine Zeichenkette aus Suchweg, Optionen und
Untergrenze (`Contract.series`). Die Spalten `path`, `options` und `lower_edge`
stehen daneben, ihre Übereinstimmung prüft `SQLiteStore.check()` nachträglich.

Entscheidung: Die Eindeutigkeit liegt auf den Spalten,
`UNIQUE (path, options, lower_edge)`. `options` bleibt der sortierte Text
`key=value,…` (`SQLiteStore.optionsText`). Der Name wird daraus abgeleitet, als
erzeugte Spalte oder in Swift. Die nachträgliche Namensprüfung entfällt. Eine
spätere Ordnungsachse wird eine weitere Spalte im selben Schlüssel.

### Folgen für das Glossar

- **Aussage** (neu): berechnetes Ergebnis eines a-Bereichs unter einem Suchvertrag.
- **bestätigt** (neu): gesichert und durch einen übereinstimmenden Prüflauf eines
  anderen Suchwegs überdeckt; ergänzt „berechnet / gesichert“.
- **Bestandsbereich:** Der Satz „höchstens ein Paket“ entfällt bei F1 = C.
- **Ordnungsachse** (neu, nur falls „Später andocken“ kommt): die Kante, nach der
  Bereiche, Pakete und Abdeckung zählen; heute die größte Kante.

### Später andocken

- **Andere Ordnungsachse** (IntBrick64/ij-Raster, kleinste Kante): `series`
  bekommt eine Achse. `Coverage` und `Contract` zählen je Achse. Reihen
  verschiedener Achsen lassen sich nicht vergleichen, nur ihre Ziegel.
- **`minEdge` als Sicht** (F4 b): Leseabfrage auf die Reihe mit der kleinsten passenden Untergrenze.
- **Reservierungen paralleler Fenster** (siehe „Danach“ in den Projektnotizen):
  werden in F3 beim Zuschneiden zusätzlich abgezogen.

**Vorgehen**

1. Schemaänderung (F1, F3, F6) als eigener Schritt vor dem Halten der Pakete:
   Funde an Reihe und a, Prüfergebnisse mit eigenen Grenzen, Vereinigen
   angrenzender Bereiche desselben Laufs, Reihe eindeutig über ihre Spalten.
   Erproben mit eigener Ablage (`--store`), bestehende Ablagen übernehmen
   (vereinigen ist verlustfrei). Glossar „Bestandsbereich“ und „Fund“ anpassen.
2. M3 übrige Schritte auf dieser Grundlage (F3 bis F5). M4 übernimmt F2.

**Prüfung**

- Für dieselbe Auswahl ergibt die Ablage dieselben Funde und dieselbe Abdeckung,
  egal mit welcher Paketgröße, Workerzahl oder in wie vielen Läufen gerechnet wurde.
- Ein Lauf mit Paketgröße 1 legt nicht mehr Zeilen ab als einer mit Paketgröße 10.000 (bei F1 = C).
- Speichern nach einem parallel abgelegten Teilbereich lässt diesen unverändert
  und ergänzt nur den Rest (F3).
- Der [Dauertest](../Experimente/Dauerlauf/README.md) besteht weiter.
