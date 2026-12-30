# Anleitung zur App

Bedienung der App EulerZiegel: Fenster, Scan, Prüfung und Datenbank. Die CLI beschreibt
`man eulerziegel` (nach „Befehlszeile einrichten“, sonst `eulerziegel --manpage`), Begriffe das
[Glossar](Glossar.md), die Ablage selbst [Ergebnisablage](Ergebnisablage.md).

## Start

Im Scheme `EulerZiegelApp` die App starten, `EulerZiegelApp (Release)` startet sie
optimiert. Sie beginnt mit Gauß direkt, dem Bereich `1...1000` und ohne geöffnete
Datenbank. Wie Fortschritt, Abstimmung und Laufzeitanalyse rechnen, steht in
[Fortschritt](Fortschritt.md).

## Fenster

Die Seitenleiste hat drei Abschnitte: „Scan“ (Profil, Core, Dimensionen, Ziegelliste),
„Prüfung“ (Bestand und Prüfung, Core, Abweichungen) und „Datenbank“ (Reihen, Läufe,
Ziegel, Statistik). Ein Klick auf einen Bereich zeigt nur diesen, ⌘-Klick nimmt weitere
hinzu; die gewählten Bereiche teilen sich die Höhe. Die Kopfzeilen klappen Bereiche
zusätzlich ein und aus, die Griffe ändern ihre Höhe. Reicht die Fensterhöhe nicht für alle
gewählten Bereiche, bleibt nur der zuletzt geöffnete offen. Zu Beginn sind nur „Profil“ und
„Reihen“ offen. ⌘N öffnet weitere Fenster. Jedes hat eigene Datenbank, eigenes Profil,
eigenen Prüfauftrag und eigene Ergebnisse und rechnet unabhängig; „Scan läuft“ oben in
der Seitenleiste führt zum Lauf des Fensters. Setzen zwei Fenster dieselbe Reihe in
derselben Datei fort, rechnet das spätere nur die Bereiche, die das frühere nicht
reserviert hat; ebenso, wenn die CLI dieselbe Reihe gerade rechnet. Schließen eines Fensters
stoppt seinen Lauf, beim Beenden fragt die App für alle Fenster mit ungesicherten Ergebnissen nach.

## Laufsteuerung

Die Kopfzeile „Lauf“ enthält Scan oder Prüfen, Pause,
Fortsetzen und Stop sowie die aktive Laufzeit. Sie bleibt auch eingeklappt
sichtbar. Das Menü „Lauf“ enthält dieselben Befehle für das aktive Fenster:
„Scan starten“ bzw. „Prüfung starten“ (⌘R, wechselt zur Scan-Ansicht),
„Pause/Fortsetzen“ (⌥⌘P) und „Stop“ (⌘.). „Pause“ vergibt keine neuen Pakete mehr. Bereits vergebene Pakete
laufen aus, dann erscheint „Pausiert“ und die Uhr hält an. Pausen zählen nicht
zur Laufzeit und gelten nur in der laufenden App. „Stop“ bricht kooperativ ab.
Angezeigte Ziegel bleiben als unvollständiges Ergebnis erhalten, ein teilweise
geprüfter Bereich bleibt offen.

## Profil

Die Karten Profildaten, Grundprofil, Lauf, Auswahl und „Erweitert“ bearbeiten
dasselbe JSON-Profil wie die CLI
([Profilformat](Profilformat.md)); „Profil laden…“ und „Profil speichern…“
lesen und schreiben es. „Herkunft“ nennt die Aktion, die das Profil zuletzt gefüllt hat
(„Neues Profil“, „Geladen: …“, „Fortsetzen: Reihe …“ oder „Fortsetzen: Lauf vom …“), und
„bearbeitet“, sobald man danach etwas ändert. Der Suchweg zeigt je Optionsachse eine Auswahl, beim
Wechsel von Algorithmus oder Modus gelten wieder die Standards. Nicht
unterstützte Add-ons sind gesperrt oder als „wirkungslos“ markiert. „Erweitert“ fasst
Workerzahl, Paketgröße, Priorität und Add-ons zusammen; eingeklappt nennt die Karte
ihre Werte in einer Zeile.
„Kleinste Kante ab (c)“ entspricht `--min-edge` und steht mit Suchweg und Optionen im
Abschnitt „Grundprofil (Reihe)“. „Automatisch abstimmen“ setzt
Workerzahl und Paketgröße selbst, bei Priorität „Hintergrund“ höchstens so viele Worker wie
Effizienzkerne (ebenso `--tune`).
„Priorität“ wählt „Vordergrund“ (volle Leistung), „Nebenher“ (lässt etwa einem Xcode-Build
Vorrang) oder „Hintergrund“ (rechnet nur auf den Effizienzkernen und nur bei freiem Rechner, deutlich langsamer); sie gilt
für Scan und Prüfung. „Zeitbudget“ (z. B. `90m` oder `8h`, leer ohne Budget; Scan und Prüfung
je eigenes) beendet den Lauf nach dieser aktiven Laufzeit wie „Stop“ und meldet „Zeitbudget erreicht“.
Zahlenfelder lesen und zeigen das regionale Zahlenformat.

## Auswahl (größte Kante)

Jede Zeile zeigt einen Bereich mit seinen Kanten und
deren Anzahl. „Bereich hinzufügen“ ergänzt hinter dem letzten Bereich einen weiteren
bis zum nächsten 1-2-5-Wert, „Entfernen“ löscht die gewählte Zeile. Der
logarithmische Regler rastet „frei“ oder auf „1-2-5“ ein. Die Felder Start und Ende
sowie „Als Text“ im `--ranges`-Format verwenden wie die CLI Kanten. Die Pakete
bildet der Core aus Auswahl und Paketgröße.

## Scan und Ergebnisse

„Scan“ startet die Suche. Abgeschlossene Pakete erscheinen
laufend in der Ziegelliste. Das Cockpit zeigt oben Zustand (Läuft, Pausiert, …),
Fortschritt mit Restzeit, Ziegel, mit Datenbank „gesichert hh:mm:ss“, und die Pakete als
Kreisreihe ([Fortschritt](Fortschritt.md)).
Die Karten „Laufeinstellungen“ und „Details“ stehen nebeneinander, wenn die Breite reicht, und
klappen über ihre Überschrift auf. „Details“ zeigt Kanten/s, offene Kanten, Phasen, Tripelzahl,
Filterzähler, die Laufzeitanalyse und mit „Balken je Worker“ jedes aktive Paket als Balken.
Bei eingeschalteter Filterstatistik erscheint der Bereich „Filterstatistik“ unter dem Core, im Scan
wie in der Prüfung; ohne Filterstatistik bleibt er ausgeblendet. Er erneuert sich wie die
Aktivitätsanzeige alle 0,5 s und zeigt jeden Zähler des
Suchwegs als Balken mit logarithmischer Länge, dazu Wert und Anteil an seiner Bezugsgröße.
Oben steht „Kantenkombinationen im Bereich“: alle a > b > c der bisher gelieferten Bereiche,
der naive Suchraum (bis X genau C(X, 3)). Er ist der volle Balken, und die Spalte rechts zeigt
jeden Zähler im Verhältnis dazu. Die Suchwege prüfen Paare statt einzelner Kantenkombinationen; bei Brute
Force direkt bis 2.000 sind 3,35 Mio. Kandidaten etwa 0,25 % der 1,33 Mrd. Kantenkombinationen.
„Laufeinstellungen“ zeigt, womit der laufende oder letzte Lauf gestartet wurde: Reihe,
gerechnete Auswahl, Worker, Paketgröße, Pakete, Priorität und Add-ons. Die
Ziegelliste ist über die Spaltenköpfe sortierbar (Vorgabe: a absteigend, neue Funde oben) und zeigt ab 1.000 Ziegeln Seiten.
Ein gewählter Ziegel zeigt rechts Kantenverhältnisse, Volumen und genäherte Diagonalen.
Der Bereich „Dimensionen“ zwischen Core und Ziegelliste (nur im Scan) zeigt den gewählten Ziegel oder sonst
den bisher größten Fund als Schrägbild mit den Kanten a, b, c und gestrichelten Flächendiagonalen, dazu
Kanten, Flächendiagonalen, Maße bei 1 mm je Kanteneinheit und das Volumen mit einem Vergleich
(„entspricht etwa 0,86 × Mauerziegel“, bis zur Erde).

## Datenbank

Unten in der Seitenleiste steht der Name der geöffneten Datei (sonst „Keine
Datenbank“) als Menüknopf; „Öffnen…“, „Neu…“, „Zuletzt geöffnet“ und „Schließen“ wählen, erzeugen oder schließen eine
`.sqlite`-Datei, der Tooltip nennt den Pfad. Dieselben Befehle
stehen im Menü „Ablage“ (engl. File) als „Neue Datenbank…“ (⇧⌘N), „Datenbank öffnen…“ (⌘O)
„Datenbank sichern…“ und „Datenbank schließen“; „Zuletzt geöffnet“ bietet dort die letzten fünf Datenbanken an,
nicht mehr vorhandene Dateien fallen beim Öffnen heraus. Beim Start öffnet ein Fenster die
Datenbank, die beim letzten Beenden offen war; nach „Schließen“ startet es ohne Datenbank.
Ist `EULERZIEGEL_STORE` gesetzt, öffnet es wie die CLI diese Datei, aus Xcode die
Dev-Datenbank. Ort und Namen wählst du in „Neu…“ und „Öffnen…“ selbst. „Datenbank sichern…“ schreibt
eine geprüfte Kopie, auch während ein Lauf schreibt (wie `--backup`). Eine Zieldatei, die ein
anderes Fenster oder Programm offen hat, ersetzt es nicht. Unter „Lauf“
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

## Prüfen

Der Abschnitt „Prüfung“ der Seitenleiste wechselt zum Prüflauf, sobald
die Datenbank eine Reihe mit Bereichen enthält; während eines Laufs ist der andere
Abschnitt gesperrt. „Prüfen…“ unter „Reihen“ öffnet ihn
für die gewählte Reihe. Such- und Prüflauf eines Fensters teilen ein Profil: Profilname,
Notiz, Suchweg (hier der Prüfweg), Priorität und Add-ons gelten in beiden Abschnitten,
Änderungen wirken sofort im anderen. Worker, Paketgröße und „Automatisch abstimmen“ führt
jede Laufart selbst. Das Prüfformular zeigt dieselben Karten „Profildaten“ und „Erweitert“ wie
der Scan, „Herkunft“ nennt die geprüfte Reihe. Untergrenze und Abdeckung sind fest. „Auswahl einschränken“
schneidet die Prüfung auf Bereiche größter Kanten zu, mit demselben Editor wie beim Scan.
Ohne Nachprüfung bleiben bestandene Kanten darin ausgenommen; „Zu prüfende Pakete“ zählt die verbleibenden Pakete und zeigt die Kantenzahl im Tooltip.
„Bestandene Bereiche erneut prüfen“ startet eine Nachprüfung (`--recheck`). Der
Prüfer vergleicht je eigenem Paket und speichert das Ergebnis, sobald das Paket
fertig ist. „Abweichungen“ listet fehlende und überzählige Ziegel.

## Bestand ansehen

- „Reihen“ zeigt wie `--series` je Reihe den Namen (mit kleinster Kante „ab“), die größte
  abgedeckte Kante, abgedeckte Kanten, Lücken, Ziegel, geprüfte und abweichende Kanten.
  Der Tooltip bei „Geprüft“ teilt in nur selbst, unabhängig, Referenz und extern geprüfte
  Kanten auf, der bei „Abgedeckt“ nennt den Anteil an der Kantengrenze.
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
- „Läufe“ listet Such- und Prüfläufe, die neuesten oben, mit Status
  ✓ abgeschlossen, ⚠ abgebrochen, ✗ fehlgeschlagen, … laufend und ↯ unerwartet
  beendet (etwa nach einem Absturz). Die Details
  nennen Worker, Paketgröße, Auswahl, Add-ons, Priorität, Rechner und Rechenzeit der Bereiche.
  Ein gewählter Suchlauf nennt, ob seine geplante Auswahl inzwischen vollständig ist oder wie viele
  Kanten noch offen sind, gemessen an den heute abgedeckten Bereichen seiner Reihe. Nur mit offenem
  Rest übernimmt „Fortsetzen…“ Profilname, Grundprofil, Auswahl, Worker, Paketgröße und Priorität in den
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
- „Statistik“ zeigt oben die „Zählreihe“: für eine wählbare Reihe die Anzahl primitiver
  Ziegel mit größter Kante a ≤ X bis zur vollständigen Grenze, wie `--stats`, dazu die
  Zählkurve N(X) doppelt logarithmisch und je Stützstelle den lokalen Exponenten α, die
  Steigung zur vorigen Stützstelle: Wüchse N(X) wie c · X^α, bliebe α gleich. Gestrichelt
  liegen zwei Referenzkurven darüber, c · X^α mit angepasstem c und α und c · √X; liegen die
  Punkte auf einer Geraden, passt diese Wachstumsform. Beides ist eine Beobachtung an den
  Daten, kein Beweis. Darunter stehen Reihen, Ziegel, Läufe, Prüfläufe und übereinstimmende
  Kanten, ganz unten Pfad, Dateigröße mit freiem Platz und Schemaversion. Ist mindestens ein
  Viertel der Datei frei, etwa nach einer Migration, kopiert „Befehl kopieren“ den
  `sqlite3`-Befehl zum Verkleinern (siehe [Ergebnisablage](Ergebnisablage.md)). Paketraten je Suchweg wertet
  `docs/Experimente/Paketzeiten/auswerten.py` aus.
- Alle vier Ansichten lesen den Bestand alle 5 s still neu, solange die App aktiv ist, sodass
  etwa Läufe der CLI in derselben Datenbank erscheinen; während eines eigenen Laufs erst nach
  dessen Ende.
