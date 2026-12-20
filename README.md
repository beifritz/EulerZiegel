# EulerZiegel

Ein freies Forschungs‑ und Hobbyprojekt rund um Mathematik und Swift. Im Mittelpunkt stehen Neugier, Experimente und das saubere Umsetzen von Ideen – ohne Produktdruck.

## Warum dieses Projekt?

Ich verbinde meine Freude an Mathematik und Programmierung mit dem Entdecken. Ziel ist eine kompakte Swift‑Implementierung, die das Rechnen und Visualisieren von Euler‑Ziegeln (auf Basis pythagoräischer Tripel) ermöglicht – als Spielwiese für Ansätze, Performance und Tooling (Xcode, Swift, KI).

## Überblick

Das [Experimentverzeichnis](docs/Experimente/README.md) führt zu den Auswertungen und Messskripten.

- Kommandozeile und einfache SwiftUI-Oberfläche mit gemeinsamen JSON-Laufprofilen.
- Trennung von Berechnung, Datenmodell und Darstellung.
- Iteratives Vorgehen: erst lauffähig, dann gezielt optimieren.

## Ziele

- Vollständige, nachvollziehbare Ergebnisse für klar begrenzte Suchbereiche auf dem
  eigenen Mac (derzeit routinemäßig bis 10 Mio., Kantengrenze `EulerCore.maximumEdge`).
- Verfahren vergleichen: Brute Force als unabhängige Referenz, Euklid und Gauß als
  schnelle Verfahren. Das Zielbild steht in [ProjectNotes](docs/ProjectNotes.md).

## Verfahren (Kurzfassung)

1) Brute Force  
   Prüft Kathetenpaare direkt, optional mit Paritäts- und Residuenfilter.
   Einfach, rechenintensiv, unabhängige Referenz.

2) Euklid  
   Erzeugt primitive Tripel über m/n (oder den Berggren-Baum), skaliert und kombiniert sie.

3) Gauß  
   Bestimmt die Partner jeder Kante aus ihrer Primfaktorzerlegung über Gaußsche Zahlen,
   ohne globale Vorbereitung.

Die Ergebnisse liegen im Speicher; die dauerhafte Speicherung ist noch offen.

## Nutzung

Voraussetzungen: macOS 15 oder neuer; Entwicklung mit aktuellem Xcode. Xcode 16.4
(Swift 6.1) soll ebenfalls bauen, ist aber nicht regelmäßig geprüft.

CLI und GUI verwenden dasselbe Profilformat. Ein Beispiel liegt in
[Profiles/CoreTests/vergleich.json](Profiles/CoreTests/vergleich.json).

### App mit CLI archivieren

In Xcode das Scheme `EulerZiegelApp (Release)` und „Any Mac“ wählen und über
„Product → Archive“ archivieren. Die App enthält GUI, CLI und das gemeinsame
Core-Framework für Intel und Apple Silicon. Die komplette App übertragen.
Liegt sie in `/Applications`, startet die CLI im Terminal so:

```sh
/Applications/EulerZiegelApp.app/Contents/MacOS/eulerziegel --ranges 1-3000
```

### CLI

Nach dem Build das CLI-Binary mit einem Profilpfad starten:

```sh
eulerziegel --profile Profiles/CoreTests/vergleich.json
eulerziegel --profile Profiles/CoreTests/vergleich.json --all
```

Die Beispiele setzen voraus, dass das Binary im Suchpfad liegt und das
Arbeitsverzeichnis der Projektordner ist. In Xcode unter
**Scheme → Run → Arguments** beispielsweise `--profile` und den absoluten
Pfad zu `Profiles/CoreTests/vergleich.json` eintragen. Relative Profilpfade beziehen sich
auf das Arbeitsverzeichnis des gestarteten Prozesses.

Algorithmus und Ausführungsmodus sind getrennt wählbar:

```sh
eulerziegel --ranges 1-1000 --algo euclid
eulerziegel --ranges 1-1000 --algo brute-force --option parity=on --option residues=on --workers 4 --range-size 250
eulerziegel --ranges 1-1000 --algo euclid --mode direct
eulerziegel --ranges 1-1000 --algo brute-force --mode direct --option parity=on --option residues=on
eulerziegel --ranges 1-1000 --algo gaussian --mode direct --option masks=all
```

Standard: `--algo gaussian --mode direct`, alle Optionen auf Standard, ein Worker, Bereichsgröße 100.000 und CLI-Suchbereich `1...100`. Ohne `--mode`
gilt der bevorzugte (schnellste) Weg des Verfahrens: Euklid und Brute Force `side-pairs`,
Gauß `direct`; die GUI wählt ihn beim Wechsel des Algorithmus. `--capabilities` markiert
ihn mit „(bevorzugt)“.

| Algorithmus | `direct` | `side-pairs` |
| --- | --- | --- |
| `euclid` | Ursprüngliche Tripelreferenz | MN-Seitenpaare mit gemeinsamer Ziegelsuche |
| `brute-force` | Direkte Kantenkombinationen | Brute-Force-Seitenpaare mit gemeinsamer Ziegelsuche |
| `gaussian` | Partner je Kante paarweise prüfen, ohne Seitenpaartabelle | Partner je Kante aus Gaußschen Zahlen mit gemeinsamer Ziegelsuche |

`--option <Achse>=<Wert>` (mehrfach) wählt die Optionen des Suchwegs. Jedes
Verfahren hat eigene Achsen; der Core beschreibt sie (`EulerCore.Path`), und
`eulerziegel --capabilities` listet sie mit Werten und Standards:

- Euklid: `generator=mn|mn-step|berggren` – primitive Paare per m/n mit Prüfung,
  m/n in Zweierschritten (Parität per Schrittweite) oder Berggren-Baum (ohne ggT).
- Brute Force: `lowerBound=off|on` (dynamische Unterkante, Standard `on`),
  `parity=off|on` (zwei ungerade Kanten überspringen, bei der
  Direktsuche über Schrittweiten), `residues=off|on` (Quadratreste modulo 16).
- Gauß: `masks=half|all` (eine Maske je Komplementpaar oder alle) und
  `factors=sieve|trial` (segmentiertes Sieb oder Probedivision).

Mit `--algo brute-force --option lowerBound=off` beginnt die Partnersuche
beim Profilminimum. Die GUI bietet dieselbe Achse unter „Suchweg“ an.
Profile ohne die Achse verwenden `on`. Beide Werte bilden eigene Ergebnisreihen.
Frühere Brute-Force-Reihen ohne diese Achse bleiben lesbar und werden durch
neue Läufe nicht fortgesetzt.

Alle Suchwege melden nur primitive Ziegel (ggT der Kanten 1); jeder Ziegel ist ein
Vielfaches genau eines primitiven. Wer skalierte Ziegel braucht, bildet sie selbst
(`Brick.multiples(upTo:)`). Alle SidePairs-Wege und Gauß direct haben dafür einen
Schnellpfad: Sie überspringen Katheten `≡ 2 (mod 4)` und prüfen je Kante nur Paare mit
genau einer ungeraden Kante. Euklid direct und Brute Force direct suchen alle Ziegel und
filtern; sie bleiben so die unabhängige Gegenprobe. `--capabilities` zeigt das in der
Spalte `primitiv`. Die Tripelzahl zählt auf allen Wegen nur Seitenpaare ohne Kathete
`≡ 2 (mod 4)`, also die, die in einem primitiven Ziegel vorkommen können.

Optionen verändern nie die gefundenen Ziegel, nur den Weg dorthin. Eine Option,
die der Suchweg nicht kennt, ist ein Fehler. `gaussian/direct` braucht weniger
Speicher und ist schneller als `gaussian/side-pairs` (siehe
[Auswertung zu Gauß direkt](docs/Experimente/GaussDirekt/README.md)).

Alle sechs Suchwege unterstützen mehrere Worker und Teilbereiche. Die CLI gibt
die Sucheinstellungen vor dem Start und in der Abschlussübersicht aus.
CLI-Zahleneingaben werden mit dem regionalen Zahlenformat von Foundation gelesen
(beispielsweise `1000` oder `1.000` bei deutscher Region). Der Parser kann
einen gültigen Zahlenanfang übernehmen: `1x` wird beispielsweise als `1`
gelesen. Zahlen in
GUI und CLI werden entsprechend dem Regionsformat ausgegeben. JSON-Profile
enthalten weiterhin unformatierte Zahlen. `--workers` und `--range-size` erwarten positive ganze Zahlen.
`--tune` schlägt beide Werte aus den gewählten Bereichen und den aktiven Prozessorkernen vor
(Regel wie „Automatisch abstimmen“ in der GUI); ausdrücklich angegebene `--workers`/`--range-size`
haben Vorrang. Mit `--check` ist `--tune` nur zusammen mit `--ranges` möglich.
`--ranges` wählt Bereiche der größten Kante `a` (Standard `1-100`), z. B. `--ranges 1-1000000` oder
`--ranges 201-300,801-1000`; ein einzelner Wert `500` steht für `500-500`. `b` und `c`
sind nur durch `--min-edge` (kleinste Kante `c`, Standard 1) begrenzt;
`--ranges 1000-2000` liefert also alle Ziegel mit `a` in 1000…2000, auch
`(1440, 264, 170)`. Bereiche müssen aufsteigend sein und dürfen sich nicht überlappen
(siehe Bereichsauswahl unten). Ein `--min-edge` über 1 bildet eine eigene Ergebnisreihe und
schließt Ziegel mit kleinerem `c` aus; wegen `c ≥ √(2a+1)` betrifft das nur
`a ≤ (L²−1)/2`. Die Ausgabe nennt die Einstellungen und die Tripel-/Seitenpaaranzahl;
nur direkte Brute Force liefert keinen Count. Seitenpaare entstehen pro Lauf,
es gibt keinen dauerhaften Cache.

`--profile` darf mit `--all`, `--add-ons on|off`, `--cancellation on|off`,
`--progress on|off`, `--triplet-count on|off`, `--filter-stats on|off`,
`--signposts on|off` und `--side-pair-capacity <zahl>` kombiniert werden. Die Optionen überschreiben für diesen
Lauf die Profileinstellungen. Die CLI gibt vor dem Lauf einen Startblock aus
(Profil, Suchweg, Lauf, Add-ons, Rechner, bei Ablage Datei, Reihe und Abdeckung) und
danach einen Endblock mit dem Ergebnis (Ziegelzahl, Tripel, Filter, Dauer, bei Ablage
Bestand und Rechenzeit der Bereiche) und der sortierten, nummerierten Ziegelliste:
ohne `--all` die ersten und letzten drei Ziegel, mit `--all` alle. Beim Prüflauf
zeigt die Zeile „Lauf“ die tatsächlich geprüften Bereiche und die angepasste
Bereichsgröße. Fortschritt, Ziegelzahl und Laufzeit stehen auf stderr und werden etwa
sekündlich als kompakte Zeile ausgegeben, z. B. `Suche 38 % | Bereiche 21/60 | Ziegel 959 | 3,009s`;
jede Zeile zeigt die gerade aktive Phase. Beim Scan zeigt ein Balken aus `#` und `-` den
gesamten Suchfortschritt im freien Platz der Terminalzeile. Bei umgeleitetem stderr
entfällt der Balken. Prozentwerte berücksichtigen auch angefangene Pakete. Die Zeile „Dauer“ im Endblock nennt
zusätzlich Dauer und Anteil der Vorbereitung. Ctrl-C bricht kooperativ ab, gibt empfangene Ergebnisse
als unvollständig aus und liefert Exitcode 130. Ungültige Argumente oder Profile
liefern Exitcode 2.
Bei aktivem Fortschritt zeigt die CLI für Scan und Prüfung nach der ersten
Paketwelle eine geschätzte Restzeit und im Endblock die Laufzeitanalyse.
Mit `--progress off` entfallen Fortschrittszeilen und Analyse. Die Abschlussdauer bleibt sichtbar.
`--add-ons off` schaltet alle Add-ons ab (Abbruch innerhalb eines Bereichs,
Fortschritt, Tripelzählung, Seitenpaar-Reservierung, Filterstatistik, Signposts);
die gespeicherten Einzeleinstellungen bleiben erhalten.

### GUI

Im Scheme `EulerZiegelApp` die App starten; `EulerZiegelApp (Release)` startet
sie mit der optimierten Release-Konfiguration. In der Seitenleiste ist „Scan“
vorausgewählt. Die drei Bereiche „Profil“, „Core“ und „Ziegelliste“ teilen sich
die verfügbare Fensterhöhe. Die Kopfzeile klappt den jeweiligen Bereich ein oder
aus. Die Griffe zwischen geöffneten Bereichen lassen sich nach oben und unten
ziehen. Die Kopfzeile „Core“ enthält rechts die Laufsteuerung. Sie bleibt
auch bei eingeklapptem Cockpit sichtbar. Ein Klick auf den Titel oder den
Pfeil links klappt das Cockpit um.

**Pause und Fortsetzen** funktionieren bei freien und gespeicherten Scans
sowie bei Prüfungen, auch bei ausgeschaltetem Fortschritt. „Pause“ sperrt
die Vergabe neuer Pakete. Während „Pause angefordert“ laufen Vorbereitung
und bereits vergebene Pakete aus. „Fortsetzen“ kann die Anforderung schon
jetzt zurücknehmen. Sind alle Pakete vergeben, endet der Lauf regulär.

„Pausiert“ erscheint, sobald die letzten Lieferungen verarbeitet sind.
Die Uhr und die Phasensymbole halten an. „Fortsetzen“ arbeitet im selben
Lauf weiter. „Stop“ beendet auch einen pausierten Lauf. Ein teilweise
geprüfter Bestandsbereich bleibt dann offen. Die Pause gilt nur in der
laufenden App. Bestätigte Pausen zählen weder zur angezeigten noch zur
gespeicherten Laufzeit. Das Auslaufen zählt zur aktiven Zeit.

Bei genügend Breite stehen die Profilkarten nebeneinander. Die Auswahl eines
Ziegels zeigt seine Details rechts neben der Tabelle.

Unten in der Seitenleiste zeigt „Datenbank“ die aktive Datei an. „Öffnen…“
lädt eine vorhandene `.sqlite`-Datei. „Neu…“ legt eine leere Datenbank unter
einem freien Dateinamen an. „Schließen“ gibt die Ablage frei und entfernt
ihre Daten aus der Anzeige. Die Datei bleibt erhalten. Während des Ladens
oder Speicherns sind diese Aktionen gesperrt.
„Zuletzt“ öffnet die zuletzt erfolgreich geladene oder neu angelegte Datei
per Klick. Der Pfad bleibt nach dem Schließen und nach einem Neustart lokal
gespeichert. Die App startet ohne geöffnete Datenbank.
Die Tabelle unter „Reihen“ zeigt je Reihe den Namen, die Anzahl der Bereiche, die größte
abgedeckte Kante, die Anzahl der Ziegel und getrennte Anzahlen für ausschließlich selbst
geprüfte, unabhängig geprüfte und abweichende Bereiche. Je Bereich und Prüfer
(Suchweg und Optionen) gilt der jüngste Eintrag in `checks`. Eine aktuelle
Abweichung hat Vorrang vor Erfolgen anderer Prüfer, danach zählt die unabhängige
Prüfung vor der Selbstprüfung. Die Historie bleibt erhalten.
Bei einer Reihe ohne abgedeckte Bereiche steht „–“ für die größte Kante.

**Scan und Prüfen** wechseln über den Umschalter im Kopf der Scan-Ansicht.
„Prüfen“ ist verfügbar, sobald die geöffnete Datenbank mindestens eine Reihe mit
berechneten Bereichen enthält. Beim ersten Wechsel ist die erste solche Reihe
ausgewählt. Das Menü neben dem Umschalter wechselt die Reihe. „Prüfen…“ unter
„Reihen“ (Knopf oder Kontextmenü) öffnet dieselbe Ansicht mit der gewählten Reihe.
Erst „Prüfen“ in der Kopfzeile „Core“ startet den Lauf. Der Prüfplan unten zeigt den Umfang.

Der Prüfstand im Bestand gilt für die gesamte Reihe und alle Prüfverfahren.
„Offen“ bezeichnet Bereiche ohne gespeicherte Prüfung. Abweichungen werden
separat ausgewiesen. Die Prüfungen insgesamt und je Bereich enthalten auch
Wiederholungen. Unterschiedliche Häufigkeiten erscheinen als Spanne, z. B.
„0–3 je Bereich“. Nach dem Lauf wird der Bestand aktualisiert.

„Bestand und Prüfung“, „Core“ und „Abweichungen“ ersetzen im Prüfmodus die
Scan-Bereiche. Untergrenze und Abdeckung sind schreibgeschützt. Suchweg,
Optionen und Add-ons stammen aus einer Kopie des Scan-Profils. Änderungen am
Prüfverfahren lassen das Scan-Profil unverändert. Beim Umschalten bleiben
Prüfeinstellungen und Ergebnisse erhalten. Ein Reihenwechsel beginnt mit einer
neuen Kopie. Schließen oder Wechseln der Datenbank beendet den Prüfmodus.
Wenn neue Bereiche die Nummerierung verschieben, entfällt die bisherige Auswahl.

**Mehrere Fenster** lassen sich mit ⌘N öffnen. Jedes Fenster hat seine eigene
Seitenleistenauswahl, seinen Modus und seine Bereichshöhen. Alle Fenster teilen
Datenbank, Scan-Profil, Prüfauftrag und Ergebnisse. Es läuft immer nur ein Scan
oder eine Prüfung. Neue Fenster zeigen den laufenden Modus. Andere Fenster
können die laufende Arbeit pausieren, fortsetzen oder mit „Stop“ abbrechen. Die Seitenleiste
bleibt nutzbar. Ein Klick auf „Scan läuft“ oder „Prüfung läuft“ oben in der
Seitenleiste führt direkt zum laufenden Vorgang. Das Schließen eines einzelnen Fensters lässt die Arbeit weiterlaufen.

Worker und Paketgröße werden beim Öffnen für die Prüfung automatisch abgestimmt.
Zum manuellen Einstellen „Automatisch abstimmen“ ausschalten.

„Bereiche einschränken“ wählt ganze Bestandsbereiche nach ihrer Nummer. Die
Nummerierung beginnt bei 1 und folgt der aufsteigenden größten Kante. Lücken
zählen nicht mit. Die Nummern beziehen sich auf den aktuellen Bestand und können
sich nach dem Füllen von Lücken verschieben. Im Regler hat jeder Bereich die
gleiche Breite. „Von Nr.“ und „Bis Nr.“ schließen beide Grenzen ein. „Anzahl“
zählt mit „Vom Start“ vorwärts und mit „Vom Ende“ rückwärts. Die jeweils
andere Grenze wird angepasst. Ohne erneute Prüfung zählt „Anzahl“ nur
Bereiche, die der gewählte Prüfer noch nicht bestanden hat. Die Nummern bleiben
unverändert. Sind von Nr. 1 bis 5 nur 2 und 4 offen, zeigt „Anzahl“ den Wert 2.
Mit erneuter Prüfung zählt jede Nummer im Abschnitt. Beim Umschalten wechselt
das Feld sofort zwischen „Anzahl (offen)“ und „Anzahl (alle)“. Die Grenzen bleiben gleich.
„Ganzer Abschnitt“ erweitert die Auswahl bis zu den benachbarten Abschnitten
oder den Grenzen der Reihe. So lassen sich auch verstreute Reste einsammeln.
Die Richtung bestimmt die Auswahl, die parallele Berechnung bleibt unverändert.
„Als Text“ akzeptiert auch mehrere Abschnitte wie `1-3,7-9`. In der CLI bezeichnet
`--ranges` weiterhin Kantenwerte. Ungültige Nummern oder Überschneidungen
sperren die Prüfung bis zur Korrektur.

Ohne Einschränkung gilt die ganze Reihe. „Bestandene Bereiche erneut prüfen“
entspricht `--recheck`. Die Vorschau zählt die tatsächlich zu prüfenden Bereiche
und ihre Arbeitspakete. Jedes Paket bleibt innerhalb eines Bestandsbereichs.
Erst wenn alle seine Pakete vorliegen, wird der Bereich verglichen und das
Ergebnis gespeichert. Die Tabelle zeigt Abweichungen mit fehlenden und
überzähligen Ziegeln. Die Ergebnisse bleiben nach einem Wechsel der Seitenleiste sichtbar, sobald man zur Prüfung zurückkehrt.

Unter „Läufe“ stehen die neuesten Such- und Prüfläufe oben. Die Tabelle zeigt
Start, Profil, Reihe, Bereich, Dauer in Minuten und Sekunden, Status und Art.
Die Symbole bedeuten abgeschlossen (✓), abgebrochen (⚠), fehlgeschlagen (✗)
und laufend (…). Eine fehlende Dauer erscheint als „–“. Nach Auswahl einer
Zeile lassen sich die Laufdetails unter der Tabelle lesen und kopieren. Sie zeigen
zusätzlich Worker, Bereichsgröße, geplante Auswahl, Add-ons, Rechner (Build, Mac-Modell,
Kerne, macOS) und die Rechenzeit der Bereiche (Anzahl, Summe, längster); bei Läufen vor
Schemaversion 4 erscheinen diese Angaben als „unbekannt“.

Unter „Ziegel“ die gewünschte Reihe auswählen. Ein Klick auf einen Spaltenkopf
sortiert die gesamte Reihe numerisch. Jede Seite zeigt bis zu 1.000 Ziegel.
Die Auswahl einer Zeile öffnet dieselben Ziegeldetails wie bei einem Scan.

„DB-Stats“ zeigt Pfad, Schemaversion, Reihen, verschiedene primitive Ziegel,
Läufe, Prüfläufe und übereinstimmende Prüfbereiche. Jeder Ziegel zählt insgesamt
einmal, jeder bestätigte Bereich einmal je Reihe. „Neu laden“ aktualisiert
den Bestand der geöffneten Datenbank.

Die Datenbank bleibt beim Wechsel zu „Scan“ geöffnet. Unter „Lauf“ lässt sich
„In Datenbank ablegen“ für diese Datei einschalten. Ohne geöffneten Bestand
bleibt der Schalter deaktiviert. Beim Start der App, nach dem Laden eines Profils
und beim Wechsel der Datenbank ist er ausgeschaltet. Das JSON-Profil enthält
diese Einstellung nicht.

Mit Ablage berechnet der Scan nur fehlende Bereiche der gewählten Reihe.
Fortschritt und Ziegeltabelle beziehen sich auf die neu berechneten Bereiche.
Ist alles abgedeckt, entsteht kein neuer Lauf. „Stop“ erhält bereits gespeicherte
Bereiche. Nach dem Lauf aktualisiert die App die Datenbankansichten automatisch.
Ohne Ablage wird die gesamte Auswahl unabhängig vom Bestand berechnet.

Profilname, Bereiche, Workerzahl,
Bereichsgröße, Algorithmus und Ausführung (Direkt/SidePairs) sind editierbar.
Unter „Lauf“ entspricht „Kleinste Kante ab (c)“ der CLI-Option `--min-edge`.
Der Wert gilt für alle Bereiche, liegt zwischen 1 und dem ersten Bereichsstart
und wird im Profil gespeichert. Eine andere Untergrenze ergibt eine eigene
Ergebnisreihe. Die Bereiche der größten Kante bleiben beim Ändern erhalten.

„Automatisch abstimmen“ aktualisiert Worker und Bereichsgröße bei Änderungen
der Auswahl und sperrt beide Eingaben, bis die Automatik ausgeschaltet wird.
Der Schalter gilt für den jeweiligen Dialog bzw. die Scan-Sitzung. Im JSON
stehen die Zahlenwerte. Bei gespeicherten Scans wird beim Start nochmals für
die offenen Lücken gerechnet, im Prüfmodus für die gewählten Bestandsbereiche.
Die App und die CLI mit `--tune` streben vier Pakete je aktivem Kern an.
Getrennte Bereiche beginnen jeweils ein eigenes Paket. Die Workerzahl ist auf
die verfügbaren Pakete und aktiven Kerne begrenzt. Ohne Messung liegen die
Vorschläge für Euklid und Gauß bei 10.000 bis 100.000 Kanten, höchstens so
vielen wie ausgewählt. Brute Force erlaubt bis hinunter zu einer Kante und
berücksichtigt die höchste ausgewählte Kante sowie Debug oder Release.

In der App startet „Jetzt messen“ eine kurze Probe ohne Datenbankeinträge.
Die Probe verteilt bis zu zwei Pakete je Kern über die Auswahl und schließt
die höchste Kante ein. Nach drei Sekunden einschließlich Vorbereitung fordert
die App den Abbruch an. Bei Abbruch oder Fehler bleibt eine frühere Messung
erhalten. „Neu messen“ ersetzt sie nach erfolgreichem Abschluss.

Der Regler „Zielzeit je Paket“ reicht von 10 bis 60 Sekunden in 5-Sekunden-Schritten.
Die Zielzeit wirkt auf die automatische Paketgröße nach der Messung. Vorgabe
sind 10 Sekunden für Brute Force und 30 Sekunden für die übrigen Suchwege.
Die App verwendet den Durchsatz des langsamsten Probepakets ohne Vorbereitung.
Die Zeit ist ein Richtwert. Kleine Auswahlen, Bestandsgrenzen und die Verteilung
auf mehrere Worker können deutlich kürzere Pakete ergeben.

Alle Fenster teilen die Messwerte bis zum Beenden der App. Suchweg, Optionen,
kleinste Kante und Größenordnung der höchsten gewählten Kante bestimmen, ob
eine Messung passt. Ein Wechsel der Zielzeit je Suchweg nutzt dieselbe Messung.
Die CLI verwendet die Grundregel ohne Messung.

Der Abschnitt „Bereiche (größte Kante)“ listet die Bereiche des Profils; „Bereich
hinzufügen“ legt einen neuen hinter dem letzten an (eine Bereichsgröße lang),
„Entfernen“ löscht den gewählten. Für den gewählten Bereich stellt ein logarithmischer
Regler (1 … größte zulässige Kante) mit zwei Schiebern Start und Ende ein; Felder für
Start und Ende und ein Textfeld im `--ranges`-Format stehen daneben. Das Raster ist
umschaltbar: „frei“, „1-2-5“ (runde Werte je Dekade plus größtmögliche Kante, mehr Platz für große Kanten)
oder „Bereichsgröße“ (logarithmisch nach Blöcken, Start
`k·n + 1`, Ende `k·n`); es ist Sitzungszustand und nicht Teil des Profils.
Add-ons, Fortschrittserfassung und Tripelzählung lassen sich im Profil ein- und
ausschalten; bei ausgeschalteten Add-ons bleiben die Einzeleinstellungen erhalten.
Das Formular ist als gruppierte Karten in Profil, Suchweg, Lauf, Bereiche, „Add-ons
allgemein“ und „Add-ons des Suchwegs“ gegliedert; Modus und wegabhängige Add-ons sind nur aktiv, wenn
der Suchweg sie unterstützt. Für jede Optionsachse des Suchwegs zeigt der
Abschnitt „Suchweg“ eine eigene Auswahl; beim Wechsel von Algorithmus oder Modus
gelten wieder die Standards. „Filterstatistik erfassen“ zeigt im Statusbereich eine Zeile
„Filter:“ mit den Zählern des Suchwegs (siehe `filterStatistics` unten), aktualisiert je
abgeschlossenem Bereich;
„Signposts für Instruments“ schaltet die Bereichsmarkierungen ein.
Mit „Tripelzahl erfassen“ zeigt der Statusbereich die aufsummierte Tripelzahl
(„Tripel:“), sofern der Suchweg sie liefert.
Die Laufzeit bleibt sichtbar.
Zahlenfelder verwenden die regionale Formatierung von SwiftUI und übernehmen gültige
Eingaben bei Abschluss der Bearbeitung. Ungültiger Text übernimmt keinen neuen Zahlenwert.
Workerzahl und Bereichsgröße bleiben beim Algorithmus- und Moduswechsel erhalten.

**Profil laden…** und **Profil speichern…** verwenden dasselbe JSON-Format wie
die CLI. Workerzahl und Bereichsgröße müssen positive ganze Zahlen sein und bleiben beim
Laden/Speichern erhalten. Ladefehler erhalten die bisherigen Werte.

**Scan** startet die Suche; abgeschlossene Bereiche erscheinen gebündelt und
laufend in der Tabelle. Bei Stop oder Abschluss werden ausstehende Ziegel übernommen. Während der Vorbereitung zeigt die GUI einen unbestimmten Fortschritt. Danach zeigen
GUI und CLI den gemeinsamen Arbeitsstand der Suchphase; die Phasennamen liefert
der Suchweg (`EulerCore.Path.preparationPhase`/`searchPhase`, z. B. „Skalieren und
Suchen“ bei Euklid SidePairs). Die Phasenwerte
mitteln die Anteile aller Bereiche gleichgewichtet, auch noch nicht gestartete Bereiche
zählen als null. Die Rückmeldungen erfolgen gebündelt aus äußeren Schleifen; die Werte
sind keine Zeitprognose. Die Hooks prüfen den Abbruch alle 256 äußeren Schritte.
Beide Brute-Force-Wege prüfen zusätzlich innerhalb der langen Partnerschleifen.
Das Fortschritts-Add-on bestimmt aus der Schrittzahl jedes Arbeitspakets
einen eigenen Abstand (Zweierpotenz ab einem Schritt). Bei bis zu 16 äußeren
Schritten nutzen beide Brute-Force-Wege zusätzlich die Position im b-Intervall
an den Abbruchkontrollpunkten. So kann selbst eine einzelne große Kante
Zwischenstände liefern. Während einer langen c-Schleife bleibt der angezeigte
Stand bis zum nächsten b-Kontrollpunkt unverändert. Das Add-on meldet
höchstens 256 Zwischenstände je Paket und immer den Abschluss. Ein vollständig abgeschlossener Bereich zählt separat.
Scan und Prüfung zeigen Phasen, Laufzeit, Suchfortschritt und erledigte Bereiche.
Die Kreisreihe fasst je nach Breite mehrere Bereiche pro Kreis zusammen. Volle Kreise
stehen für abgeschlossene, gedimmte für aktive und leere für geplante Bereiche.
Bei mehreren Paketen zeigt die GUI den Fortschritt jedes aktiven Pakets mit seiner
Untergrenze und Laufzeit. „In Arbeit“ zählt gestartete Pakete unter 100 %.
„Fertig“ zählt Pakete ab 100 % bis zur Übernahme durch den Core. Während dieser
Wartezeit bleibt die Paketzeit stehen. Beide Gruppen bilden zusammen die aktiven Pakete. Neue Pakete füllen freie Plätze. Schrumpft das Raster, rücken nur
Pakete von den wegfallenden Plätzen nach. Die Spaltenzahl richtet sich nach Breite und Parallelität.
Der Durchsatz zählt die Kanten abgeschlossener Pakete pro Sekunde Suchzeit
ohne Vorbereitung und erscheint nach dem ersten abgeschlossenen Paket.
„Laufzeitanalyse“ lässt sich nach dem ersten messbaren Paket aufklappen.
GUI und CLI werten ausschließlich die im aktuellen Lauf abgeschlossenen
Pakete aus. Der Gesamtdurchsatz bezieht sich auf die seit der Vorbereitung
verstrichene Suchzeit. Die Rate je Worker teilt dieselbe Kantenanzahl durch
die Summe der Paketzeiten. Parallel verbrachte Zeit zählt dort mehrfach.
Die Restzeit teilt die noch nicht abgeschlossenen Kanten durch den
Gesamtdurchsatz. Laufende Pakete zählen dabei ganz, Lücken gar nicht.
Bei teurer werdenden Kanten und wenigen Restpaketen kann die Schätzung
deutlich abweichen. Nach Stop entfällt sie.

Der Vorschlag für eine Wiederholung verwendet den gemessenen Durchsatz
je Worker und die beim Start gewählte Zielzeit. Die CLI nutzt 10 Sekunden
für Brute Force, sonst 30 Sekunden. Die Größe ist auf den längsten
Auswahlbereich und ungefähr vier Pakete je paralleler Aufgabe begrenzt.
Der Vorschlag darf über 100.000 liegen. Er verändert weder die laufende
Suche noch die Einstellungen oder die Kalibrierung.

Ab dem zweiten messbaren Paket zeigt die Analyse, wie lange dessen
tatsächliche Kantenzahl beim bisherigen mittleren Durchsatz je Worker
gedauert hätte. Die Reihenfolge ist die der Paketabschlüsse, auch bei
gleichzeitig gestarteten Paketen. Der Prognosefehler teilt die Summe
der absoluten Zeitabweichungen durch die Summe der verglichenen Zeiten.
Er bewertet die Durchsatzannahme. Die vorgeschlagene Paketgröße wird
im Beobachtungsmodus nicht ausgeführt.

Bei Platzmangel lässt sich die Anzeige scrollen. Bei einem einzigen Paket
zeigt der Gesamtbalken bereits dessen Fortschritt. Ohne Fortschritts-Add-on
bleiben die Phasen und die Bereichszahlen beim Scan unbekannt. Die Prüfung
zählt gespeicherte Prüfergebnisse auch ohne dieses Add-on. Die Laufzeit bleibt sichtbar.
Ziegel, Tripel und optionale Filterzähler für Gauß und Brute Force werden mit jedem
empfangenen Batch aktualisiert. Ohne Tripelzählung steht bei Tripeln „–“.
Im Prüfmodus zählt die Kreisreihe Bestandsbereiche, der Fortschrittsbalken
zeigt den Rechenfortschritt der Pakete. Übereinstimmungen und Abweichungen
werden getrennt gezählt. Der erreichte Stand bleibt nach Abschluss oder Abbruch sichtbar.
**Stop** bricht kooperativ ab; bereits angezeigte Ziegel bleiben als unvollständiges
Ergebnis erhalten. Ein sofortiger Neustart bleibt gegen verspätete Abschlüsse geschützt.
Während der Suche sind Bearbeitung und Dateiaktionen gesperrt. Die Tabelle zeigt Kanten a/b/c,
ist numerisch über Spaltenköpfe sortierbar und behält die Sortierwahl beim nächsten
Lauf. Ab mehr als 1.000 sichtbaren Ziegeln wird die Tabelle seitenweise angezeigt;
Erste, Zurück, Weiter und Letzte blättern durch alle Ergebnisse.
Die Sortierung gilt für das gesamte Ergebnis. Beim Seitenwechsel
wird die Auswahl aufgehoben; ein neuer Lauf leert Ergebnisse und Auswahl.
Eine ausgewählte Zeile zeigt
Kantenverhältnisse und Volumen (in der GUI exakt mit `Decimal` berechnet). Aufklappbare Diagonalen sind Näherungswerte, keine Prüfung auf
ganzzahlige Raumdiagonalen.
Die GUI startet mit Gauß direkt und dem Bereich `1...1000`.

### Performance-Messungen

Für Laufzeitvergleiche das Schema `EulerZiegelPerformance` auswählen und die
Tests ausführen. Die 30 XCTest-Messungen laufen in Release ohne Code Coverage
mit einem Worker und einem einzigen Bereich; jede Iteration dauert etwa 0,2 s:

- `SearchPathPerformanceTests`: die sechs Suchwege mit Standardoptionen, ohne Add-ons.
- `EuclidVariantPerformanceTests`, `GaussianVariantPerformanceTests` und
  `BruteForceVariantPerformanceTests` prüfen die Optionsvarianten.
- `AddOnPerformanceTests`: die sechs Suchwege mit Add-ons, zusätzlich beide
  Modi von Brute Force und Gauß mit Filterstatistik.

Die Bereiche stammen aus `MeasurementRange` (Grenze und erwartete Ziegelzahl) und
unterscheiden sich je Suchweg; Vergleiche zwischen Suchwegen daher je Ziegel bzw. Kante.
XCTest zeichnet nach einem Aufwärmlauf je zehn Messungen auf; eine Baseline lässt
sich im Testbericht in Xcode setzen. Messungen möglichst ohne andere
rechenintensive Last vergleichen.

### Coverage des CLI-Debug-Profils

Das Schema `EulerZiegelCLI` enthält die Core-Tests und aktiviert Code Coverage
für die Testaktion. Im Testnavigator `CLI-Debug-Coverage` einzeln ausführen:
Der Test lädt `Profiles/CLI-Debug/Coverage.json` über die CLI-Argumentverarbeitung
und führt die konfigurierte Core-Suche aus. Im Reportnavigator den Testbericht
und dort **Coverage** wählen; beim Öffnen einer Core-Datei zeigen die Markierungen
im Editor die Ausführungszahlen. Der Test läuft im Testprozess und startet kein
separates CLI-Binary. Für Laufzeitvergleiche Coverage nicht verwenden.

### Ergebnisablage

Ohne `--store`, `--check` oder `--series` arbeitet die CLI ohne Datenbank.
`--store` legt die primitiven Ziegel jedes abgeschlossenen Bereichs in einer
SQLite-Datenbank ab und rechnet beim nächsten Aufruf nur die fehlenden Bereiche:

```sh
eulerziegel --ranges 1-5000000 --store                   # zentrale Datenbank, legt 1...5.000.000 ab
eulerziegel --ranges 1-10000000 --store                  # rechnet nur 5.000.001...10.000.000
eulerziegel --algo gaussian --ranges 1-10000000 --store  # zweite Ergebnisreihe in derselben Datenbank
eulerziegel --series                                # Reihen mit Abdeckung und Prüfstand
eulerziegel --check 1 --algo gaussian               # Reihe 1 mit Gauß nachrechnen und vergleichen
eulerziegel --check 1 --algo euclid --workers 4 --recheck  # Selbstprüfung als Wiederholungsmessung
eulerziegel --ranges 1-500000 --store eigene.sqlite      # eigene Datei statt zentraler Datenbank
```

`--store` ohne Pfad meint die zentrale Datenbank
`~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite`. Die Umgebungsvariable
`EULERZIEGEL_STORE` ersetzt diesen Ort, schaltet die Ablage aber nicht ein. Für `develop`
setzen die Schemes `EulerZiegelCLI` und `EulerZiegelCLI (Release)` sie auf die
Dev-Datenbank `$(PROJECT_DIR)/Daten/dev.sqlite` (von git ausgenommen); im Terminal z. B.
`export EULERZIEGEL_STORE="$PWD/Daten/dev.sqlite"` im Projektordner. Eine Datenbank enthält beliebig viele Ergebnisreihen aus
Suchweg, vollständigen Optionen und globaler Untergrenze (z. B.
`euclid/side-pairs generator=mn ab 1`). Eine größere Obergrenze setzt eine Reihe
fort; ein anderer Suchweg, andere Optionen oder eine andere Untergrenze bilden eine
neue Reihe. Je Lauf stehen Kennung, Art (`search`/`check`), Profilname, Suchvertrag
(mit Core-Version), Git-Stand des Builds, Start, Dauer und Status (`running`,
`finished`, `cancelled`, `failed`) sowie Ausführungsparameter und Rechner in der
Datenbank; jeder Bereich verweist auf seinen Lauf und trägt seine Rechenzeit. Nach einem
gespeicherten Lauf gibt die CLI Rechner und Rechenzeit der Bereiche (Anzahl, Summe,
längster) aus. Nach einem Abbruch (Ctrl-C) bleiben gelieferte Bereiche gültig, der nächste
Aufruf ergänzt die Lücken. `--store` rechnet nur die
fehlenden Teile dieser Bereiche. Vor der Ablage prüft die Datenbankanbindung alle drei Flächendiagonalen,
Primitivität und Bereichszugehörigkeit. Ein ungültiger Fund verwirft den
gesamten aktuellen Batch einschließlich seiner Bereichsmarkierung.

**Prüflauf** (`--check <id|Name>`): Das Verfahren aus den Suchargumenten
(`--algo`, `--mode`, `--option`) rechnet die abgelegten Bereiche der Reihe nach und
vergleicht je Bereich mit dem Bestand. Abgelegt wird nur das Ergebnis (`checks`,
Abweichungen in `check_differences`), nicht die Funde des Prüfverfahrens. Geprüft
werden Bereiche, deren letzte Prüfung mit demselben Verfahren und denselben
Optionen fehlt oder abweicht; `--recheck` prüft auch bereits bestandene Bereiche erneut, etwa um eine
Selbstprüfung mit anderer Workerzahl als Wiederholungsmessung zu nutzen. `--ranges`
begrenzt sie auf ganz darin liegende abgelegte Bereiche, ohne Angabe gelten alle; nur
teilweise erfasste meldet die CLI als übersprungen. Worker und `--range-size` gelten für
die Batches des Prüfers: Große abgelegte Bereiche werden zerlegt und nach dem letzten
Batch verglichen; die abgelegte Prüfdauer ist die Summe der Batch-Rechenzeiten. Die
kleinste Kante stammt von der Reihe, ein
abweichendes `--min-edge` ist ein Fehler. Prüft das Verfahren seine eigene
Reihe, weist die CLI darauf hin (keine unabhängige Prüfung). Ausgabe je abweichendem
Bereich mit den Ziegeln, Zusammenfassung `Prüfung: X Bereiche, Y übereinstimmend,
Z abweichend`; Exit-Code 1 bei Abweichung. Abgebrochene Prüfläufe lassen sich
fortsetzen.

Schema (Version 4 in `PRAGMA user_version`, Kennung in `PRAGMA application_id`;
Spaltennamen und Typen auch für MariaDB gewählt, Fremdschlüssel aktiv). Dateien der
früheren Einzelablage (Schema 1 und 2) werden abgelehnt und neu gerechnet:

| Tabelle | Inhalt |
|---|---|
| `meta(key, value)` | Angaben zur Datenbank |
| `series(id, name, path, options, lower_edge)` | Ergebnisreihen |
| `runs(id, kind, series_id, path, options, lower_edge, upper_edge, profile_name, core_version, git_revision, started_at, seconds, status, workers, range_size, selection, add_ons, build, host_model, host_cores, os_version)` | Such- und Prüfläufe; bei `check` ist `series_id` die geprüfte Reihe, der Vertrag der des Prüfers. Ausführungsparameter (geplante Auswahl, z. B. `1...500,1001...2000`; Add-ons, z. B. `cancellation,sidePairCapacity=8`) sowie Build und Rechner; NULL bei Läufen vor Schemaversion 4 |
| `ranges(series_id, start_edge, end_edge, run_id, seconds)` | abgeschlossene Bereiche größter Kanten je Reihe; `seconds` ist die Rechenzeit im Worker (`EulerCore.Batch.elapsed`) |
| `bricks(a, b, c)` | primitive Ziegel, `a > b > c`, jeder einmal |
| `findings(series_id, a, b, c, range_start)` | Funde: welche Reihe welchen Ziegel in welchem Bereich gefunden hat |
| `checks(id, run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds)` | Prüfergebnis je Bereich (`matched`/`mismatch`) mit Rechenzeit des Prüfverfahrens |
| `check_differences(check_id, a, b, c, kind)` | vom Prüfer zusätzlich gefunden (`missing`) bzw. nur im Bestand (`extra`) |

Schemaversion 3 wird beim Öffnen auf 4 migriert; die neuen Spalten bleiben bei älteren
Läufen NULL (unbekannt). Jeder Bereich bzw. Prüfbereich wird in einer Transaktion geschrieben. Im WAL-Modus
können Datenbankbetrachter während eines Laufs lesen. Beim Öffnen prüft die Ablage
Kennung und Schemaversion, Reihennamen, Läufe passend zu ihrer Reihe, überlappende
Bereiche je Reihe, Funde außerhalb ihres Bereichs, Prüfungen passend zu Bereich und
Prüflauf, fehlende Verweise und ob jeder Ziegel ein primitiver Euler-Ziegel ist;
Änderungen von Hand, die diese Regeln verletzen, werden so erkannt.

Der Core liefert dafür nur Suchvertrag, Reihenname, Abdeckung und Vergleich
(`EulerCore.Contract.series`, `EulerCore.Coverage`, `EulerCore.Check`,
`EulerCore.Configuration.remaining(after:)`). Die Ablage-Protokolle
(`SearchStore`, `CheckStore`), die Laufdaten (`SearchRun`), die
SQLite-Ablage (`SQLiteStore`, über das in macOS enthaltene `SQLite3`), der
Ablageort (`StoreLocation`) und die gemeinsamen Abläufe (`StoredSearch`, `StoredCheck`)
liegen in `Sources/Storage`. Weitere Speichertechniken, etwa
MariaDB, setzen dasselbe Protokoll um.

Den Git-Stand (`EulerCore.gitRevision`, z. B. `v0.2.2-119-gbd00f6dabe52-dirty`) schreibt
die Build-Phase „Build-Info“ des Core-Targets per `git describe --tags --always --dirty`
als `EZGitRevision` in das Info.plist des Frameworks. Dafür ist im Core-Target
`ENABLE_USER_SCRIPT_SANDBOXING` aus, weil das Skript `.git` lesen muss. Ohne Git bleibt
der Wert leer.

### Profilformat und Aufbau

Profile verwenden ein gemeinsames JSON-Format ohne Versionsfeld, gegliedert in
Suchweg (`search`), Lauf (`run`) und Add-ons (`addOns`), zum Beispiel:

```json
{
  "name": "Vergleich",
  "note": "Vergleichslauf",
  "search": { "algorithm": "brute-force", "mode": "side-pairs", "options": { "parity": "on", "residues": "on" } },
  "run": { "ranges": [{ "start": 1, "end": 1000 }], "workers": 3, "rangeSize": 250 },
  "addOns": {
    "enabled": true,
    "general": { "cancellation": true, "progress": true, "signposts": false },
    "path": { "tripletCount": true, "sidePairCapacity": 0, "filterStatistics": false }
  }
}
```

Pflichtfelder: `name`, `search.algorithm`, `search.mode`, `run.ranges` (Bereiche der
größten Kante, z. B. `[{ "start": 201, "end": 300 }, { "start": 801, "end": 1000 }]`).
Das optionale `run.minEdge` (Standard 1) begrenzt die kleinste Kante.
Eine fehlende `note` ist leer; sie lässt sich in der GUI mehrzeilig bearbeiten.
Fehlende `options` bzw. Achsen erhalten ihren Standard, fehlende `workers` und `rangeSize` 1 und 100.000.
Die GUI bearbeitet die Bereiche als Text wie bei `--ranges` (`1-1000,5001-6000`).
Ein fehlender Block `addOns` und fehlende Felder darin bedeuten `true`;
`sidePairCapacity` erhält 0, `filterStatistics` und `signposts` erhalten `false`.
Unbekannte Felder in einem Block, etwa Tippfehler oder Felder früherer Formate,
werden mit einer Fehlermeldung abgelehnt, die die erlaubten Felder nennt.

Welche Optionen und wegabhängigen Add-ons ein Suchweg hat, beschreibt der Core
(`EulerCore.Path.all`); die Fähigkeiten folgen aus den Protokollen der
Suchweg-Typen. `eulerziegel --capabilities` gibt sie aus:

| Suchweg | Optionen | primitiv | tripletCount | sidePairCapacity | filterStatistics |
| --- | --- | --- | --- | --- | --- |
| euclid/direct | generator=mn/mn-step/berggren | Filter | ja | – | – |
| euclid/side-pairs (bevorzugt) | generator=mn/mn-step/berggren | schnell | ja | ja | ja |
| brute-force/direct | lowerBound=off/on, parity=off/on, residues=off/on | Filter | – | – | ja |
| brute-force/side-pairs (bevorzugt) | lowerBound=off/on, parity=off/on, residues=off/on | Filter | ja | ja | ja |
| gaussian/direct (bevorzugt) | masks=half/all, factors=sieve/trial | schnell | ja | – | ja |
| gaussian/side-pairs | masks=half/all, factors=sieve/trial | schnell | ja | ja | ja |

Standardwerte: `factors=sieve, generator=mn, lowerBound=on, masks=half, parity=off, residues=off`.

`addOns.general` gilt für alle Suchwege. Eine nicht unterstützte Option ist ein
Fehler (Suchvertrag); ein eingeschaltetes, aber nicht unterstütztes Add-on ist
wirkungslos: Das Profil bleibt gültig, CLI und GUI zeigen „wirkungslos bei …“.

- `enabled`: Hauptschalter; aus läuft jeder Suchweg nur seine Grundfunktion.
- `cancellation`: Abbruch innerhalb eines Bereichs; zwischen Bereichen und in den
  Euklid-Vorbereitungen wird stets geprüft, die GUI schaltet ihn bei
  eingeschalteten Add-ons immer ein.
- `sidePairCapacity`: reservierte Plätze je erstmals belegter gerader oder ungerader
  Partnerliste bei SidePairs. 0 (Standard) deaktiviert die Reservierung. Negative Werte
  weist der Core auch bei ausgeschalteten Add-ons zurück. Eine höhere Kapazität kann
  Laufzeit sparen und erhöht den Speicherbedarf (siehe [Messungen](docs/Forschungslog.md)).
- `filterStatistics`: zählt die Arbeitsschritte des Suchwegs (CLI: laufend in der
  Statuszeile, am Ende als Zeile „Filter:“ mit Anteilen). Brute Force: Kandidaten,
  Paritäts- und Residuen-Ablehnungen, Quadratprüfungen und Treffer; kostet etwa das
  2-Fache der Laufzeit. Gauß: Skalierungen `k | a` (davon unbrauchbar, ohne
  Erzeuger), Masken (davon verworfen), Partner, erzeugte Gegenkatheten größer als `a`
  bzw. unter der Untergrenze, Paarprüfungen der dritten Flächendiagonale und Treffer;
  kostet etwa 10 %. Euklid und Brute Force SidePairs zählen zusätzlich Paarprüfungen
  und Treffer der Seitenpaartabelle.
  Bei Brute Force zählen alle Kandidaten ab dem Profilminimum. „Unterkante“
  zählt die vor der Paritätsprüfung übersprungenen Partner. Direkt gilt das für
  die b-Schleife und jede erreichte c-Schleife. Die Summe aus Unterkante,
  Parität, Residuen und Quadratprüfungen ergibt die Kandidatenzahl. Für eine
  ganzzahlige Diagonale muss das Quadrat der Partnerkante größer als das Doppelte
  der größten Kante sein. Eine höhere Vorgabe durch `minEdge` bleibt wirksam.
  Die laufende CLI-Zeile zeigt Kandidaten oder Paarprüfungen mit den jeweiligen Treffern.
  Bei Brute Force SidePairs bezeichnet „Treffer“ ganzzahlige Flächendiagonalen,
  „Ziegel“ die gemeldeten primitiven Ziegel. Bei Euklid SidePairs zählt die
  Primitivgruppe übersprungene Skalierungen. Die Anzeige folgt den Zählergruppen
  des gestarteten Suchwegs (`EulerCore.Path.filterGroups`).
  Die Abschlusszeile weist zusätzlich übersprungene Kanten und Paare,
  durch Paritätsaufteilung gesparte Prüfungen und wegen ggT > 1 verworfene Treffer aus,
  sofern solche Einsparungen oder Ablehnungen auftreten.
- `signposts`: markiert Vorbereitung und Bereiche als Intervalle
  (`de.beifritz.EulerZiegel`, Kategorie „Points of Interest“) für die gleichnamige
  Spur im Time-Profiler-Template.

Die CLI-Optionen `--add-ons`, `--cancellation`, `--progress`, `--signposts`,
`--triplet-count`, `--filter-stats` (je `on|off`) und `--side-pair-capacity <zahl>`
überschreiben die Profilwerte; `--help` zeigt sie nach Suchweg, Lauf und Add-ons
gruppiert und beginnt mit der Versionszeile. `--version` gibt nur diese aus:
Anwendung und Core haben eigene Versionen und Buildnummern, gefolgt vom gemeinsamen
Git-Stand, z. B. `eulerziegel 0.11.0 (16), Core 0.10.0 (15), 0fb6b54`.
GUI und CLI verwenden dieselbe Anwendungsversion. In `runs.core_version` steht
die Version des tatsächlich geladenen Frameworks einschließlich Core-Build.
Der Core prüft Grenzen und erlaubte
Kombinationen; die Profilschicht prüft zusätzlich Format und Namen.

Alle hinterlegten Profile sind auf dieses Format umgestellt. Es gibt keine
Versionsprüfung oder automatische Übersetzung früherer Profilformate.
Die CLI-Profile haben jeweils einen klaren Zweck: `CLI-Debug/Golden.json` prüft
Euklid direkt bis 1.000, `CLI-Debug/Parallel.json` den parallelen SidePairs-Lauf.
`CLI-Release/Benchmark.json` misst SidePairs bis 10.000.000 mit 100 Workern und
Bereichsgröße 100.000. `CLI-Release/Compare.json` nutzt Brute Force direkt bis
1.000 und ist bei gleichem Bereich und gleicher Parallelisierung im Ergebnis mit
Golden vergleichbar. Laufzeiten nur mit Release-Builds vergleichen; die Profile unter
`CLI-Debug` dienen der Prüfung, nicht der Messung.
Optionale Felder dürfen fehlen; beim Speichern werden ihre Defaults ausgegeben.
`Sources/Configuration` enthält Dateiformat und Dateiverwaltung, `Sources/Storage` die
Ergebnisablage. Beide nutzen den Core unabhängig voneinander, werden von CLI, GUI und
Tests geteilt und gehören nicht zum Core-Framework.

## Quellstruktur

```text
Sources/
├── Core/
│   ├── API/     Öffentliche Konfiguration, Suchwege, Optionen, Suchvertrag, Brick, Batch und EulerCore
│   ├── Algorithms/  Suchwege je Verfahren mit eigener Mathematik und Optionsachsen
│   │   ├── Euclid/      direkt, SidePairs, Erzeugungsquellen, Euclid.Parameters, Euclid.LegPairGenerator
│   │   ├── BruteForce/  direkt, SidePairs, Filter
│   │   └── Gaussian/    direkt, SidePairs, Strategien, GaussInt
│   ├── Search/  SearchPath, SearchDispatcher, RangeExecutor, SearchHooks und SidePairTable
│   ├── AddOns/  Add-ons und AddOns.RuntimeHooks
│   └── Math/    Gemeinsame Zahlentheorie: LegPair, Side, MathHelpers, SegmentedFactorSieve
├── CLI/        Kommandozeilenbedienung
├── GUI/EulerZiegelApp/  SwiftUI-Oberfläche und Ansichtsmodelle
│   ├── Scan/    Suchlauf: Ansicht, Profileditor und ScanViewModel
│   ├── Check/   Bestandsprüfung: Formular, Ergebnistabelle und CheckViewModel
│   ├── Store/   Ablage: Reihen, Läufe, Ziegel, Statistik und Vorschau-Ablage
│   └── Shared/  Gemeinsame Ansichten, Laufeinstellungen, Kantenbereich und Kalibrierung
├── Configuration/  Gemeinsame JSON-Profile und Darstellungshilfen für CLI und GUI
└── Storage/        SQLite-Ergebnisablage, Laufdaten und gespeicherte Such-/Prüfläufe
Tests/
├── UnitTests/         Target EulerZiegelCoreTests (Swift Testing)
└── PerformanceTests/  Target EulerZiegelPerformanceTests (XCTest-Messungen)
```

Die sechs Suchwege sind nach Algorithmus und Modus benannt: `Euclid.DirectSearch`,
`Euclid.SidePairSearch`, `BruteForce.DirectSearch`, `BruteForce.SidePairSearch`,
`Gaussian.DirectSearch` und `Gaussian.SidePairSearch`. Jeder Suchweg ist ein Typ, der
`SearchPath` erfüllt; Fähigkeiten, Optionsachsen und Phasennamen für Fortschrittsanzeigen
beschreibt er selbst, `EulerCore.Path` veröffentlicht sie für CLI, GUI und Profil.
Die Seitenpaarsuchen teilen die `SidePairTable`: Je Verfahren erzeugt der Suchweg die
Paare, `SidePairTable.add` trägt sie getrennt nach ungeraden und geraden Partnern ein und
prüft beim Eintragen nur gegen die Partner, mit denen genau eine Kante ungerade ist.
Dabei legt jeder aktive Bereich für jede mögliche größte Kante eine Array-Zeile
an; große Bereichsgrößen und viele Worker können entsprechend viel Speicher belegen.
Die Vorbereitung erfolgt beim Start der Batch-Folge; die Suchwege werden nicht
vorab ausgeführt. `batches` liefert die Ergebnisse bereichsweise.

Ein `Brick` prüft bei öffentlicher Initialisierung Kantengrenzen und seine drei Flächen.
Kantengrenzen `1 ≤ Kante ≤ maximumEdge` prüft der Core nur an der Grenze
(`EulerCore.Configuration`, `Brick(a:b:c:)`); innen gelten sie als Vorbedingung.

### Vertrag des Core

Der Core rechnet nur, was Suche und Ergebnisreihe brauchen; Darstellung, Auswertung
und Speicherung liegen außerhalb.

| Richtung | Inhalt |
| --- | --- |
| Eingang | `EulerCore.Configuration` (Kantengrenzen, Auswahl, Suchweg, Optionen, Worker, Bereichsgröße) und `EulerCore.AddOns` |
| Ergebnis | `EulerCore.batches`: je Bereich primitive `Brick` (a > b > c), optional Tripelzahl und Filterzähler als Rohzahlen, Suchvertrag |
| Laufzeit | `EulerCore.Progress.Snapshot`: Anteile, Bereichszahlen, Dauern |
| Beschreibung | `EulerCore.Path.all`: Kennung, Optionsachsen, Add-ons, Fähigkeiten, Kurzbeschreibung, Phasennamen und Filterzählergruppen |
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
Bereichsgrößen, Indizes, Umrechnungen und Überlaufgrenzen erneut geprüft werden.
`CoreGlobal.swift` bündelt die interne Kantengrenze und den gemeinsamen Vertrag;
`EulerCore.maximumEdge` stellt dieselbe Grenze öffentlich bereit. Die Konfiguration
validiert Eingaben einmal. Interne Aufrufer gewährleisten ihre Voraussetzungen;
`assert` prüft ausgewählte Voraussetzungen nur in Debug-Builds.

## Asynchrone Core-Schnittstelle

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
Vollständigkeit gespeicherter Ergebnisse. Workerzahl, Bereichsgröße und Add-ons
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
Workerzahl und Bereichsgröße sind über `configuration.workers` und
`configuration.rangeSize` lesbar; die separate `RangeConfiguration` bleibt intern.
Die früheren synchronen Fassaden (`runScan`, `runScanWithCounts`,
`runBruteForceScan`, `generateTriplets`), `isSameParity` und `BrickSearchStrategy`
sind entfernt. Direkte Referenzläufe erfolgen über dieselbe Suche mit `.direct`.

`Euclid.Parameters` und `Euclid.LegPairGenerator` liegen intern unter
`Sources/Core/Algorithms/Euclid`, `LegPair` und `MathHelpers` unter `Sources/Core/Math`. Beide Euklid-Wege nutzen dieselbe primitive Erzeugung
und die gemeinsame enge m-Grenze. Die Ziegelbildung bleibt unterschiedlich,
und direkte Brute Force dient weiter als unabhängige Referenz. Die interne
Tripelerzeugung begrenzt beide Katheten auf den Suchbereich. Der Core benötigt
weder CLI/GUI noch `Sources/Configuration` oder `Sources/Storage`. Die [Core-Diagramme](docs/diagramme/README.md)
zeigen Struktur, Suchwege, Add-ons und innere Schleifen.

## Richtlinien & Begriffe
- Verbindliche Projektrichtlinien: siehe [AGENTS.md](AGENTS.md)
- Begriffe/Namenskanon: siehe [Glossar](docs/Glossar.md)
- Aktueller Arbeitsstand und nächste Schritte: siehe [ProjectNotes](docs/ProjectNotes.md)
- Bisherige Änderungen und Entscheidungen: siehe [Changelog](CHANGELOG.md)
- Experimente, Messungen und Beobachtungen: siehe [Forschungslog](docs/Forschungslog.md)
