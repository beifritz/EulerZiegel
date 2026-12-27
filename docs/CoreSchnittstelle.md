# Core-Schnittstelle

Suchwege, Vertrag und asynchrone Schnittstelle des Frameworks `EulerZiegelCore`. Einstieg: [Quellstruktur](../README.md#quellstruktur).

## Suchwege und Typen

Die sechs Suchwege sind nach Algorithmus und Modus benannt: `Euclid.DirectSearch`,
`Euclid.SidePairSearch`, `BruteForce.DirectSearch`, `BruteForce.SidePairSearch`,
`Gaussian.DirectSearch` und `Gaussian.SidePairSearch`. Jeder Suchweg ist ein Typ, der
`SearchPath` erfüllt; Fähigkeiten, Optionsachsen und Phasennamen für Fortschrittsanzeigen
beschreibt er selbst, `EulerCore.Path` veröffentlicht sie für CLI, GUI und Profil.
Die Seitenpaarsuchen teilen die `SidePairTable`: Je Verfahren erzeugt der Suchweg die
Paare, `SidePairTable.add` trägt sie getrennt nach ungeraden und geraden Partnern ein und
prüft beim Eintragen nur gegen die Partner, mit denen genau eine Kante ungerade ist.
Dabei legt jeder aktive Bereich für jede mögliche größte Kante eine Array-Zeile
an; große Paketgrößen und viele Worker können entsprechend viel Speicher belegen.
Die Vorbereitung erfolgt beim Start der Batch-Folge; die Suchwege werden nicht
vorab ausgeführt. `batches` liefert die Ergebnisse bereichsweise.

Ein `Brick` prüft bei öffentlicher Initialisierung Kantengrenzen und seine drei Flächen.
Kantengrenzen `1 ≤ Kante ≤ maximumEdge` prüft der Core nur an der Grenze
(`EulerCore.Configuration`, `Brick(a:b:c:)`); innen gelten sie als Vorbedingung.

## Vertrag des Core

Der Core rechnet nur, was Suche und Ergebnisreihe brauchen; Darstellung, Auswertung
und Speicherung liegen außerhalb.

| Richtung | Inhalt |
| --- | --- |
| Eingang | `EulerCore.Configuration` (Kantengrenzen, Auswahl, Suchweg, Optionen, Worker, Paketgröße) und `EulerCore.AddOns` |
| Ergebnis | `EulerCore.batches`: je Bereich primitive `Brick` (a > b > c), optional Tripelzahl und Filterzähler als Rohzahlen, Suchvertrag |
| Laufzeit | `EulerCore.Progress.Snapshot`: Anteile, Bereichszahlen, Dauern |
| Beschreibung | `EulerCore.Path.all`: Kennung, Optionsachsen, Add-ons, Fähigkeiten, Kurzbeschreibung, Phasennamen, Filterzählergruppen und Referenzoptionen (`isReference(options:)`) |
| Suchraum | `EulerCore.CombinationFates`: Schicksal je Kantenkombination ohne Lauf, für Suchwege mit `Path.classifiesCombinations` |
| Prüfung | `EulerCore.Error`, `EulerCore.maximumEdge`, `version`, `gitRevision` |
| Reihen | `EulerCore.Contract` mit `series`, `EulerCore.Coverage`, `remaining(after:)`, `EulerCore.Check` |

Außerhalb berechnet: Vielfache (`Brick.multiples(upTo:)` als Hilfe), Volumen,
Diagonal-Näherungen, Anteile und formatierte Ausgabe der Filterstatistik, Formatierung, Profile,
Laufdaten und Ablage.

`Edge` bezeichnet Kantenwerte und ist ein öffentlicher Alias für `Int`;
`SquareSum` bezeichnet intern Flächenquadrate und ist ein Alias für `UInt64`.
Der interne Typ `Side` hält einen positiven Kantenwert und berechnet bei Bedarf
sein Quadrat. Auch Euklid-Zwischenwerte oberhalb der Suchgrenze sind möglich;
die Aufrufer müssen vor Quadrat- und Diagonalenberechnungen deren Wertebereich
sicherstellen. Seitentabellen und der direkte Euklid-Graph nutzen `Side`.
Die Aliase prüfen keine Werte; Indizes und Zähler bleiben `Int`. Der aktuelle
Suchbereich und die Konvertierung von `maximumEdge` setzen ein mindestens 64 Bit
breites `Int` voraus. Bei einem Wechsel des Grundtyps müssen insbesondere
Paketgrößen, Indizes, Umrechnungen und Überlaufgrenzen erneut geprüft werden.
`CoreGlobal.swift` bündelt die interne Kantengrenze und den gemeinsamen Vertrag;
`EulerCore.maximumEdge` stellt dieselbe Grenze öffentlich bereit. Die Konfiguration
validiert Eingaben einmal. Interne Aufrufer gewährleisten ihre Voraussetzungen;
`assert` prüft ausgewählte Voraussetzungen nur in Debug-Builds.

## Schicksal je Kantenkombination

`EulerCore.CombinationFates(configuration:)` wählt die Filterregeln des Suchwegs einmal und
liefert mit `fate(a:b:c:)` für a > b > c ≥ Untergrenze den ersten verwerfenden Schritt
(`lowerBound`, `parity`, `residue`, `square`) oder den Fund (`brick`, `nonPrimitive`). Es
läuft keine Suche; Grundlage ist das Suchraumbild. Die Prüfreihenfolge folgt der Suche: erst
das Paar (a, b), dann c mit (a, c) und (b, c). Suchwege bieten das über die Fähigkeit
`ClassifiesCombinations` an, zurzeit nur Brute Force direkt; für andere ist der Initializer
nil. Ein Test zählt alle Kantenkombinationen bis 250 und vergleicht sie je Schicksal mit der
gewichteten Filterstatistik eines Laufs sowie die Funde mit den gefundenen Ziegeln.

## Asynchrone Schnittstelle

Der Sucheinstieg nimmt eine unveränderliche, validierte Konfiguration an:

```swift
let configuration = try EulerCore.Configuration(
    from: 1, to: 1000, algorithm: .euclid, mode: .sidePairs,
    workers: 3, rangeSize: 250
)
let addOns = EulerCore.AddOns(enabled: true, tripletCount: true)
for try await batch in EulerCore.batches(configuration, addOns: addOns) {
    print(batch.edges, batch.bricks, batch.tripletCount as Any)
}
```

GUI, CLI und Ablage verwenden `EulerCore.forEachBatch`. Damit erreicht ein Abbruch
die Rechentasks auch während der Verarbeitung eines Pakets.

Mit einer `EulerCore.RunControl` liefert der `RangeExecutor` jedes Paket in Teilstücken
von höchstens etwa einem Liefertakt (`configuration.tick`, Standard 1 s; Ausführungsparameter,
nicht Teil des Suchvertrags). Jeder Worker beginnt mit einer Kante je Aufruf und verdoppelt
die Aufrufgröße, solange ein Aufruf kürzer als ein Viertel Takt dauert; so bleiben die festen
Kosten je Aufruf (bei Euklid rund 1 ms) klein. Jedes Teilstück wird einzeln vergeben, eine Pause
greift deshalb nach dem laufenden Teilstück. Fortsetzungen begonnener Pakete haben Vorrang.
Den Paketfortschritt meldet der Executor je Teilstück; der Fortschritts-Hook des Suchwegs
meldet innerhalb eines Aufrufs, `EulerCore.Progress` rechnet Teilbereiche auf ihr Paket um. Ohne Steuerung liefert jedes Paket genau einen Batch.
`RunControl.outstandingChunks` nennt die vergebenen, noch nicht gelieferten Teilstücke, auf die eine
angeforderte Pause wartet. GUI und CLI übergeben immer eine Steuerung; die CLI pausiert per `SIGUSR1`
oder Ctrl-Z und setzt per `SIGUSR2` oder `fg` fort.
Das Paketraster beginnt bei Kante 1. Jedes Auswahlintervall schneidet die
Rasterzellen unabhängig von seinen Nachbarn. `Configuration.packageCount(in:size:)`
zählt diese Pakete ohne Aufzählung. `configuration.package(containing:)` nennt das Paket einer Kante, `batch.joined(with:)`
vereinigt direkt anschließende Teilstücke desselben Laufs; die Ablage fasst so die
Teilstücke eines Pakets vor dem Sichern zusammen.
Für laufende Ergebnisse liefert `EulerCore.batches(configuration)` einen
`AsyncThrowingStream` abgeschlossener, disjunkter Bereiche in Abschlussreihenfolge.
Jedes Element enthält Bereichsgrenzen, Ziegel und den zugehörigen optionalen
Tripelcount; die Ziegel innerhalb eines Batches haben keine garantierte Reihenfolge.
Ohne Add-on-Einstellungen werden weder Fortschritt noch Tripelzahl erfasst;
`tripletCount` ist dann `nil`. Ein optionales Fortschrittsobjekt wird über
`EulerCore.AddOns` übergeben. `sidePairCapacity` reserviert in der Seitenpaartabelle Plätze
je belegter Partnerliste; standardmäßig ist der Wert 0. `cancellation` prüft innerhalb
eines Bereichs auf Abbruch. `filterStatistics` liefert bei Brute Force, Gauß und Euklid SidePairs je Batch
`EulerCore.FilterStatistics`; `signposts` markiert Bereiche für Instruments.
Der Hauptschalter deaktiviert alle Zusatzleistungen. Jeder Batch trägt den
Suchvertrag des Laufs (`EulerCore.Contract`: Suchweg, vollständige Optionen,
Kantengrenzen, Core-Version; `Codable`), die Grundlage für Herkunft und
Vollständigkeit gespeicherter Ergebnisse. Workerzahl, Paketgröße und Add-ons
gehören nicht dazu, weil sie keine Ergebnisse ändern.
Mehrere Worker müssen nicht aufeinander warten. Die Folge beginnt
ihre Arbeit beim Erstellen und unterstützt kooperativen Task-Abbruch.

Der Bereich gilt für alle drei Kanten. Die maximale Kante ist
`EulerCore.maximumEdge` (3.037.000.499). Ungültige Einstellungen werfen
`EulerCore.Error` bereits bei Erstellung der Konfiguration; Abbruch wirft
`CancellationError`. Die Batches umfassen Skalierungen; ihre Reihenfolge hängt
vom Abschluss der Bereiche ab. `tripletCount` zählt erzeugte
Tripel/Seitenpaare einschließlich Skalierungen; bei abgeschalteter Zählung und
bei direkter Brute Force ist es `nil`.

Bereichsauswahl: `EulerCore.Configuration(…, selection: [201...300, 801...1000])`
sucht nur diese Bereiche größter Kanten. Die Bereiche liegen innerhalb der
globalen Grenzen, sind aufsteigend und überlappen nicht (angrenzend ist erlaubt);
sonst folgt `EulerCore.Error.emptySelection`, `.selectionOutsideEdges` oder
`.overlappingSelection` mit den betroffenen Bereichen. Profil und CLI prüfen die Auswahl
nicht selbst, sondern geben diese Meldungen weiter (nur `start ≤ end` je Bereich
prüft das Profil, weil sonst kein Bereich entsteht). Die globale Untergrenze gilt
weiter für die kleineren Kanten: Bei `1...1000` liefert die Auswahl `201...300`
auch `(240, 117, 44)`. Suchvertrag und Vorbereitung bleiben global; jeder
ausgewählte Bereich wird ab seiner Untergrenze in Stücke zu `rangeSize` zerlegt,
und der Fortschritt zählt nur diese Stücke. So lassen sich fehlende Bereiche
eines Laufs mit demselben Suchvertrag nachrechnen.

`SearchDispatcher` wählt die Bereichsfunktion und bereitet sie einmal pro Lauf vor.
`RangeExecutor` verwaltet Bereiche, begrenzte Parallelität und Abbruch für beide Sucheinstiege;
auch ein einzelner Worker läuft in der Task-Gruppe. Teilbereiche
begrenzen nur die größte Kante; kleinere Partner beachten die globalen Grenzen.
Euklid/Direkt bereitet einmal den global begrenzten Tripelgraphen seriell vor;
Worker kombinieren daraus Ziegel nach größter Kante. Tripelcounts werden nach
größter Kathete genau einem Bereich zugeordnet. Brute Force/Direkt teilt die
äußere a-Schleife auf. Auch mit einem Worker wird `rangeSize` berücksichtigt.
Der Ablauf kennt weder MN-Parameter noch Seitentabellen. Alle sechs Suchwege
verwenden denselben Bereichsablauf; direkte Brute Force bleibt eine unabhängige
Referenz. Zusätzliche Wrapper oder öffentliche Typen werden nur für konkrete
Aufrufer eingeführt; unterschiedliche Suchverträge bleiben getrennt.

Die öffentliche Suche umfasst `EulerCore.batches`, `EulerCore.forEachBatch` und
`EulerCore.maximumEdge`. Dazu kommen die Typen für Konfiguration, Algorithmus,
Modus, Suchweg (`EulerCore.Path`, Optionen), Suchvertrag, Fehler, Suchergebnis und `Brick`.
Workerzahl, Paketgröße und Priorität sind über `configuration.workers`,
`configuration.rangeSize` und `configuration.priority` lesbar; die separate
`RangeConfiguration` bleibt intern. `EulerCore.Priority` (`foreground`, `alongside`, `idle`)
setzt die Task-Priorität der Rechentasks (`.userInitiated`, `.utility`, `.background`);
sie ist Ausführungsparameter und ändert den Suchvertrag nicht.
Die früheren synchronen Fassaden (`runScan`, `runScanWithCounts`,
`runBruteForceScan`, `generateTriplets`), `isSameParity` und `BrickSearchStrategy`
sind entfernt. Direkte Referenzläufe erfolgen über dieselbe Suche mit `.direct`.

`Euclid.Parameters` und `Euclid.LegPairGenerator` liegen intern unter
`Sources/Core/Algorithms/Euclid`, `LegPair` und `MathHelpers` unter `Sources/Core/Math`. Beide Euklid-Wege nutzen dieselbe primitive Erzeugung
und die gemeinsame enge m-Grenze. Die Ziegelbildung bleibt unterschiedlich,
und direkte Brute Force dient weiter als unabhängige Referenz. Die interne
Tripelerzeugung begrenzt beide Katheten auf den Suchbereich. Der Core benötigt
weder CLI/GUI noch `Sources/Configuration` oder `Sources/Storage`. Die [Core-Diagramme](diagramme/README.md)
zeigen Struktur, Suchwege, Add-ons und innere Schleifen.
