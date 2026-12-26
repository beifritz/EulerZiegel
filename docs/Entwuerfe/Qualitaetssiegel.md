# Storage: Qualitätssiegel und Testreferenz [VI]

Entwurf aus M17, Schritt 5. Entschieden [VI] am 26.12.2026 nach den Empfehlungen [CA].
Die Einplanung steht im [Backlog](../ProjectNotes.md#backlog).

**Ziel**

Für jede größte Kante `a` einer Reihe soll ablesbar sein, wie gut ihr Ergebnis gesichert ist,
auch für Kanten ohne Fund. Aus den am besten gesicherten Bereichen entsteht eine
Testreferenz, gegen die Tests und neue Suchwege laufen, statt einzelner Kontrollwerte
im Glossar und in den Tests.

**Voraussetzungen**

- Prüfstand und Vollständigkeitskarte: `SQLiteStore.series()` und `coverageMap(series:)` werten
  `ranges` und `checks` mit `sweep` und `state(of:own:)` aus. Heute gelten die Stufen Lücke,
  ungeprüft, nur selbst, unabhängig und abweichend. Unabhängig heißt dabei nur: anderer Suchweg
  oder andere Optionen als die Reihe.
- `checks` hält je Prüfpaket Grenzen, Ergebnis, `stored`, `missing`, `extra` und über `runs`
  den Prüfweg mit Optionen. `ranges` vereinigt angrenzende Bereiche eines Laufs (`insertJoined`).
- Brute Force direkt mit `lowerBound`, `parity` und `residues` auf `off` (die Vorgaben) ist die
  unabhängige Referenz laut Glossar.

**Umfang**

Siegelstufen je Kante, aufsteigend; eine Abweichung überdeckt alle Stufen:

| Stufe | Bedeutung | Quelle |
|---|---|---|
| 0 Lücke | nicht gesucht | `ranges` |
| 1 Gefunden | gesucht, ungeprüft | `ranges` |
| 2 Selbst bestätigt | Prüfung mit Suchweg und Optionen der Reihe | `checks` |
| 3 Unabhängig bestätigt | Prüfung mit anderem Suchweg oder anderen Optionen | `checks` |
| 4 Referenz | Prüfung mit Brute Force direkt ohne Filter | `checks` |
| 5 Extern abgeglichen | Abgleich mit einer veröffentlichten Liste, Quelle und Stand je Abgleich | neu |
| Abweichend | letzte Prüfung einer Prüfgruppe weicht ab | `checks` |

- Stufen 0–4 sind ohne Schemaänderung aus dem Bestand ableitbar; nur Stufe 5 und die
  Prüfsumme brauchen neue Spalten oder Tabellen.
- Die Vollständigkeitskarte und die Spalten der Reihentabelle zeigen die Stufen; CLI
  `--series` nennt sie in Kanten.
- Core: nur die Fähigkeit `isReference` (Entscheidung 1), sonst unverändert.

**Entscheidungen [VI]**

1. *Referenz erkennen:* Core-Fähigkeit `ReferencePath` am Suchweg-Typ, öffentlich als
   `EulerCore.Path.isReference(options:)`; für Brute Force direkt mit allen Filtern aus.
   Storage nennt keinen Suchweg. Core-Minor, mit der nächsten fachlichen Core-Änderung bündeln.
2. *Selbstreferenz:* Prüft eine Reihe mit ihrem eigenen Weg, bleibt es Stufe 2, auch wenn der
   Weg die Referenz ist. Referenz verlangt einen anderen Weg als die Reihe.
3. *Reichweite:* Zuerst die Kante messen, bis zu der eine Prüfung in einer Nacht endet; die
   Referenz nur bis dahin. Darüber ist Stufe 3 die höchste eigene Stufe. Messung vom
   26.12.2026 ([Forschungslog](../Forschungslog.md)): Die Dauer wächst etwa mit a², eine
   Nacht reicht von 1 bis etwa 15 Mio.
4. *Externer Abgleich:* eigene Tabelle `external_checks` (Reihe, Grenzen, Quelle, Stand,
   Anzahl, Ergebnis), befüllt per CLI aus einer lokalen Datei; kein Netzabruf im Programm.
   Passende Listen (etwa OEIS-Folgen mit b-Dateien; primitiv oder alle, Ordnung) bei der
   Umsetzung prüfen.
5. *Prüfsumme:* Anzahl und ordnungsunabhängiger Hash der Ziegel je Bereich in `ranges`
   (Summe eines 64-Bit-Mischwerts je Ziegel mod 2⁶⁴); `insertJoined` addiert beide beim
   Vereinigen. Schemaänderung; die Migration rechnet die Werte aus `findings` nach.
6. *Testreferenz:* Datei im Testtarget mit Bereich, Suchvertrag, Stufe und primitiven Ziegeln,
   per CLI aus Bereichen ab Stufe 3 erzeugt. Tests vergleichen Anzahl und Prüfsumme; die
   Kontrollwerte im Glossar verweisen auf die Datei.
7. *Speicherung:* Stufen nicht speichern, sondern wie heute aus `checks` ableiten.

**Vorgehen**

1. Core: `isReference(options:)` mit Test, gebündelt mit der nächsten fachlichen Core-Änderung.
2. Reichweite der Referenz messen (Entscheidung 3), Ergebnis ins Forschungslog.
3. Stufe 4 in `state(of:own:)` und der Vollständigkeitskarte ergänzen, mit Test.
4. Prüfsumme in `ranges` mit Migration und Test (Entscheidung 5).
5. Externer Abgleich per CLI (Entscheidung 4).
6. Testreferenz erzeugen und in die Tests einbinden (Entscheidung 6).

**Prüfung**

- Eine Reihe mit Selbst-, Fremd- und Referenzprüfung zeigt die drei Stufen in Karte und Tabelle.
- Ein absichtlich gelöschter Fund fällt über die Prüfsumme auf.
- Die Testsuite nutzt die Testreferenz; die bisherigen Kontrollwerte stimmen mit ihr überein.
