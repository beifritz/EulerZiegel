# Lange Läufe – Priorität beim Scannen und Prüfen

## Ziel

Wie viel Rechenleistung bleibt für Xcode, wenn die App parallel sucht oder
prüft? Der Versuch trennt die Zahl der Worker von der Task-Priorität.

## Voraussetzungen

- MacBook Pro, Apple M1 Pro, acht Performance- und zwei Effizienzkerne,
  16 GB, macOS 27.2.1 (26B131), Xcode 27.3 (27C47).
- Ausgangsstand `8c6b410`, Anwendung 0.22.1 (33), Core 0.17.1 (23).
  Der Messprozess verwendet Swift 6 mit `-O -whole-module-optimization`.
  Er betreibt die GUI-Modelle mit Haupt-Runloop und SQLite ohne Fenster.
  Der parallele Xcode-Build baut das unveränderte Core-Scheme in Release.
- Im Projektverzeichnis ausführen. Für jeden Durchgang ein leeres
  Arbeitsverzeichnis verwenden. Die Skripte benötigen Python 3 und Xcode.

## Umfang

Brute Force Direkt, größte Kanten 1 bis 25.000, Paketgröße 1.000, vier oder
zehn Worker. Keine Kalibrierung, keine Pausen. Jeder Scan beginnt mit einer
leeren Datenbank. Jede Prüfung erhält eine frische Kopie derselben mit Euklid
SidePairs erzeugten Referenz. Die Dev-Datenbank bleibt unberührt.

`build.sh` ändert nur temporäre Kopien von `ScanViewModel`, `CheckViewModel`
und `RangeExecutor`. Es setzt die angeforderte Priorität an beiden
Task-Grenzen und protokolliert je Einstieg die beobachteten Paare aus
`Task.currentPriority.rawValue` und `qos_class_self().rawValue`.
`wait` bezeichnet den Aufrufer vor `worker.value`, `model` den abgelösten
Task des jeweiligen Modells, `executor` den abgelösten Task des Core und
`worker` die Gruppentasks. Der letzte Wert der Spalte ist die Zahl aktiver
logischer Prozessoren. Weder der Schreibpuffer noch die Aktivitätsverwaltung
werden verändert. Die Messpunkte liegen außerhalb der Suchschleifen.

## Vorgehen

1. Messprozess bauen und die Einzelmessungen ausführen.
2. Dieselben Aufträge über die gesamte Builddauer wiederholen.
3. Prioritätsanhebung isoliert prüfen und die Rohdaten auswerten.

```bash
d=docs/Experimente/LangeLaeufe
out=$(mktemp -d)
bash "$d/build.sh" "$out"
python3 "$d/messen.py" "$out"
python3 -B "$d/dauer.py" "$out"
swiftc -O -parse-as-library -swift-version 6 "$d/Warten.swift" -o "$out/warten"
"$out/warten" | sort | uniq -c
python3 "$d/auswerten.py" "$out/daten.csv"
```

[Einzelmessungen](daten.csv) enthalten je zwei Wiederholungen in umgekehrter
Reihenfolge. Pro Kombination laufen Scan und Prüfung jeweils einmal mit
Stop nach 50 ms und einmal vollständig. Bei Fremdlast teilen sich diese
vier Prozesse einen Clean Build, starten nach der Meldung `SwiftCompile normal`
und müssen vor dem Buildende fertig sein. Die Buildzeit ist deshalb innerhalb
dieser vier Zeilen identisch. `offset` zählt ab Versuchsstart vor Prozessstart.
Zeitangaben in der CSV sind Sekunden. Ein Probelauf mit 150.000 Kanten
überschritt bei Hintergrundpriorität das Buildfenster. Deshalb gilt für alle
Vergleichsfälle dieselbe kleinere Auswahl.

Die Laufzeit reicht vom Startaufruf bis zum Abschluss des Modell-Tasks
einschließlich Sicherung und Neuladen. Prozess-CPU-Zeit aus Benutzer- und
Systemzeit über dasselbe Intervall geteilt durch Laufzeit ergibt die mittlere
Zahl genutzter logischer Kerne. Sie umfasst Core, Modell und Ablage.
`maxGap` ist die größte Zeitspanne bis zur ersten oder zwischen zwei
Batch-Übernahmen am MainActor. `stop` misst ab Aufruf von `stop()` bis zum
Task-Ende. Das schließt die Wartezeit vor dem Aufruf aus.

Bei [fortlaufender Last](dauer.csv) wechseln sich vollständige Scans und
Prüfungen ab. Ein separater Thread misst den Build bis zum Prozessende.
Der letzte Auftrag darf darüber hinauslaufen. `runs`, `active`, `cpu` und
`maxGap` beziehen sich auf alle gestarteten Aufträge einschließlich dieses
Überhangs. Prozessstart, Vorbereitung und Ergebnisvergleich erzeugen kurze
Lücken. Diese Reihe prüft die Builddauer bei wiederholter Last.

## Prüfung

Jeder vollständige Scan muss die gesamte Auswahl abdecken und exakt dieselben
33 Ziegel liefern wie die Referenz. Jede vollständige Prüfung muss alle
25 Prüfpakete ohne Abweichung bestätigen. Stop muss einen begonnenen Lauf als abgebrochen
abschließen. Bei Verletzung bricht der Messprozess ab.

### Task-Priorität

In allen 96 Einzelmessungen meldeten Executor und Worker die angeforderte
Priorität und passende Thread-QoS (25, 17 oder 9). Vor `worker.value` hatte
der MainActor-Task stets Priorität 25. Im abgelösten Modell-Task war die
Task-Priorität schon beim Eintritt in 28 von 32 Utility-Fällen und allen
32 Background-Fällen auf 25 gestiegen. Die Thread-QoS am selben Messpunkt
lag noch bei 17 bzw. 9. Der Eintritt kann vor oder nach dem Warten liegen.

Der isolierte Kontrollversuch [Warten.swift](Warten.swift) meldete nach
50 ms in je fünf Wiederholungen mit zusätzlichem Warten auf `worker.value`
immer 25, allein mit Fortsetzung immer die angeforderten 17 bzw. 9.
Der Core liefert über einen asynchronen Stream. In diesem Versuch blieb
der separat gestartete Executor von der Anhebung im Modell unbeeinflusst.

Instruments „Swift Concurrency“ startete den Utility-Scan mit zehn Workern
und 60.000 Kanten. Der Prozess endete erfolgreich, die Aufnahme meldete
„The log archive is corrupt or incomplete and cannot be read“. Das
Diagnoseverzeichnis `/var/db/diagnostics` war nicht lesbar. Die exportierte
`SwiftTaskStateTable` enthielt keine Zeilen. Die Aussagen zur Anhebung
stützen sich auf die Messpunkte und den Kontrollversuch. Eine unabhängige
Bestätigung durch eine vollständige Instruments-Spur fehlt.

### Stop vor Laufbeginn

Bei zwei frühen Stops mit `.background` löste die ursprüngliche
Statusprüfung im Messprogramm einen Trap aus. Die Diagnosewiederholung
zeigte eine leere Laufliste, keine Lieferung und keinen Executor-Eintritt.
`ScanViewModel` prüft den Abbruch bereits vor `StoredSearch.run`.
Daher ist bei einem fehlerfrei abgebrochenen Scan vor dem Executor auch
eine leere Laufliste zulässig. Solche Fälle kennzeichnet das Skript mit
`earlyStop`. Begonnene Läufe müssen den Status `cancelled` haben.
Die beiden abgebrochenen Messblöcke wurden wiederholt. Die CSV enthält
nur vollständige Blöcke. Nach dem Bau lässt sich der frühe Stop mit
`python3 -B "$d/stop.py" "$out"` 50-mal gezielt wiederholen.

### Einzelläufe

Die Spannen zeigen Minimum und Maximum aus zwei Wiederholungen.
Kerne, längste Lieferlücke und Stop beziehen sich auf die Buildlast.
Für die Wirkung auf den gesamten Build ist die Dauerreihe aussagekräftiger.
Die Laufzeiten der kurzen Aufträge enthalten auch feste Start- und
Abschlusskosten. Besonders die erste Buildmessung kann durch kalte Caches
beeinflusst sein.

| Worker | Priorität | Build (s) | Ablauf | Kanten/s allein | Kanten/s mit Build | Kerne mit Build | Längste Lücke (ms) | Stop (ms) |
|---:|---|---|---|---|---|---|---|---|
| 10 | userInitiated | 17.34–19.61 | scan | 184857–190973 | 171303–174893 | 5.86–6.03 | 17.1–18.3 | 1.2–1.4 |
| 10 | userInitiated | 17.34–19.61 | check | 186512–201622 | 165344–171229 | 5.55–5.85 | 18.8–26.1 | 1.6–1.7 |
| 10 | utility | 17.28–17.46 | scan | 172056–188412 | 171589–184326 | 5.30–6.39 | 15.2–21.4 | 1.2–1.4 |
| 10 | utility | 17.28–17.46 | check | 181462–189447 | 164658–172873 | 5.38–5.72 | 12.9–17.4 | 1.9–2.0 |
| 10 | background | 17.14–17.59 | scan | 9034–13133 | 10271–15730 | 1.13–1.73 | 129.2–165.0 | 0.8–1.1 |
| 10 | background | 17.14–17.59 | check | 11865–14330 | 8369–15792 | 0.92–1.75 | 127.4–512.0 | 1.5–1.5 |
| 4 | userInitiated | 16.79–17.44 | scan | 119572–120729 | 113587–118477 | 3.46–3.47 | 14.6–15.5 | 1.2–1.4 |
| 4 | userInitiated | 16.79–17.44 | check | 117189–119495 | 114208–118663 | 3.44–3.47 | 14.5–14.6 | 1.7–1.9 |
| 4 | utility | 16.93–17.30 | scan | 117555–119678 | 116237–117857 | 3.42–3.45 | 15.6–15.7 | 1.3–1.3 |
| 4 | utility | 16.93–17.30 | check | 118170–118772 | 117134–117590 | 3.44–3.45 | 15.1–16.4 | 2.0–2.0 |
| 4 | background | 16.62–17.30 | scan | 13696–14764 | 9667–14099 | 1.06–1.57 | 141.5–260.2 | 1.3–1.3 |
| 4 | background | 16.62–17.30 | check | 12704–13046 | 4772–14609 | 0.53–1.64 | 129.5–463.1 | 1.4–1.4 |

### Fortlaufende Last

Alle 791 Aufträge bestanden die Ergebnisprüfung. Pro Spalte gilt dieselbe
Reihenfolge der Messwerte wie in der jeweiligen Runde der CSV. Die zweite
Runde kehrte die Abfolge der Fälle um.

| Worker | Priorität | Build 1 (s) | Build 2 (s) | Aufträge 1 / 2 |
|---:|---|---:|---:|---:|
| 0 | allein | 17,265 | 16,732 | 0 / 0 |
| 10 | userInitiated | 22,126 | 19,656 | 133 / 124 |
| 10 | utility | 17,709 | 17,015 | 107 / 94 |
| 10 | background | 17,059 | 16,614 | 5 / 10 |
| 4 | userInitiated | 18,120 | 17,051 | 78 / 74 |
| 4 | utility | 17,847 | 17,096 | 75 / 72 |
| 4 | background | 17,143 | 16,355 | 10 / 9 |

Gegenüber dem jeweiligen Solobuild verlängerten zehn Worker mit
`.userInitiated` die Bauzeit um 2,92 bis 4,86 s, mit `.utility` um
0,28 bis 0,44 s. Dafür erledigte `.utility` weniger Aufträge. Bei vier
Workern lagen beide Prioritäten nahe beieinander. Kleine Differenzen bei
nur zwei Wiederholungen erlauben keine belastbare Rangfolge.

Zehn Worker mit `.background` ließen den Build annähernd unbeeinflusst,
erledigten aber nur 5 bzw. 10 Aufträge. Vier mit `.userInitiated`
erreichten 78 bzw. 74 bei 0,32 bis 0,86 s zusätzlicher Buildzeit.
Die größten Lieferlücken lagen dabei unter 66 ms gegenüber bis zu
702 ms mit zehn Hintergrund-Workern. Die Kernzahl beschreibt CPU-Verbrauch.
Sie verrät nicht, auf welchen physischen Kernen die Worker liefen.

### Bedienprobe

Mit `python3 -B "$d/reaktion.py" "$out"` nach den Einzelmessungen separat
ohne Build ausführen. macOS muss Apple Events an Xcode erlauben.
Pro Variante fragt das Skript fünf Sekunden lang im Abstand von etwa
50 ms die Fensterzahl ab. Es speichert nur Antwortzeiten. Parallel wechseln
sich vollständige Scans und Prüfungen ab. Im Modell misst ein zusätzlicher
MainActor-Task die Verspätung beim Aufwachen nach 10 ms. Der letzte Auftrag
kann über die Xcode-Probe hinauslaufen. Die Stichproben erfassen Wartezeit
und Scheduling. Tippen, Scrollen und Zeichnen der App-Fenster bleiben
außerhalb der Messung.

Die [Bedienprobe](reaktion.csv) ergab in allen Fällen für Xcode 15 ms im
Median und 16 bis 18 ms im 95. Perzentil. Auf dem MainActor lagen 95 % der
Verspätungen mit zehn Workern bei `.userInitiated` bis 9,57 ms, bei
`.utility` bis 2,57 ms und bei `.background` bis 2,60 ms. Mit vier Workern
lagen die drei Werte zwischen 2,58 und 2,61 ms. Ein einzelnes kurzes
Messfenster pro Fall reicht nur als Hinweis.

### Folgerung [CA]

Für einen Nebenhermodus zuerst zehn Worker mit `.utility` im sichtbaren
Fenster erproben. Diese Kombination hielt die Builddauer nahe am Solobuild
und erreichte mehr Aufträge als vier Worker mit `.userInitiated`.
Der Versuch beschränkt sich auf Brute Force Direkt auf einem M1 Pro.
Profile, Schema und Voreinstellungen bleiben unverändert. Für Liefertakt,
Durchsatz, Restzeit und Kalibrierung zählt weiter die verstrichene Zeit
ohne bestätigte Pausen. CPU-Zeit ist ein Prozesswert und lässt sich bei
gleichzeitigen Läufen nicht eindeutig aufteilen.
