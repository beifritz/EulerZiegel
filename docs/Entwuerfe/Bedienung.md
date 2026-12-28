# Bedienung und Ausgabe sichten [VI]

Befundliste für M20, Stand 27.12.2026 (App 0.43.0). Befunde und Empfehlungen sind Vorschläge
[CA]; [VI] entscheidet je Zeile in der letzten Spalte. Neue Funktionen sind nicht Teil von M20;
ausgenommen sind entschiedene Lücken der Grundvollständigkeit (F13-Hinweis, F28) und die
Ausgabeformen (O3 `-q`/`-v`, O9 `--tsv`).

**Ziel**

Klar entschieden, was in GUI und CLI bleibt, wegfällt, zusammengelegt wird oder für die
Grundvollständigkeit fehlt, und welche Ausgaben schlanker werden. Die ABC-Stufe ordnet jede
Funktion nach Wichtigkeit für Bedienung und Anzeige und dient später als Maßstab für iPad und
iPhone.

**Umfang**

- ABC: **A** unverzichtbar (immer sichtbar, auf jedem Gerät), **B** nützlich (ein Klick
  entfernt), **C** selten oder für Experten (eingeklappt, Menü oder nur CLI/Mac).
- Wege: Anzahl der Stellen, an denen dieselbe Handlung möglich ist. Zwei Wege (Menü und
  kontextnah) sind auf dem Mac üblich; ab drei Wegen prüfen.
- Grundlage: Code und Proben mit der CLI aus dem Archiv 0.43.0 gegen eine Wegwerf-Datenbank.
  Die GUI-Befunde zur Größe stammen aus dem Code und brauchen eine Sichtprüfung [VI].

## Funktionen

| # | Funktion | GUI-Orte | CLI | Wege | ABC | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F1 | Seitenleiste | Abschnitte „Scan“ (4 Bereiche), „Prüfung“ (3 Bereiche), „Datenbank“ (4 Ansichten) = 11 Einträge | – | – | A | Die Bereiche stehen doppelt: als Einträge in der Seitenleiste und als Kopfzeilen zum Klappen. **Zusammenlegen:** Seitenleiste nur mit Aufgaben (Scan, Prüfung, Reihen, Läufe, Ziegel, Statistik), Bereiche nur über die Kopfzeilen. Passt auch für iPad. | Seitenleiste bleibt mit Bereichen (Ein/Aus wie bisher, Klappen über Kopfzeile bleibt für Höhenanpassung). Neu: Datenbank ebenfalls aus Bereichen (Reihen, Läufe, Ziegel, Statistik) mit `ScanPaneLayout`; Abschnitt = Modus, Eintrag = Bereich ein/aus; die Regel aus G1 gilt auch hier. Umbau freigegeben. Umgesetzt. |
| F2 | Datenbank öffnen, neu, schließen | Menü „Ablage“; Fuß der Seitenleiste (Name und drei Knöpfe) | `--store [Datei]` | 2 | A | Beide behalten (Mac-Standard). Fuß der Seitenleiste verkleinern: Name als Menüknopf mit Öffnen/Neu/Schließen statt drei Zeilen. | Wie empfohlen.**Umgesetzt.** |
| F3 | Zuletzt geöffnet, Datenbank sichern | Menü „Ablage“ | `--backup` | 1 | C | Behalten. | Wie empfohlen. |
| F4 | „In Datenbank speichern“ | Profil › Lauf (Schalter mit Dateiname) | `--store` | 1 | A | Behalten. Dateiname steht zusätzlich im Fuß der Seitenleiste: hier genügt der Schalter. | Wie empfohlen. |
| F5 | Ungesicherten Scan sichern oder verwerfen | Menü „Ablage“ (⌘S, „Ergebnisse verwerfen“); Zeile „Nicht gesichert“ im Bereich „Core“ | – | 2 | B | Behalten (Menü und kontextnah). | Wie empfohlen. |
| F6 | Scan erweitern | Menü „Lauf“; Zeile „Nicht gesichert“ | – | 2 | C | Nur ohne Datenbank sinnvoll; mit Datenbank leistet „Fortsetzen“ dasselbe. **Prüfen, ob raus.** | Raus, sofern ohne Datenbank nichts verloren geht (vorher prüfen). **Geprüft: bleibt** – ohne Datenbank einziger Weg, einen ungesicherten Scan ohne Neurechnung zu ergänzen; ein neuer Scan verwirft die Ergebnisse. |
| F7 | Start, Pause, Fortsetzen, Stop | Menü „Lauf“ (⌘R, ⌥⌘P, ⌘.); Kopfzeile „Core“ | Start mit Aufruf; Ctrl-Z/`USR1`, `fg`/`USR2`, Ctrl-C | 2 | A | Behalten. | Behalten. CLI: Pausenzeile kürzen auf „Pause Ctrl-Z · Fortsetzen fg · Stop Ctrl-C“, `kill`-Befehle in die Hilfe (mit O3). Einzeltasten in der CLI: neue Funktion, nicht M20. |
| F8 | Profil laden, speichern | Kopfzeile „Profil“; Läufe › „Als Profil sichern…“ | `--profile` | 2 | B | Behalten; beide Speicherwege haben verschiedene Quellen. | Behalten; CLI braucht kein Speichern von Profilen. |
| F9 | Suchweg, Optionen, kleinste Kante, Auswahl | Profil (Scan); Prüfung mit eigenem Suchweg | `--algo`, `--mode`, `--option`, `--min-edge`, `--ranges` | 1 | A | Behalten. GUI sagt „Algorithmus“ und „Ausführung“, Glossar „Ausführungsmodus“ (Z. 41) und „Ausführungsart“ (Z. 103): **Begriff vereinheitlichen.** | `mode` überall „Ausführungsart“ (Glossar, GUI, Doku), „Ausführungsmodus“ entfällt; „Algorithmus“ bleibt, „Verfahren“ nur als Oberbegriff in der Doku [CA]. |
| F10 | Worker, Paketgröße, Priorität, Zeitbudget, Abstimmung | Profil › Lauf | `--workers`, `--range-size`, `--priority`, `--time-limit`, `--tune` | 1 | B (Abstimmung, Zeitbudget), C (Worker, Paketgröße, Priorität) | Im Profil gleich gewichtet wie der Suchweg. **Umordnen:** C-Felder unter „Erweitert“ einklappen. „Automatisch abstimmen“ (GUI) und `--tune` (CLI): einen Begriff wählen. | Begriff „Abstimmung“ (GUI „Automatisch abstimmen“, `--tune` bleibt, Glossareintrag neu) [CA]. Zeitbudget bleibt sichtbar (auch in der Prüfung an gleicher Stelle); Worker, Paketgröße, Priorität unter „Erweitert“. Umgesetzt. |
| F11 | Add-ons | Profil › „Add-ons allgemein“, „Add-ons des Suchwegs“ | `--add-ons`, je Add-on | 1 | C | Zwei eigene Abschnitte für Expertenschalter. **Einklappen** wie F10. | Add-ons mit unter „Erweitert“, ein Klappbereich. Umgesetzt. |
| F12 | Reihe fortsetzen | Reihen › Kontextmenü und Knopf „Fortsetzen…“; Lücken › „Übernehmen…“ | `--continue`, `--ranges` mit Lücken | 3 | B | Drei Wege mit leicht verschiedenem Ergebnis (ganze Reihe oder nur Lücken). Behalten, aber Hilfetexte angleichen. | Reihe „Fortsetzen…“ bleibt (wie `--continue`); Lücken „Übernehmen…“ raus (gleiche Wirkung), „Kopieren“ bleibt [CA]. |
| F13 | Lauf fortsetzen, wiederholen | Läufe › „Fortsetzen…“, „Wiederholen…“ | – (nur `--continue` je Reihe) | 1 | C | „Fortsetzen…“ eines Laufs und einer Reihe unterscheiden sich nur in den Laufeinstellungen. **Prüfen, ob „Fortsetzen…“ unter Läufe raus kann**; „Wiederholen…“ behalten. | „Fortsetzen…“ unter Läufe bleibt (übernimmt geplante Auswahl, nötig für Zeitbudget-Läufe); „Wiederholen…“ bleibt. Neu: gewählter Lauf zeigt „Auswahl inzwischen vollständig“ oder „noch N Kanten offen“, „Fortsetzen…“ nur bei offenem Rest; Status bleibt unverändert. Umgesetzt. |
| F14 | Prüfung wählen und starten | Seitenleiste „Prüfung“; Reihen › „Prüfen…“; Reihen-Menü im Prüfkopf | `--check` | 3 | B | Mit F1 entfällt der Weg über die Seitenleistenbereiche; „Prüfen…“ und Reihen-Menü bleiben. | Wie empfohlen; der Weg über die Seitenleiste bleibt mit F1. |
| F15 | Reihen ansehen | Reihen: Tabelle mit 13 Spalten, Abdeckungskarte, Lücken | `--series` | 1 | A | **Überladen:** Fünf Prüfstand-Spalten zu einer („3 Stufen / abweichend“) zusammenfassen; Bereiche und Kleinste Kante ab stehen im Namen. | Wie empfohlen; Ausgabe überschaubar halten. Spalte „Geprüft“ mit „abweichend“, gleiche Begriffe wie `--series` (O7). **Umgesetzt.** |
| F16 | Lücken anzeigen, kopieren | Reihen › Lücken | `--gaps` | 1 | B | Behalten. | Wie empfohlen; mit F12 bleibt nur „Kopieren“. |
| F17 | Gespeicherte Ziegel | Datenbank › Ziegel | – | 1 | B | Behalten; CLI zeigt Ziegel nur nach einem Lauf. Kein Bedarf (extern per SQL). | Wie empfohlen. |
| F18 | Statistik, Zählreihe N(X) | Datenbank › Statistik | `--stats` | 1 | A (Zählreihe), C (Pfad, Schemaversion, Paketrate) | Zählreihe nach oben, Pfad und Schemaversion nach unten. **Paketrate prüfen, ob raus** (gehört zu Laufzeitvergleichen, nicht zum Bestand). | Zählreihe nach oben, Pfad und Schemaversion nach unten; Paketrate raus [CA]. |
| F19 | Laufanzeige | Core: Zustand, Fortschritt, Restzeit, Ziegel, gesichert, offene Kanten, Kanten/s, Pakete, Balkenschalter, „Laufeinstellungen“, „Details“ | Statuszeile, Endblock | 1 | A (Zustand, Fortschritt, Restzeit, Ziegel), B (Pakete, gesichert), C (Kanten/s, offene Kanten, Balken, Details) | **Überladen** für kleine Fenster: A-Zeile oben, C hinter „Details“. Balkenschalter mit drei Zuständen ist schwer zu lesen; nur „an/aus“ mit Automatik als Standard erwägen. | Oben Zustand, Fortschritt, Restzeit, Ziegel; Kanten/s, offene Kanten, Balken je Worker und Details hinter „Details“. Automatik der Balken raus (`packagesFast`, `slowLatched`, `BarsMode`, Hasen-Symbol): einfacher Schalter an/aus, Standard aus, bleibt über Läufe erhalten. Andockstelle unter „Geparkt“. Umgesetzt. |
| F20 | Filterstatistik | Eigener Bereich, nur mit Add-on | Add-on `filterStatistics` | 1 | C | Behalten (M19). | Bleibt als C nur mit Add-on (Entscheidung M19), kein Schaufenster. |
| F21 | Dimensionen | Eigener Bereich, nur Scan | – | 1 | C | Anschauung ohne Bezug zur Zählung; nach der Regel „Vorhandene Werkzeuge zuerst“ **prüfen, ob eingeklappt als Standard oder raus.** | Schrumpft auf die Skizze des gewählten Ziegels (`BrickSketch`) mit Kanten und Flächendiagonalen; Größenleiter und Volumenvergleich raus. Skizze als Blickfang oben in die README („5 Sekunden“) mit dem Satz zur offenen Raumdiagonale. Geparkt-Eintrag „Dimensionen ausbauen“ und Entwurf dann anpassen. Umgesetzt bis auf die README (M20 Schritt 4); Vergleichsobjekt als Text bleibt [VI]. |
| F22 | Ziegeldetails, Diagonalen | Ziegelliste › Auswahl | – | 1 | B | Behalten. | Wie empfohlen. |
| F23 | Abgleich mit externer Liste, Testreferenz | – | `--external`, `--export` | 1 | C | Nur CLI genügt. | Bleibt nur CLI. Die CLI dient dem Agenten (Messen, Testen), [VI] am Terminal (kleine Tests, Vervollständigung) und fremden Rechnern (iMac, Messskripte, Ergebnisse in die Datenbank). Daher: Skripte lesen Listen und Endblock über `--tsv` (O9); `Suchraumanalyse/messen.sh` und `EuclidAddOnVergleich/ab-messung.py` (passt schon heute nicht mehr) im selben Commit umstellen. Die Ereigniszeilen `Pausiert`/`Fortgesetzt` (`Dauerlauf/dauertest.sh`) bleiben stabil [CA]. |
| F24 | Fähigkeiten, Version, Vervollständigung | „Über EulerZiegelApp“ | `--capabilities`, `--version`, `--completion zsh` | 1 | C | Behalten. | Wie empfohlen. |
| F25 | Neu laden | Knopf in jeder Datenbankansicht; automatisch alle 5 s | – | 2 | C | **Knopf raus**, die Automatik genügt. | Knopf raus. |
| F26 | Build-Konfiguration | „Debug“/„Release“ neben dem Titel „Scan“ | `--version` | 1 | C | **Raus aus dem Titel**, ins Über-Fenster. | Text „Debug/Release“ und Zweig „Unbekannte Konfiguration“ raus aus dem Titel; Debug färbt die ganze App orange (`.tint` unter `#if DEBUG`), Release ohne Kennzeichnung; Konfiguration weiter im Über-Fenster. Eigenes Dock-Symbol für Debug später bei Bedarf [CA]. |
| F27 | Hilfe | fehlt (Menü „Hilfe“ leer) | `--help` | 0 | B | Grundvollständigkeit: Steht als B im Backlog (Hilfe aus README und Glossar); hier nur vermerkt. | Menübefehlsuche im Menü „Hilfe“ genügt (analog zur CLI-Vervollständigung); toten Standardeintrag „EulerZiegelApp-Hilfe“ entfernen (`CommandGroup(replacing: .help) {}`), Suchfeld in der App prüfen. Backlog B „Hilfe“ bleibt [CA]. |
| F28 | Befehlszeile einrichten | fehlt | fehlt | 0 | B | Grundvollständigkeit: Die CLI liegt im App-Paket (`Contents/MacOS/eulerziegel`); aus dem Archiv auf einem fremden Rechner ist sie nur über den vollen Pfad erreichbar. | `--install`/`--uninstall` und Menü „EulerZiegel“ „Befehlszeile einrichten …“/„… entfernen …“: Link `~/.local/bin/eulerziegel` auf die CLI im App-Paket (Ordner bei Bedarf anlegen; macOS hat ihn nicht im Standard-`PATH`, `/usr/local/bin` bräuchte Adminrechte) und Vervollständigung `~/.zsh/completions/_eulerziegel`, ohne Adminrechte. `~/.zshrc` bleibt unberührt; fehlen `PATH` oder `fpath`, die Zeile zum Einfügen anzeigen. Entfernen löscht nur diese beiden Dateien und den Link nur, wenn er auf eine EulerZiegel-App zeigt. Aktualisieren = erneut einrichten, überschreibt nur eigene Dateien und meldet „aktuell“ oder „aktualisiert“. Erkennung veralteter Links beim Start: Backlog C. Beide Optionen in die Optionstabelle (O1). Dazu Manpage `eulerziegel.1` [VI]: Optionsteil aus der Optionstabelle erzeugt, fester Teil mit Beschreibung, Beispielen, Exitcodes, Signalen und Dateien; die README verkürzt die CLI-Bedienung auf Schnellstart und Verweis. Alles kommt aus dem aufrufenden Binary [VI]: `--install` verlinkt genau dieses (Symlinks aufgelöst; `ez --install` → Release, `ezd --install` → Debug in DerivedData, im Archiv die CLI im App-Paket) und schreibt Manpage (`--manpage`, nach `~/.local/share/man/man1/`, dort sucht `man` über den `PATH`) und Vervollständigung als Kopie; ein Binary in DerivedData liegt in keinem App-Paket. Liegt schon eine `_eulerziegel` in einem anderen `fpath`-Ordner (etwa einem oh-my-zsh-Plugin), nur Fundstelle melden. Eigene Dateien tragen die Kennzeile „erzeugt von eulerziegel“; nur sie werden überschrieben oder entfernt. |

## Ausgabe

| # | Ausgabe | Befund [CA] | Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- | --- |
| O1 | CLI `--help` | 36 Zeilen, 30 davon über 80 Spalten, längste 142 | Kurze Übersicht in Gruppen, je Option eine Zeile bis 80 Spalten; Erklärungen in die Bedienungsdoku. | Eine Optionstabelle im Bereich `CLI` als einzige Quelle für `--help` und `--completion zsh` (Name, Argument, Kurzbeschreibung, Gruppe, Vervollständigungswerte); Hilfe in Gruppen, eine Zeile je Option bis 80 Spalten; Erklärungen in die Bedienungsdoku. Neuer Typ freigegeben. |
| O2 | CLI-Fehler | Unbekannte Option `--foo` meldet „Wert für '--foo' fehlt“ und hängt die ganze Hilfe an. | „Unbekannte Option“ melden, danach nur „Hilfe: eulerziegel --help“. | Wie empfohlen: „Unbekannte Option: --foo“, danach nur „Hilfe: eulerziegel --help“. |
| O3 | CLI-Startblock | 8–10 Zeilen vor dem Lauf, Add-ons allein 3 Zeilen | Add-ons nur bei Abweichung vom Standard; Rechner und Profil in eine Zeile. | Startblock auf 4 Zeilen (Suchlauf mit Profil, Suchweg und Rechner; Lauf; Datenbank; Pausenzeile „Pause Ctrl-Z · Fortsetzen fg · Stop Ctrl-C“), Add-ons nur bei Abweichung. Drei Ausgabestufen [CA]: `-q`/`--quiet` (nur Ergebnis, Zahl der Ziegel, Dauer, Fehler, `Pausiert`/`Fortgesetzt`; mit `--tsv` nur die Endzeile; keine Statuszeile, die ohne Terminal heute jede Aktualisierung als Zeile schreibt), Standard (kurz), `-v`/`--verbose` (heutige Ausgabe). `-q` und `-v` schließen sich aus; kein `-vv` ohne Inhalt. Beide und `--tsv` in die Optionstabelle (O1). |
| O4 | CLI-Statuszeile | Passt sich der Terminalbreite an, Balken füllt den Rest. Doc-Kommentar nennt noch „Bereiche 21/60“ statt „Pakete“. | Behalten; Kommentar korrigieren. | Behalten; Doc-Kommentar „Bereiche 21/60“ → „Pakete“. |
| O5 | CLI-Endblock | „Euler-Bricks: 7“ statt Glossar „Ziegel“; „in 1 Bereichen“; „Rechenzeit der Bereiche … 0,000s“ ist bei kurzen Läufen Rauschen. | „Ziegel: 7“, Einzahl richtig, Bereichszeiten erst ab messbarer Dauer. | „Ziegel: 7“, Einzahl/Mehrzahl richtig, „Bereich“/„Paket“ nach Glossar; Rechenzeit nur mit `-v`. Skripte lesen den Endblock künftig über `--tsv` (O9), die Textform darf sich ändern. |
| O6 | CLI-Ziegelliste | Debugformat `Brick(a: 240, b: 117, c: 44)`; „… 1 weitere“ spart nichts (6 statt 7 Zeilen). | Format wie `--list` („240 117 44“) oder „240 × 117 × 44“; kürzen erst ab mehr als 10 Ziegeln. | Format „1.155 × 1.100 × 1.008“; kürzen erst ab mehr als 10 Ziegeln (5 vorn, „… N weitere“, 5 hinten); mit `-q` keine Liste. |
| O7 | CLI `--series` | Eine Zeile je Reihe mit rund 270 Zeichen | Spalten wie F15 (Reihe, bis, abgedeckt, Lücken, Ziegel, Prüfstand), passend für 80 Spalten. | Tabelle mit Kopfzeile, Name hinten, Spalten „geprüft“ und „abw.“; mit `-v` die fünf Prüfspalten und der Anteil. |
| O8 | CLI `--stats`, `--gaps`, Prüfung | Schlank und lesbar | Behalten. | Behalten. |
| O9 | CLI `--capabilities` | Markdown-Tabelle bis 140 Spalten mit englischen Spaltennamen (`tripletCount`, `sidePairCapacity`) | Deutsche Spalten nach Glossar, kürzer. Texte kommen teils aus dem Core: dann C-Eintrag mit Bereich `Core`. | Regel [CA]: Standardausgabe ist für Menschen. Ausgerichtete Spalten mit `shortLabel`, Brute-Force-Achsen nur mit Namen, Standardwerte nur mit `-v`, Optionsspalte auf 80 Spalten gekürzt. Für die ganze CLI eine gemeinsame Tabellenausgabe im Bereich `CLI`: jede Liste beschreibt ihre Spalten einmal; `--tsv` für Skripte, Agent und Import (Kopfzeile, Tabulator, Zahlen ohne Tausenderpunkt mit Dezimalpunkt, Dauer in Sekunden; Endblock als eine Zeile je Lauf). `-q` regelt die Menge, `--tsv` die Form. `messen.sh` und `ab-messung.py` auf `--tsv` umstellen. Neuer Typ und neue Option freigegeben. |
| G1 | Mindestfenster 960 × 620 | Seitenleiste 160–300, Detailkarte mindestens 540, Laufeinstellungen 240; `ViewThatFits` stapelt sie | Sichtprüfung [VI] im Mindestfenster und groß; bei Abschneiden die Mindestbreiten senken. | Start nur mit offenem Profil. Reichen die Mindesthöhen der offenen Bereiche nicht, klappt das Öffnen eines Bereichs die übrigen zu (Regel in `ScanPaneLayout.toggle`, gilt für Kopfzeile und Seitenleiste; keine feste Fenstergröße). Seitenleiste mindestens etwa 190 breit, damit „Bestand und Prüfung“ und „Abweichungen“ nicht abgeschnitten werden. Datenbank (F1): Start mit offenem ersten Bereich. Umgesetzt. |
| G2 | Reihen-Tabelle | 13 Spalten, bei 960 Breite horizontales Rollen | Mit F15 entschärft. | Mit F15 erledigt. |
| G3 | Laufanzeige | Bis zu neun Zahlen gleichzeitig | Mit F19 entschärft. | Mit F19 erledigt. |
| G4 | Läufe-Tabelle | Status und Art stehen ganz rechts und fallen bei schmalem Fenster heraus. | Nachtrag [VI]. | Status und Art auf Platz 2 und 3, gleich nach dem Start. Umgesetzt. |

## Hinweise für iPad und iPhone

Nur vermerkt, kein Umbau in M20: AppKit-Teile (`NSAlert`, `NSOpenPanel`, `NSSavePanel`,
`NSApp`) und Menübefehle bräuchten Gegenstücke; breite Tabellen (Reihen, Läufe) und die
Laufanzeige folgen der ABC-Stufe. Die CLI bleibt Mac.

## README für GitHub (erst besprechen)

Heute 556 Zeilen, davon GUI rund 160 und Ergebnisablage rund 150. Vorschlag [CA]:

- README auf etwa 100 Zeilen: Zweck, englischer Absatz, Bauen, „Erste Schritte“ mit drei
  CLI-Aufrufen und fünf Sätzen zur GUI, Wegweiser in die Doku, Lizenz.
- Ausführliche Bedienung von CLI, GUI, Ergebnisablage und Messungen nach `docs/Bedienung.md`.
- Ein eigenes Tutorial erst, wenn „Erste Schritte“ nicht reicht.
- Betrifft AGENTS.md („Bedienanleitungen in `README.md`“) und den Doku-Kanon.

## Vorgehen

1. [VI] entscheidet je Zeile. Erledigt.
2. Umsetzen in kleinen Commits je Bereich; CLI-Ausgaben bei 80 Spalten prüfen.
3. README nach Besprechung.
4. Nach der letzten Entscheidung alle Zeilen auf Widersprüche prüfen und bereinigen. Erledigt (28.12.2026).

**Prüfung**

- Jede Zeile hat eine Entscheidung [VI]; die Entscheidungen widersprechen sich nicht.
- CLI bei 80 Spalten ohne Umbruch in Hilfe und Listen; GUI im Mindestfenster ohne
  abgeschnittene Bereiche.
