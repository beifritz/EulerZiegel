# Profil als Ausgangspunkt jeder Aktion [VI]

Entwurf vom 25.12.2026, umgesetzt mit M11 in Version 0.35.0 (siehe [Changelog](../../CHANGELOG.md)).
Die Entscheidungen hat [VI] getroffen bzw. bestätigt.

**Ziel**

Jede Aktion, die einen Lauf startet, füllt zuerst das Profil. Dort sieht man vor dem Start
Profilname, Zweck, Suchweg, Bereiche, Ausführung und Add-ons und kann sie ändern. Gestartet
wird nur aus dem Profil. So muss sich niemand merken, woher ein Wert stammt, etwa dass
„Prüfen…“ den Profilnamen des Scans übernimmt.

**Voraussetzungen**

- Begriffe nach dem [Glossar](../Glossar.md): Profil, Profilname, Grundprofil, Reihe, Lauf,
  Prüfauftrag, Lücke.
- Bedienung heute: [Anleitung](../Anleitung.md), Abschnitte „Fenster“ und „Bestand ansehen“, sowie
  [Ergebnisablage](../Ergebnisablage.md); Profilformat in [Profilformat](../Profilformat.md).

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
| Lücken übernehmen | „Reihen“ → „Übernehmen…“ bei den Lücken | Grundprofil der Reihe, die Lücken als Bereiche |
| Erweitern | „Nicht gesichert“ → „Erweitern“ | fehlende Bereiche des gehaltenen Scans |
| Prüfen Reihe | „Reihen“ → Prüfformular | Zielreihe, Prüfweg, Auswahl, Ausführung |
| Nachprüfen | Schalter im Prüfformular, CLI `--recheck` | wie Prüfen, dazu bestandene Bereiche |
| Lauf wiederholen | „Läufe“ → „Wiederholen…“ | identische Einstellungen samt Add-ons, ohne Datenbank, z. B. für Laufzeitvergleiche |
| Lauf als Profil sichern | „Läufe“ → „Als Profil sichern…“ | Einstellungen eines Suchlaufs als JSON, etwa für die CLI |

**Umfang**

- Nur Configuration und GUI, dazu kleine CLI-Ergänzungen; Core und Schema bleiben
  unverändert.
- Der Profilname bleibt der Name jedes Laufs, wie in DB, JSON, GUI und CLI heute.
- Der Ablauf wird schrittweise umgestellt; jeder Schritt ist für sich nutzbar.

**Entscheidungen [VI] (25.12.2026)**

- Ein Profilformular mit der **Laufart** „Suchlauf“ oder „Prüflauf“ (passend zu `runs.kind`).
  Beim Prüflauf kommen Zielreihe, „Bestandene Bereiche erneut prüfen“ und „Auswahl
  einschränken“ hinzu; der Suchweg ist dann der Prüfweg, Grundprofil und Bereiche stammen
  aus der Zielreihe.
- Das JSON-Profil bleibt ein Suchprofil; die CLI prüft weiter mit `--check <Reihe>`.
- „Fortsetzen…“ übernimmt den Profilnamen aus dem Lauf („Läufe“) bzw. aus dem letzten
  Suchlauf der Reihe („Reihen“). Die Herkunftszeile zeigt ihn, ändern geht im Profil.
- Die Laufart folgt dem Abschnitt der Seitenleiste („Scan“ bzw. „Prüfung“). Das Profil
  behält beim Wechsel beide Teile (Bereiche des Suchlaufs, Zielreihe des Prüflaufs), sodass
  ein kurzer Prüflauf den Suchlauf nicht überschreibt.
- Eine **Herkunftszeile** oben im Profil nennt die Aktion, die es gefüllt hat, z. B.
  „Fortsetzen: Reihe 3“ oder „Prüfen: Reihe 1“, und zeigt „bearbeitet“, sobald man etwas ändert.
- Alle Befehle in „Reihen“ und „Läufe“ füllen nur das Profil, wechseln die Laufart und
  öffnen den Bereich „Profil“. Gestartet wird dort.
- „Lauf wiederholen“ übernimmt auch die Add-ons aus den Laufdaten, weil es um gleiche
  Bedingungen geht; „Fortsetzen…“ lässt sie wie eingestellt.
- „Lauf wiederholen“ schaltet „In Datenbank speichern“ und „Automatisch abstimmen“ aus und
  rechnet die ganze Auswahl neu; mit Datenbank würde nur Fehlendes gerechnet.
- Notiz und Zeitbudget bleiben bei „Lauf wiederholen“ und „Lauf als Profil sichern“ leer,
  weil die Laufdaten sie nicht enthalten.
- Beide Aktionen gibt es nur für Suchläufe; das JSON-Profil ist ein Suchprofil.

**Vorgehen** – umgesetzt in Meilenstein M11 (Schritte im [Changelog](../../CHANGELOG.md), 0.35.0).

**Prüfung**

- Jede Aktion der Tabelle füllt das Profil sichtbar, ohne selbst zu starten.
- Profilname und Herkunft sind vor jedem Start ablesbar, auch bei der Prüfung.
- CLI und GUI erzeugen für dieselbe Aktion denselben Profilnamen in `runs.profile_name`.
