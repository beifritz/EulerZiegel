# iMac14,2 – Nachprüfungen bis Kante 1.000.000

Im entpackten Ordner mit der Release-CLI aus develop und dem Alias ez in ~/.zshrc starten.

    zsh -i ./starten.zsh 01
    zsh -i ./starten.zsh 02 03 04 05
    zsh -i ./starten.zsh 06 07 08

Ohne Nummern laufen alle acht Profile. Alternativ ohne Alias ausführen.

    EZ_BIN="/voller/Pfad/eulerziegel" zsh -f ./starten.zsh

| Nr. | Suchweg | Parität | Restklassen | Worker |
| --- | --- | --- | --- | --- |
| 01 | Gauß direkt, Funktionstest | – | – | 4 |
| 02 | Brute Force mit Seitenpaaren | aus | aus | 4 |
| 03 | Brute Force mit Seitenpaaren | an | aus | 4 |
| 04 | Brute Force mit Seitenpaaren | an | an | 4 |
| 05 | Brute Force mit Seitenpaaren | an | an | 1 |

Bei 02 und 03 ist lowerBound aus, bei 04 und 05 an. Die Läufe 01 bis 05
verwenden Paketgröße 10.000. Alle Add-ons sind deaktiviert.

06, 07 und 08 wiederholen jeweils 02, 03 und 04 mit denselben Filtern.
Für Dateien mit der Endung `-tune.json` setzt das Skript `--tune`. Die CLI
wählt Workerzahl und Paketgröße auf dem iMac. Beim manuellen Start dieser
Profile ebenfalls `--tune` angeben.

02 und 03 nähern die beiden erinnerten Varianten an.
Der frühere Suchweg und die Workerzahl sind ungewiss. 04 und 05 vergleichen
die Workerzahl. Für Zeitvergleiche die Dauer im Log verwenden.

Jede Nachprüfung vergleicht den ersten Bereich der Euklid-Reihe 1 erneut.
Erwartet wird ein übereinstimmender Bereich ohne Abweichung. Bei Fehlern
stoppt die Folge. Einzelne Nummern lassen sich wiederholen.
Nach Abschluss den Ordner samt dev.sqlite und Logs separat zurückkopieren.
Die ursprüngliche Dev-Ablage beim Rücktransport nicht überschreiben.
