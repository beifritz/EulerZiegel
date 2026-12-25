# Profil als Ausgangspunkt jeder Aktion [VI]

Entwurf vom 25.12.2026. Die Einplanung steht in den [Projektnotizen](../ProjectNotes.md).
Vorschläge von [CA] sind markiert und noch nicht entschieden.

**Ziel**

Jede Aktion, die einen Lauf startet, füllt zuerst das Profil. Dort sieht man vor dem Start
Profilname, Zweck, Suchweg, Bereiche, Ausführung und Add-ons und kann sie ändern. Gestartet
wird nur aus dem Profil. So muss sich niemand merken, woher ein Wert stammt, etwa dass
„Prüfen…“ den Profilnamen des Scans übernimmt.

**Voraussetzungen**

- Begriffe nach dem [Glossar](../Glossar.md): Profil, Profilname, Grundprofil, Reihe, Lauf,
  Prüfauftrag, Lücke.
- Bedienung heute: [README](../../README.md), Abschnitte „Fenster“, „Bestand ansehen“ und
  „Ergebnisablage“; Profilformat in [Profilformat](../Profilformat.md).

**Ausgangslage**

Beobachtete Unstimmigkeiten beim Profilnamen (25.12.2026):

| # | Stelle | Verhalten heute |
| --- | --- | --- |
| 1 | GUI „Prüfen…“ | Die Prüfung kopiert beim ersten Öffnen das ganze Scanprofil (`StoreViewModel.selectCheck`). Der Name ist im Prüfformular weder sichtbar noch änderbar; spätere Änderungen am Scan erreichen die Prüfung nicht. |
| 2 | Prüflauf in „Läufe“ | Trägt den Namen des Scanprofils, auch wenn mit einem anderen Suchweg geprüft wurde. |
| 3 | CLI ohne `--profile` | Name „Standard“, auch bei `--check` und `--continue`; kein Schalter für den Namen. |
| 4 | GUI „Fortsetzen…“ | In „Reihen“ bleibt der Name aus dem Editor, in „Läufe“ kommt der Name des Laufs. |
| 5 | Bezeichnung | Feld „Profilname“, Spalte in „Läufe“ nur „Profil“. |

Heute gibt es zwei Formulare: den Profileditor des Scans (`ProfileEditor`) und das
Prüfformular (`CheckForm`) mit eigener Profilkopie im `CheckViewModel`. „Fortsetzen…“ in
„Reihen“ und „Läufe“ füllt bereits das Scanprofil und startet nicht selbst
(`ScanViewModel.continueSeries`, `continueRun`).

**Aktionen**

| Aktion | Heute | Was ins Profil kommt |
| --- | --- | --- |
| Neuer Scan | Profileditor | Standard bzw. das zuletzt bearbeitete Profil |
| Profil laden | „Profil laden…“ | JSON-Datei |
| Fortsetzen Reihe | „Reihen“ → Scan | Grundprofil der Reihe, Kanten bis zur größten gesicherten Kante |
| Fortsetzen Lauf | „Läufe“ → Scan | zusätzlich Profilname, Auswahl, Worker, Paketgröße, Priorität |
| Lücken übernehmen | nur „Kopieren“ unter „Reihen“ | Grundprofil der Reihe, die Lücken als Bereiche (neu) |
| Erweitern | „Nicht gesichert“ → „Erweitern“ | fehlende Bereiche des gehaltenen Scans |
| Prüfen Reihe | „Reihen“ → Prüfformular | Zielreihe, Prüfweg, Auswahl, Ausführung |
| Nachprüfen | Schalter im Prüfformular, CLI `--recheck` | wie Prüfen, dazu bestandene Bereiche |
| Lauf wiederholen | fehlt | identische Einstellungen, z. B. für Laufzeitvergleiche (neu) |
| Lauf als Profil sichern | fehlt | Einstellungen eines Laufs als JSON, etwa für die CLI (neu) |

**Umfang**

- Nur Configuration und GUI, dazu kleine CLI-Ergänzungen; Core und Schema bleiben
  unverändert.
- Der Profilname bleibt der Name jedes Laufs, wie in DB, JSON, GUI und CLI heute.
- Der Ablauf wird schrittweise umgestellt; jeder Schritt ist für sich nutzbar.

**Vorschlag [CA]**

- Das Profil erhält einen **Zweck**: Scan oder Prüfung. Bei Prüfung kommen Zielreihe,
  „Bestandene Bereiche erneut prüfen“ und „Auswahl einschränken“ hinzu. Der Suchweg ist
  dann der Prüfweg; Grundprofil und Bereiche stammen aus der Zielreihe.
- Eine **Herkunftszeile** oben im Profil nennt die Aktion, die es gefüllt hat, z. B.
  „Fortsetzen: Reihe 3“ oder „Prüfen: Reihe 1“, und zeigt „bearbeitet“, sobald man etwas ändert.
- Alle Befehle in „Reihen“ und „Läufe“ füllen nur das Profil, wechseln in Scan bzw.
  Prüfung und öffnen den Bereich „Profil“. Gestartet wird dort.

**Vorgehen (Skizze für einen Meilenstein)**

1. Kleine Bereinigungen vorab: Spalte „Profilname“ in „Läufe“; CLI `--name <Text>`
   überschreibt den Profilnamen, auch zusammen mit `--profile`.
2. Herkunftszeile im Profil für die bestehenden Aktionen (Neu, Laden, Fortsetzen Reihe,
   Fortsetzen Lauf, Erweitern).
3. Profilname im Prüfformular sichtbar und änderbar; vorbelegt mit dem Scanprofil.
4. Neue Aktionen: Lücken übernehmen, Lauf wiederholen, Lauf als Profil sichern.
5. Prüfung als Zweck im selben Profil: ein Formular mit Umschalter Scan/Prüfung statt
   zwei getrennter Formulare.

**Offene Fragen**

1. Ein Profil mit Umschalter Scan/Prüfung oder je Zweck ein eigenes Profil? Behält das
   Scanprofil seine Werte, wenn man kurz prüft?
2. Gehört der Zweck ins JSON, z. B. `check: { "series": "…", "recheck": true }`, damit die
   CLI ein Prüfprofil laden kann? Heute trennt die CLI das über `--check <Reihe>`.
3. „Fortsetzen…“ einheitlich: Profilname aus dem Editor behalten oder aus dem Lauf bzw. dem
   letzten Lauf der Reihe übernehmen?
4. Name für den Zweck im Glossar: „Zweck“, „Auftrag“ (Suchauftrag/Prüfauftrag) oder
   „Laufart“ (passend zu `runs.kind` mit `search`/`check`)?
5. Soll „Lauf wiederholen“ auch die Add-ons des Laufs übernehmen (heute bleiben sie beim
   „Fortsetzen…“ wie eingestellt)?

**Prüfung**

- Jede Aktion der Tabelle füllt das Profil sichtbar, ohne selbst zu starten.
- Profilname und Herkunft sind vor jedem Start ablesbar, auch bei der Prüfung.
- CLI und GUI erzeugen für dieselbe Aktion denselben Profilnamen in `runs.profile_name`.
