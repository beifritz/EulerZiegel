# EulerZiegel

Ein freies Forschungs‑ und Hobbyprojekt rund um Mathematik und Swift. Im Mittelpunkt stehen Neugier, Experimente und das saubere Umsetzen von Ideen – ohne Produktdruck.

> **In English:** EulerZiegel searches for primitive Euler bricks (cuboids whose edges and
> face diagonals are all integers) with three independent methods – brute force, Euclid's
> formula and Gaussian integers – and compares them for correctness and speed. It is a macOS
> learning and research project in Swift with a command-line tool and a SwiftUI app sharing
> one JSON profile format. Build it with Xcode (schemes `EulerZiegelApp`, `EulerZiegelCLI`);
> documentation is in German. Licensed under the [BSD 3-Clause License](LICENSE).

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

CLI und GUI verwenden dasselbe [Profilformat](docs/Profilformat.md). Ein Beispiel liegt in
[Profiles/CoreTests/vergleich.json](Profiles/CoreTests/vergleich.json).

### App mit CLI archivieren

In Xcode das Scheme `EulerZiegelApp (Release)` und „Any Mac“ wählen und über
„Product → Archive“ archivieren. Die App enthält GUI, CLI und das gemeinsame
Core-Framework für Intel und Apple Silicon. Die komplette App übertragen. Beim Merge nach `main` entsteht das Archiv
per Kommandozeile unter `build/` (siehe `AGENTS.md`).
Liegt sie in `/Applications`, startet die CLI im Terminal so:

```sh
/Applications/EulerZiegelApp.app/Contents/MacOS/eulerziegel --ranges 1-3000
```

### CLI

Nach dem Build das CLI-Binary mit einem Profil oder mit Optionen starten. Die
Beispiele setzen das Binary im Suchpfad und den Projektordner als
Arbeitsverzeichnis voraus. Relative Profilpfade gelten ab dem Arbeitsverzeichnis.
In Xcode die Argumente unter **Scheme → Run → Arguments** eintragen.

```sh
eulerziegel --profile Profiles/CoreTests/vergleich.json --all
eulerziegel --ranges 1-1000 --algo euclid
eulerziegel --ranges 1-1000 --algo brute-force --mode direct --option parity=on --workers 4 --range-size 250
eulerziegel --ranges 201-300,801-1000 --algo gaussian --option masks=all
eulerziegel --capabilities        # Suchwege, Optionsachsen, Standards und Add-ons
eulerziegel --help                # alle Optionen
```

| Option | Bedeutung |
| --- | --- |
| `--algo`, `--mode` | Algorithmus `euclid`, `brute-force`, `gaussian` und Ausführungsmodus `direct`, `side-pairs`. Standard Gauß direkt. Ohne `--mode` gilt der bevorzugte Weg des Verfahrens. |
| `--option <Achse>=<Wert>` | Option des Suchwegs, mehrfach möglich. Achsen und Werte zeigt `--capabilities`. Unbekannte Achsen sind ein Fehler. |
| `--ranges` | Bereichsauswahl der größten Kante `a`, Standard `1-100`. Aufsteigend, ohne Überlappung. `500` steht für `500-500`. |
| `--min-edge` | Kleinste Kante `c`, Standard 1. Ein Wert `L` über 1 bildet eine eigene Reihe. Wegen `c ≥ √(2a+1)` betrifft er nur `a ≤ (L²−1)/2`. |
| `--workers`, `--range-size` | Workerzahl und Paketgröße, positive ganze Zahlen. Standard 1 und 100.000. |
| `--priority` | Task-Priorität `foreground` (Vordergrund, Standard), `alongside` (Nebenher, lässt etwa einem Xcode-Build Vorrang) oder `idle` (Hintergrund, rechnet nur auf den Effizienzkernen und nur bei freiem Rechner, deutlich langsamer). Gilt auch zusammen mit `--profile`. |
| `--time-limit` | Zeitbudget der aktiven Laufzeit eines Such- oder Prüflaufs (`--check`), z. B. `90m`, `8h`, `1h30m` oder Sekunden ohne Einheit. Danach endet der Lauf wie mit Ctrl-C, bestätigte Pausen zählen nicht. Gilt auch zusammen mit `--profile`. |
| `--tune` | Schlägt Workerzahl und Paketgröße aus Bereichen und Prozessorkernen vor. Ausdrückliche Werte haben Vorrang. Mit `--check` nur zusammen mit `--ranges`. |
| `--profile` | JSON-Profil laden ([Profilformat](docs/Profilformat.md)). Weitere Optionen überschreiben es für diesen Lauf. |
| `--name` | Profilname, unter dem der Lauf in der Datenbank steht (Spalte „Profilname“ in „Läufe“); ohne Angabe „Standard“ bzw. der Name aus `--profile`. Gilt auch für `--check` und `--continue`. |
| `--all` | Alle Ziegel ausgeben statt der ersten und letzten drei. |
| `--add-ons on\|off` und Einzelschalter | `--cancellation`, `--progress`, `--triplet-count`, `--filter-stats`, `--signposts`, `--side-pair-capacity <zahl>`. `--add-ons off` schaltet alle ab, die Einzelwerte bleiben erhalten. |
| `--store`, `--continue`, `--check`, `--series`, `--gaps`, `--stats`, `--recheck`, `--backup`, `--external`, `--export` | Datenbank, Suchlauf auf bestehender Reihe, Prüflauf und Nachprüfung, Lücken, Statistik, Sicherung, externer Abgleich, Testreferenz, siehe [Ergebnisablage](#ergebnisablage). |
| `--completion zsh` | Gibt die zsh-Vervollständigung aus, siehe unten. |

Die Suchwege sind im [Glossar](docs/Glossar.md) und in der
[Core-Schnittstelle](docs/CoreSchnittstelle.md) beschrieben. Alle melden nur
primitive Ziegel. Optionen ändern nie die gefundenen Ziegel, nur den Weg dorthin.
Jeder Optionswert bildet trotzdem eine eigene Reihe. Brute-Force-Reihen aus der Zeit vor
der Achse `lowerBound` bleiben lesbar, werden aber nicht fortgesetzt.
`gaussian/direct` ist schneller und braucht weniger Speicher als `gaussian/side-pairs`
([Auswertung](docs/Experimente/GaussDirekt/README.md)).

**Ausgabe.** Vor dem Lauf nennt ein Startblock Profil, Suchweg, Lauf, Add-ons und
Rechner, mit Datenbank auch Datei, Reihe und Abdeckung. Danach folgt ein Endblock mit
Ziegelzahl, Tripelzahl, Filterstatistik, Dauer samt Anteil der Vorbereitung und der
nummerierten Ziegelliste. Fortschritt steht etwa sekündlich auf stderr, z. B.
`Suche 38 % | Pakete 21/60 | Ziegel 959 | 3,009s`. Im Terminal überschreibt sich die
Zeile an Ort und Stelle und trägt einen Balken; umgeleitet entsteht je Meldung eine Zeile. Nach der
ersten Paketwelle erscheint eine Restzeit, im Endblock die Laufzeitanalyse.
`--progress off` blendet beides aus.

Zahlen werden im regionalen Format gelesen und ausgegeben (`1000` oder `1.000`);
JSON-Profile enthalten unformatierte Zahlen. Ctrl-C und `kill <pid>` (`SIGTERM`, auch
`kill %n` für einen Job) brechen kooperativ ab, sichern Empfangenes, geben die Ergebnisse
als unvollständig aus und enden mit Exitcode 130. Ein erreichtes Zeitbudget (`--time-limit`)
endet ebenso, meldet „Ergebnis unvollständig (Zeitbudget erreicht)“ und Exitcode 3; mit
Datenbank setzt der nächste Aufruf mit `--continue` den Rest fort.
`kill -USR1 <pid>` pausiert einen Such- oder Prüflauf an der nächsten Teilstückgrenze,
`kill -USR2 <pid>` setzt ihn fort; die Prozesskennung steht beim Start auf stderr. Ungültige
Argumente oder Profile ergeben Exitcode 2.

**Job-Control.** Ctrl-Z pausiert wie `USR1` und hält den Prozess erst an, wenn die Pause
bestätigt und bei einer Datenbank alles gesichert ist („Gesichert und angehalten“, etwa nach
einer Sekunde). Der angehaltene Prozess hält dann keine Schreibsperre, andere Läufe können
dieselbe Datenbank weiter nutzen, und die Pause zählt nicht zur Laufzeit. Bis dahin zählt die
Statuszeile die offenen Teilstücke herunter. Ein zweites Ctrl-Z vorher hält sofort an, auch
mitten im Sichern; ein anderer Lauf meldet dann „Datenbank belegt“. `fg` setzt fort, `bg`
rechnet im Hintergrund weiter; dort entfällt die Fortschrittszeile, Meldungen wie „Pausiert“
und der Endblock erscheinen weiter. Eine Pause per `USR1` bleibt auch nach `fg` bestehen,
bis `USR2` sie aufhebt.

**zsh-Vervollständigung.** `eulerziegel --completion zsh` gibt ein Skript aus, das Optionen
und ihre Werte ergänzt (Verfahren, Modi, Optionsachsen, Prioritäten, Add-ons, Profil- und
Datenbankdateien). Es entsteht aus denselben Quellen wie `--help` und bleibt damit aktuell.
Nach einem Update der CLI das Skript neu erzeugen.

```bash
# Als Datei in fpath, vor compinit bzw. vor `source $ZSH/oh-my-zsh.sh` in ~/.zshrc:
mkdir -p ~/.zsh/completions
eulerziegel --completion zsh > ~/.zsh/completions/_eulerziegel
# ~/.zshrc: fpath=(~/.zsh/completions $fpath)

# Oder direkt in ~/.zshrc, nach compinit bzw. nach oh-my-zsh:
source <(eulerziegel --completion zsh)
```

Bei Oh My Zsh genügt auch `$ZSH_CUSTOM/plugins/eulerziegel/_eulerziegel` mit
`eulerziegel` in `plugins=(…)`. Danach `rm -f ~/.zcompdump*; exec zsh`.
`omz plugin info eulerziegel` zeigt eine `README.md` im Plugin-Ordner, etwa:

```bash
cat > "$ZSH_CUSTOM/plugins/eulerziegel/README.md" <<'EOF'
# eulerziegel

zsh-Vervollständigung für die EulerZiegel-CLI.

Aktualisieren nach einem CLI-Update:

    eulerziegel --completion zsh > "$ZSH_CUSTOM/plugins/eulerziegel/_eulerziegel"
    rm -f ~/.zcompdump*; exec zsh
EOF
```

### GUI

Im Scheme `EulerZiegelApp` die App starten, `EulerZiegelApp (Release)` startet sie
optimiert. Sie beginnt mit Gauß direkt, dem Bereich `1...1000` und ohne geöffnete
Datenbank. Wie Fortschritt, Abstimmung und Laufzeitanalyse rechnen, steht in
[Fortschritt](docs/Fortschritt.md).

**Fenster.** Die Seitenleiste hat drei Abschnitte: „Scan“ (Profil, Core, Dimensionen, Ziegelliste),
„Prüfung“ (Bestand und Prüfung, Core, Abweichungen) und „Datenbank“ (Reihen, Läufe,
Ziegel, Statistik). Ein Klick auf einen Bereich von Scan oder Prüfung zeigt nur diesen,
⌘-Klick nimmt weitere hinzu; die gewählten Bereiche teilen sich die Höhe. Die Kopfzeilen
klappen Bereiche zusätzlich ein und aus, die Griffe ändern ihre Höhe. ⌘N öffnet weitere Fenster. Jedes hat eigene Datenbank, eigenes Profil,
eigenen Prüfauftrag und eigene Ergebnisse und rechnet unabhängig; „Scan läuft“ oben in
der Seitenleiste führt zum Lauf des Fensters. Setzen zwei Fenster dieselbe Reihe in
derselben Datei fort, rechnet das spätere nur die Bereiche, die das frühere nicht
reserviert hat; CLI und GUI zugleich stimmen sich nicht ab. Schließen eines Fensters
stoppt seinen Lauf, beim Beenden fragt die App für alle Fenster mit ungesicherten Ergebnissen nach.

**Laufsteuerung.** Die Kopfzeile „Core“ enthält Scan oder Prüfen, Pause,
Fortsetzen und Stop sowie die aktive Laufzeit. Sie bleibt auch eingeklappt
sichtbar. Das Menü „Lauf“ enthält dieselben Befehle für das aktive Fenster:
„Scan starten“ bzw. „Prüfung starten“ (⌘R, wechselt zur Scan-Ansicht),
„Pause/Fortsetzen“ (⌥⌘P) und „Stop“ (⌘.). „Pause“ vergibt keine neuen Pakete mehr. Bereits vergebene Pakete
laufen aus, dann erscheint „Pausiert“ und die Uhr hält an. Pausen zählen nicht
zur Laufzeit und gelten nur in der laufenden App. „Stop“ bricht kooperativ ab.
Angezeigte Ziegel bleiben als unvollständiges Ergebnis erhalten, ein teilweise
geprüfter Bereich bleibt offen.

**Profil.** Die Karten Profil, Suchweg, Lauf, Bereiche, „Add-ons allgemein“ und
„Add-ons des Suchwegs“ bearbeiten dasselbe JSON-Profil wie die CLI
([Profilformat](docs/Profilformat.md)); „Profil laden…“ und „Profil speichern…“
lesen und schreiben es. „Herkunft“ nennt die Aktion, die das Profil zuletzt gefüllt hat
(„Neues Profil“, „Geladen: …“, „Fortsetzen: Reihe …“ oder „Fortsetzen: Lauf vom …“), und
„bearbeitet“, sobald man danach etwas ändert. Der Suchweg zeigt je Optionsachse eine Auswahl, beim
Wechsel von Algorithmus oder Modus gelten wieder die Standards. Nicht
unterstützte Add-ons sind gesperrt oder als „wirkungslos“ markiert.
„Kleinste Kante ab (c)“ entspricht `--min-edge` und steht mit Suchweg und Optionen im
Abschnitt „Grundprofil (Reihe)“. „Automatisch abstimmen“ setzt
Workerzahl und Paketgröße selbst, bei Priorität „Hintergrund“ höchstens so viele Worker wie
Effizienzkerne (ebenso `--tune`).
„Priorität“ wählt „Vordergrund“ (volle Leistung), „Nebenher“ (lässt etwa einem Xcode-Build
Vorrang) oder „Hintergrund“ (rechnet nur auf den Effizienzkernen und nur bei freiem Rechner, deutlich langsamer); sie gilt
für Scan und Prüfung. „Zeitbudget“ (z. B. `90m` oder `8h`, leer ohne Budget; Scan und Prüfung
je eigenes) beendet den Lauf nach dieser aktiven Laufzeit wie „Stop“ und meldet „Zeitbudget erreicht“.
Zahlenfelder lesen und zeigen das regionale Zahlenformat.

**Auswahl (größte Kante).** Jede Zeile zeigt einen Bereich mit seinen Kanten und
deren Anzahl. „Bereich hinzufügen“ ergänzt hinter dem letzten Bereich einen weiteren
bis zum nächsten 1-2-5-Wert, „Entfernen“ löscht die gewählte Zeile. Der
logarithmische Regler rastet „frei“ oder auf „1-2-5“ ein. Die Felder Start und Ende
sowie „Als Text“ im `--ranges`-Format verwenden wie die CLI Kanten. Die Pakete
bildet der Core aus Auswahl und Paketgröße.

**Scan und Ergebnisse.** „Scan“ startet die Suche. Abgeschlossene Pakete erscheinen
laufend in der Ziegelliste. Das Cockpit zeigt oben Zustand (Läuft, Pausiert, …),
Fortschritt mit Restzeit, Ziegel, mit Datenbank „gesichert hh:mm:ss · offene Kanten n“,
Kanten/s als Drehzahlmesser, die Pakete als Kreisreihe und bei mehreren Paketen, sobald
ein Paket 1 s überschreitet, jedes aktive Paket als Balken; schnellere Pakete zeigt ein Hase
([Fortschritt](docs/Fortschritt.md)).
Der Balkenschalter am Ende der Zeile „Pakete“ wechselt zwischen „auto“, „an“ und „aus“.
Die Karten „Laufeinstellungen“ und „Details“ stehen nebeneinander, wenn die Breite reicht, und
klappen über ihre Überschrift auf. „Details“ zeigt Phasen, Tripelzahl, Filterzähler und die Laufzeitanalyse.
Bei eingeschalteter Filterstatistik erscheint der Bereich „Filterstatistik“ unter dem Core, im Scan
wie in der Prüfung; ohne Filterstatistik bleibt er ausgeblendet. Er erneuert sich wie die
Aktivitätsanzeige alle 0,5 s und zeigt jeden Zähler des
Suchwegs als Balken mit logarithmischer Länge, dazu Wert und Anteil an seiner Bezugsgröße.
Oben steht „Kantenkombinationen im Bereich“: alle a > b > c der bisher gelieferten Bereiche,
der naive Suchraum (bis X genau C(X, 3)). Er ist der volle Balken, und die Spalte rechts zeigt
jeden Zähler im Verhältnis dazu. Die Suchwege prüfen Paare statt einzelner Kantenkombinationen; bei Brute
Force direkt bis 2.000 sind 3,35 Mio. Kandidaten etwa 0,25 % der 1,33 Mrd. Kantenkombinationen.
Ganz oben teilt ein gestapelter Balken wie die Speicheranzeige von macOS alle Kantenkombinationen
nach ihrem Schicksal auf: Ein Filter verwirft mit einem gescheiterten Paar (a, b) alle c darunter,
Paarprüfungen und Ziegel betreffen je eine Kombination. Der graue Rest „nicht angefasst“ sind
Kombinationen, die Seitenpaar-Wege nie kombinieren; Brute Force direkt hat keinen Rest.
Für Suchwege, die das Schicksal jeder Kantenkombination berechnen (zunächst Brute Force direkt),
steht darüber das Suchraumbild „Millimeterpapier“: ein Feld je Paar (a, b) bis 250, a nach rechts,
b nach oben. Jedes Feld steht für die Säule aller c und trägt die Farbe ihres Schicksals wie im
Balken; „Paar ganzzahlig“ heißt, dass erst die c einzeln entscheiden, Ziegel sind grün mit Ring.
Das Bild entsteht ohne Lauf aus Untergrenze und Filteroptionen des Profils und folgt deren
Änderung; der Zeiger nennt Feld, Schicksal und bei gescheitertem Paar die verworfenen
Kantenkombinationen. Über 250 zeigt es einen Ausschnitt, andere Suchwege einen Hinweis.
„Laufeinstellungen“ zeigt, womit der laufende oder letzte Lauf gestartet wurde: Reihe,
gerechnete Auswahl, Worker, Paketgröße, Pakete, Priorität und Add-ons. Die
Ziegelliste ist über die Spaltenköpfe sortierbar und zeigt ab 1.000 Ziegeln Seiten.
Ein gewählter Ziegel zeigt rechts Kantenverhältnisse, Volumen und genäherte Diagonalen.
Der Bereich „Dimensionen“ zwischen Core und Ziegelliste (nur im Scan) macht die Funde des Scans bei 1 mm je Kanteneinheit
greifbar und zeigt den Ist-Stand alle 0,5 s. „Größter Fund“ zeigt den gewählten Ziegel oder sonst den bisher größten
Fund mit Kantenlängen, Schrägbild, Volumen und einem Vergleich („entspricht etwa
0,86 × Mauerziegel“). Die Sammlung nennt Anzahl und Gesamtvolumen aller Funde dieses Scans
und die Kante eines Würfels gleichen Volumens. Die „Größenleiter“ zeigt die Vergleichsobjekte
vom Mauerziegel bis zur Erde über ihrem Volumen (logarithmisch), schon vor dem Scan mit einem
grauen Streifen für die Reichweite eines Einzelziegels im Bereich (Untergrenze³ bis
Obergrenze³; folgt dem Profil nach 0,5 s Ruhe), und einen Zeiger auf das Gesamtvolumen. Eine Erweiterung zählt weiter, ein neuer Scan beginnt von vorn.

**Datenbank.** Unten in der Seitenleiste zeigt „Datenbank“ die geöffnete Datei.
„Öffnen…“, „Neu…“ und „Schließen“ wählen, erzeugen oder schließen eine
`.sqlite`-Datei. Dieselben Befehle
stehen im Menü „Ablage“ (engl. File) als „Neue Datenbank…“ (⇧⌘N), „Datenbank öffnen…“ (⌘O)
„Datenbank sichern…“ und „Datenbank schließen“; „Zuletzt geöffnet“ bietet dort die letzten fünf Datenbanken an,
nicht mehr vorhandene Dateien fallen beim Öffnen heraus. „Datenbank sichern…“ schreibt
eine geprüfte Kopie, auch während ein Lauf schreibt (wie `--backup`). Unter „Lauf“
schaltet „In Datenbank speichern“ die Datenbank für den nächsten Scan ein; der Schalter
gehört nicht zum Profil und ist nach dem Laden eines Profils aus. Mit Datenbank
rechnet der Scan nur die fehlenden Bereiche der Reihe, „Stop“ erhält die schon
gesicherten. Ohne Datenbank wird die ganze Auswahl gerechnet; das Ergebnis ist dann
„Nicht gesichert“. „Sichern“ (⌘S, im Menü „Ablage“ oder im Hinweis) legt es als Lauf
in der geöffneten Datenbank ab, „Ergebnisse verwerfen“ lässt die Datenbank unverändert.
Gesichert werden nur die noch fehlenden Bereiche; was inzwischen ein anderes Fenster
oder die CLI abgelegt hat, bleibt unverändert. „Erweitern“ (auch „Lauf“ → „Scan erweitern“)
rechnet die noch fehlenden Bereiche der aktuellen Auswahl im selben ungesicherten Lauf;
Suchweg, Optionen und `minEdge` müssen dabei gleich bleiben. Ein neuer Scan und
das Beenden der App fragen nach, solange ungesicherte Ergebnisse vorliegen.

**Prüfen.** Der Abschnitt „Prüfung“ der Seitenleiste wechselt zum Prüflauf, sobald
die Datenbank eine Reihe mit Bereichen enthält; während eines Laufs ist der andere
Abschnitt gesperrt. „Prüfen…“ unter „Reihen“ öffnet ihn
für die gewählte Reihe. Such- und Prüflauf eines Fensters teilen ein Profil: Profilname,
Notiz, Suchweg (hier der Prüfweg), Priorität und Add-ons gelten in beiden Abschnitten,
Änderungen wirken sofort im anderen. Worker, Paketgröße und „Automatisch abstimmen“ führt
jede Laufart selbst. Das Prüfformular zeigt dieselben Karten „Profildaten“ und Add-ons wie
der Scan, „Herkunft“ nennt die geprüfte Reihe. Untergrenze und Abdeckung sind fest. „Auswahl einschränken“
schneidet die Prüfung auf Bereiche größter Kanten zu, mit demselben Editor wie beim Scan.
Ohne Nachprüfung bleiben bestandene Kanten darin ausgenommen; „Zu prüfende Pakete“ zählt die verbleibenden Pakete und zeigt die Kantenzahl im Tooltip.
„Bestandene Bereiche erneut prüfen“ startet eine Nachprüfung (`--recheck`). Der
Prüfer vergleicht je eigenem Paket und speichert das Ergebnis, sobald das Paket
fertig ist. „Abweichungen“ listet fehlende und überzählige Ziegel.

**Bestand ansehen.**
- „Reihen“ zeigt je Reihe Bereiche, kleinste Kante („ab“), größte abgedeckte Kante, abgedeckte
  Kanten, Lücken, offene Kanten, Ziegel und die Zahl
  selbst geprüfter, unabhängig geprüfter, von der Referenz geprüfter, extern abgeglichener und
  abweichender Kanten.
  Referenz ist Brute Force direkt ohne Vorfilter (`parity`, `residues`, `lowerBound` aus),
  sofern die Reihe nicht selbst so gesucht wurde. Je Kante und
  Prüfer gilt die jüngste Prüfung, eine Abweichung hat Vorrang. „Fortsetzen…“ übernimmt
  wie `--continue` das Grundprofil der Reihe und als Auswahl ihre Kanten bis zur größten
  gesicherten Kante in den Scan und schaltet „In Datenbank speichern“ ein; der Scan
  rechnet nur die Lücken. Der Profilname kommt aus dem jüngsten Suchlauf der Reihe. Unter der Tabelle zeigt die
  Vollständigkeitskarte die gewählte Reihe als Balken über der größten Kante von der
  Untergrenze bis zur größten gesicherten Kante, eingefärbt nach Lücke, ungeprüft, nur selbst,
  unabhängig, Referenz, extern und abweichend (wie die Spalten), mit den Kanten je Stand. Darunter stehen die Lücken im
  Format von `--ranges` (die ersten 20); „Kopieren“ übernimmt alle, wie `--gaps`.
  „Übernehmen…“ füllt das Profil wie „Fortsetzen…“, aber mit den Lücken als Auswahl.
- „Läufe“ listet Such- und Prüfläufe, die neuesten oben, mit Status
  ✓ abgeschlossen, ⚠ abgebrochen, ✗ fehlgeschlagen, … laufend und ↯ unerwartet
  beendet (etwa nach einem Absturz). Die Details
  nennen Worker, Paketgröße, Auswahl, Add-ons, Priorität, Rechner und Rechenzeit der Bereiche.
  Bei einem abgebrochenen, fehlgeschlagenen oder unerwartet beendeten Suchlauf übernimmt
  „Fortsetzen…“ Profilname, Grundprofil, Auswahl, Worker, Paketgröße und Priorität in den
  Scan; die Add-ons bleiben wie eingestellt. Mit automatischer Abstimmung gelten deren Werte.
  Bei einem solchen Prüflauf wechselt „Fortsetzen…“ zur Prüfung seiner Reihe und übernimmt
  Profilname, Prüfverfahren, Worker, Paketgröße, Priorität und seine Bereiche als Einschränkung,
  ohne Nachprüfung und ohne automatische Abstimmung; bestandene Pakete fallen heraus. Eine
  unterbrochene Nachprüfung setzt sich so nicht fort, dafür „Bestandene Bereiche erneut prüfen“ einschalten.
  Für jeden Suchlauf übernimmt „Wiederholen…“ alle Einstellungen samt Add-ons, schaltet die
  automatische Abstimmung und „In Datenbank speichern“ aus und rechnet so die ganze Auswahl
  erneut, etwa für Laufzeitvergleiche. „Als Profil sichern…“ schreibt dieselben Einstellungen
  als JSON-Profil, z. B. für `--profile` der CLI.
- „Ziegel“ zeigt die Ziegel einer Reihe seitenweise und sortierbar. Die Spalte „Nr.“ zählt
  fortlaufend über alle Seiten, wie in der Ziegelliste des Scans.
- „Statistik“ nennt Pfad, Schemaversion, Reihen, Ziegel, Läufe, Prüfläufe und
  übereinstimmende Kanten. „Zählreihe“ zeigt für eine wählbare Reihe die Anzahl primitiver
  Ziegel mit größter Kante a ≤ X bis zur vollständigen Grenze, wie `--stats`, dazu die
  Zählkurve N(X) doppelt logarithmisch und je Stützstelle den lokalen Exponenten α, die
  Steigung zur vorigen Stützstelle: Wüchse N(X) wie c · X^α, bliebe α gleich. Gestrichelt
  liegen zwei Referenzkurven darüber, c · X^α mit angepasstem c und α und c · √X; liegen die
  Punkte auf einer Geraden, passt diese Wachstumsform. Beides ist eine Beobachtung an den
  Daten, kein Beweis. „Ziegel/s je Suchweg“ zeigt aus `package_times` Ziegel/s oder Kanten/s je
  Suchweg über der größten Kante, doppelt logarithmisch, je Worker und je halbe Zehnerpotenz
  (wie `docs/Experimente/Paketzeiten/auswerten.py`); Läufe vor Schemaversion 10 fehlen.
- Alle vier Ansichten lesen den Bestand alle 5 s still neu, solange die App aktiv ist, sodass
  etwa Läufe der CLI in derselben Datenbank erscheinen; während eines eigenen Laufs erst nach
  dessen Ende. Der Knopf ↻ neben dem Titel liest sofort neu.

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

Ein gewöhnlicher Suchlauf nutzt die Datenbank nur mit `--store`.
`--store` legt die primitiven Ziegel jedes abgeschlossenen Bereichs in einer
SQLite-Datenbank ab und rechnet beim nächsten Aufruf nur die fehlenden Bereiche:

```sh
eulerziegel --ranges 1-5000000 --store                   # zentrale Datenbank, legt 1...5.000.000 ab
eulerziegel --ranges 1-10000000 --store                  # rechnet nur 5.000.001...10.000.000
eulerziegel --algo gaussian --ranges 1-10000000 --store  # zweite Ergebnisreihe in derselben Datenbank
eulerziegel --series                                # Reihen mit Abdeckung, Lücken und Prüfstand
eulerziegel --gaps 3                                # Lücken der Reihe 3, Format wie --ranges
eulerziegel --stats 3                               # Bestand und Zählreihe der Reihe 3
eulerziegel --stats                                 # Bestand und Zählreihe aller Ziegel
eulerziegel --continue 2 --ranges 1-20000000 --tune # Reihe 2 mit ihrem Grundprofil erweitern
eulerziegel --check 1 --algo gaussian               # Reihe 1 mit Gauß nachrechnen und vergleichen
eulerziegel --check 1 --algo euclid --workers 4 --recheck  # Selbstprüfung als Wiederholungsmessung
eulerziegel --ranges 1-500000 --store eigene.sqlite      # eigene Datei statt zentraler Datenbank
eulerziegel --store --backup Sicherung.sqlite            # Kopie der Datenbank, auch während eines Laufs
```

`--backup <Datei>` sichert die Datenbank mit der Online-Sicherung von SQLite: Die Kopie
zeigt einen Stand zwischen zwei Transaktionen, ist mit `integrity_check` geprüft und
kommt ohne `-wal`-Datei aus. Eine vorhandene Zieldatei wird nicht überschrieben. Laufende
Suchläufe erscheinen in der Kopie als unerwartet beendet und lassen sich dort fortsetzen.

`--store` ohne Pfad meint die zentrale Datenbank
`~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite`. Die Umgebungsvariable
`EULERZIEGEL_STORE` ersetzt diesen Ort, schaltet die Datenbank aber nicht ein. Für `develop`
setzen die Schemes `EulerZiegelCLI` und `EulerZiegelCLI (Release)` sie auf die
Dev-Datenbank `$(PROJECT_DIR)/Daten/dev.sqlite` (von git ausgenommen); im Terminal z. B.
`export EULERZIEGEL_STORE="$PWD/Daten/dev.sqlite"` im Projektordner. Eine Datenbank enthält beliebig viele Ergebnisreihen aus
Suchweg, vollständigen Optionen und globaler Untergrenze (z. B.
`euclid/side-pairs generator=mn ab 1`). Eine größere Obergrenze setzt eine Reihe
fort; ein anderer Suchweg, andere Optionen oder eine andere Untergrenze bilden eine
neue Reihe. Je Lauf stehen Kennung, Art (`search`/`check`), Profilname, Suchvertrag
(mit Core-Version), Git-Stand des Builds, Start, Dauer und Status (`running`,
`finished`, `cancelled`, `failed`) sowie Ausführungsparameter und Rechner in der
Datenbank; jeder Bereich verweist auf seinen Lauf und trägt seine Rechenzeit und eine
Prüfsumme seiner Funde (Anzahl und ein von der Reihenfolge unabhängiger Hash, ab Schemaversion 8).
Passt die Prüfsumme nicht mehr zu den Funden, etwa nach Bearbeitung in einem
Datenbankbetrachter, melden `--series` und „Reihen“ die betroffenen Bereiche. Nach einem
gespeicherten Lauf gibt die CLI Rechner und Rechenzeit der Bereiche (Anzahl, Summe,
längster) aus. Nach einem Abbruch (Ctrl-C) bleiben gelieferte Bereiche gültig, der nächste
Aufruf ergänzt die Lücken. Ein laufender Lauf hält eine Sperrdatei im Ordner
`<Ablage>-runs/` neben der Datenbank. Endet der Prozess unerwartet, gibt das System
die Sperre frei, und der Lauf erscheint trotz `running` als unerwartet beendet.
`--store` rechnet nur die
fehlenden Teile dieser Bereiche. Vor der Ablage prüft die Datenbankanbindung alle drei Flächendiagonalen,
Primitivität und Bereichszugehörigkeit. Ein ungültiger Fund verwirft den
gesamten aktuellen Batch einschließlich seiner Bereichsmarkierung.

**Suchlauf auf bestehender Reihe** (`--continue <id|Name>`): Suchweg, Optionen und
kleinste Kante (Grundprofil) kommen aus der Datenbank, Bereiche und Ausführungsparameter
(`--ranges`, `--workers`, `--range-size`, `--tune`, `--priority`) aus den Argumenten.
Ohne `--ranges` gilt die Reihe bis zu ihrer größten gesicherten Kante; gerechnet werden nur
Lücken. `--algo`, `--mode`, `--option`, `--min-edge` und `--profile` sind dabei unzulässig.
Der Profilname kommt wie in der GUI aus dem jüngsten Suchlauf der Reihe, `--name` ersetzt ihn.
`--gaps <id|Name>` nennt die Lücken bis zur größten gesicherten Kante in einer Zeile, die sich
als `--ranges` übernehmen lässt, z. B. um nur einen Teil davon fortzusetzen.
`--stats [<id|Name>]` zeigt Pfad, Schemaversion und den Bestand der gesamten Datenbank
wie die GUI-Ansicht „Statistik“ (Reihen, verschiedene primitive Ziegel, Läufe insgesamt,
davon Prüfläufe und übereinstimmende Kanten). Die Auswahl beschränkt nur die Zählreihe.
Für eine gewählte Reihe zeigt sie die Anzahl primitiver Ziegel mit größter Kante
`a ≤ X` für X = 10, 20, 50, 100, … und an der vollständigen Grenze, bis zu der die Reihe
lückenlos ab ihrer Untergrenze abgedeckt ist. Dahinter wird nicht gezählt. Bei einer
Untergrenze L > 1 zählen nur Ziegel mit `c ≥ L`. Ohne Reihe zählt `--stats` alle verschiedenen
Ziegel der Datenbank (`bricks`) bis zur größten vollständigen Grenze einer Reihe ab 1.
Reihen, deren Optionen der heutige Core anders vervollständigt, lehnt `--continue` ab,
statt still eine neue Reihe zu beginnen. Brute-Force-Reihen aus der Zeit vor der Option
`lowerBound` erhalten beim Öffnen der Datenbank `lowerBound=off` (Schema 7) und werden mit
einer gleichnamigen Reihe zusammengeführt; abweichende Funde in gemeinsam abgedeckten Kanten
verhindern die Migration.

**Prüflauf** (`--check <id|Name>`): Das Verfahren aus den Suchargumenten
(`--algo`, `--mode`, `--option`) rechnet die Abdeckung der Reihe nach und
vergleicht je Paket des Prüfers mit dem Bestand. Abgelegt wird nur das Ergebnis (`checks`,
Abweichungen in `check_differences`), nicht die Funde des Prüfverfahrens. Geprüft
werden Kanten, deren letzte Prüfung mit demselben Verfahren und denselben
Optionen fehlt oder abweicht; `--recheck` prüft die ganze Abdeckung erneut, etwa um eine
Selbstprüfung mit anderer Workerzahl als Wiederholungsmessung zu nutzen. `--ranges`
schneidet die Prüfung auf diese Bereiche zu, ohne Angabe gilt die ganze Abdeckung.
Worker und `--range-size` bestimmen die Prüfpakete, unabhängig von den abgelegten
Bereichen; die abgelegte Prüfdauer ist die Summe der Batch-Rechenzeiten eines Pakets. Die
kleinste Kante stammt von der Reihe, ein
abweichendes `--min-edge` ist ein Fehler. Prüft das Verfahren seine eigene
Reihe, weist die CLI darauf hin (keine unabhängige Prüfung). Ausgabe je abweichendem
Paket mit den Ziegeln, Zusammenfassung `Prüfung: X Pakete, Y übereinstimmend,
Z abweichend`; Exit-Code 1 bei Abweichung. Abgebrochene Prüfläufe lassen sich
fortsetzen.

**Externer Abgleich** (`--external <id|Name> --list <Datei> --source <Text> [--as-of <Text>]`):
Vergleicht die Funde einer Reihe mit einer veröffentlichten Ziegelliste aus einer lokalen
Datei, ohne Netzabruf. Die Liste enthält eine Zeile je Ziegel mit drei Kanten in beliebiger
Reihenfolge, getrennt durch Leerzeichen, Tabulator, Komma oder Semikolon; `#` leitet einen
Kommentar ein, Vielfache werden übersprungen. Listen mit einer Kante je Datei lassen sich z. B.
mit `paste -d ' ' a.txt b.txt c.txt` verbinden. Die Liste gilt bis zu ihrer größten Kante als
vollständig, mit `--ranges <von>-<bis>` für genau diesen Bereich. Verglichen werden nur
abgedeckte Kanten und Ziegel mit `c` ab der Untergrenze der Reihe; das Ergebnis steht je Stück in
`external_checks` mit Quelle und Stand (ohne `--as-of` das Änderungsdatum der Datei). Je Quelle
zählt der jüngste Abgleich; übereinstimmende Kanten tragen das Siegel „extern“. Ausgabe je Stück
mit fehlenden und überzähligen Ziegeln, Exit-Code 1 bei Abweichung.

**Testreferenz** (`--export <id|Name> --list <Datei> [--ranges <von>-<bis>]`): Schreibt die Ziegel
eines Bereichs im Listenformat mit Kopf (Bereich, Reihe, schwächste Stufe, Prüfsumme, Herkunft),
wenn jede Kante darin mindestens unabhängig bestätigt ist; sonst nennt die CLI das erste zu
schwach gesicherte Stück. Ohne `--ranges` gilt die ganze Reihe, eine vorhandene Datei bleibt
unverändert. Die Testsuite liest `Tests/UnitTests/Testreferenz/Euklid-bis-10-Mio.txt`.

Schema (Version 10 in `PRAGMA user_version`, Kennung in `PRAGMA application_id`;
Spaltennamen und Typen auch für MariaDB gewählt, Fremdschlüssel aktiv). Dateien der
früheren Einzelablage (Schema 1 und 2) werden abgelehnt und neu gerechnet:

| Tabelle | Inhalt |
|---|---|
| `meta(key, value)` | Angaben zur Datenbank |
| `series(id, path, options, lower_edge)` | Ergebnisreihen, eindeutig über Suchweg, Optionen und Untergrenze; der Name (z. B. `euclid/side-pairs generator=mn ab 1`) wird daraus abgeleitet |
| `runs(id, kind, series_id, path, options, lower_edge, upper_edge, profile_name, core_version, git_revision, started_at, seconds, status, workers, range_size, selection, add_ons, build, host_model, host_cores, os_version, priority)` | Such- und Prüfläufe; bei `check` ist `series_id` die geprüfte Reihe, der Vertrag der des Prüfers. Ausführungsparameter (geplante Auswahl, z. B. `1...500,1001...2000`; Add-ons, z. B. `cancellation,sidePairCapacity=8`) sowie Build, Rechner und Priorität; NULL bei Läufen vor Schemaversion 4 bzw. 6 |
| `ranges(series_id, start_edge, end_edge, run_id, seconds, brick_count, brick_hash)` | abgeschlossene Bereiche größter Kanten je Reihe; angrenzende Bereiche desselben Laufs werden vereinigt, `seconds` ist die Summe ihrer Rechenzeiten im Worker (`EulerCore.Batch.elapsed`), `brick_count` und `brick_hash` die Prüfsumme der Funde |
| `bricks(a, b, c)` | primitive Ziegel, `a > b > c`, jeder einmal |
| `findings(series_id, a, b, c)` | Funde: welche Reihe welchen Ziegel gefunden hat; der Bereich folgt aus `a` |
| `checks(id, run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds)` | Prüfergebnis je Prüfpaket (`matched`/`mismatch`) mit Rechenzeit des Prüfverfahrens; die Grenzen wählt der Prüflauf, sie liegen in der Abdeckung |
| `check_differences(check_id, a, b, c, kind)` | vom Prüfer zusätzlich gefunden (`missing`) bzw. nur im Bestand (`extra`) |
| `external_checks(id, series_id, start_edge, end_edge, source, as_of, checked_at, result, listed, stored, missing, extra)` | Abgleich mit einer veröffentlichten Liste je abgedecktem Stück |
| `package_times(run_id, start_edge, end_edge, seconds, bricks)` | Rechenzeit und Funde je geliefertem Paket eines Suchlaufs; `ranges` vereinigt die Pakete, hier bleiben sie einzeln ([Experiment Paketzeiten](docs/Experimente/Paketzeiten/README.md)) |

Schemaversion 3 bis 9 werden beim Öffnen schrittweise auf 10 migriert; neu hinzugekommene
Spalten bleiben bei älteren Läufen NULL (unbekannt). Schema 5 legt `series`, `findings` und
`checks` neu an: Funde und Prüfungen verweisen nicht mehr auf einen Bereichsanfang, angrenzende
Bereiche desselben Laufs werden vereinigt. Schema 6 ergänzt `runs.priority`, Schema 7 führt
Brute-Force-Reihen ohne `lowerBound` zusammen (siehe oben), Schema 8 rechnet die Prüfsummen der
Bereiche aus den Funden nach, Schema 9 legt `external_checks` an, Schema 10 `package_times` (ältere Läufe ohne Paketzeiten). Jeder Bereich und jedes Prüfergebnis wird in einer Transaktion geschrieben. Im WAL-Modus
können Datenbankbetrachter während eines Laufs lesen. Beim Öffnen prüft die Ablage
Kennung und Schemaversion, Läufe passend zu ihrer Reihe, überlappende
Bereiche je Reihe, Funde außerhalb ihres Bereichs, Prüfungen innerhalb der Abdeckung und passend zum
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

### Profilformat

Profile verwenden ein gemeinsames JSON-Format mit den Blöcken Suchweg (`search`),
Lauf (`run`) und Add-ons (`addOns`). Felder, Defaults und Beispiele stehen in
[Profilformat](docs/Profilformat.md).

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
│   ├── Scan/    Suchlauf: ScanView, je Bereich eine Ansicht (Profil, Core, Dimensionen, Ziegelliste), Laufsteuerung, Profileditor und ScanViewModel
│   ├── Check/   Bestandsprüfung: Formular, Ergebnistabelle und CheckViewModel
│   ├── Store/   Ablage: Reihen, Läufe, Ziegel, Statistik und Vorschau-Ablage
│   └── Shared/  Gemeinsame Ansichten, Laufeinstellungen und Kantenbereich
├── Configuration/  Gemeinsame JSON-Profile und Darstellungshilfen für CLI und GUI
└── Storage/        SQLite-Ergebnisablage, Laufdaten und gespeicherte Such-/Prüfläufe
Tests/
├── UnitTests/         Target EulerZiegelCoreTests (Swift Testing)
└── PerformanceTests/  Target EulerZiegelPerformanceTests (XCTest-Messungen)
```

Suchwege, Vertrag des Core und die asynchrone Schnittstelle beschreibt
[Core-Schnittstelle](docs/CoreSchnittstelle.md).

## Richtlinien & Begriffe
- Verbindliche Projektrichtlinien: siehe [AGENTS.md](AGENTS.md)
- Begriffe/Namenskanon: siehe [Glossar](docs/Glossar.md)
- Aktueller Arbeitsstand und nächste Schritte: siehe [ProjectNotes](docs/ProjectNotes.md)
- Bisherige Änderungen und Entscheidungen: siehe [Changelog](CHANGELOG.md)
- Experimente, Messungen und Beobachtungen: siehe [Forschungslog](docs/Forschungslog.md)

## Lizenz

BSD-3-Clause, siehe [LICENSE](LICENSE).
