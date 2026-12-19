# Dynamische Unterkante für Flächenpaare

Das [Prüfskript](dynamische-unterkante.py) untersucht, wie der Abstand
zwischen der größten Kante und der Flächendiagonale die kleinste mögliche
Partnerkante begrenzt. Die Herleitung und die Ergebnisse stehen im
[Forschungslog vom 17. Dezember 2026](../../Forschungslog.md#2026-12-17--dynamische-unterkante-für-flächenpaare).

## Aufruf

Im Projektstamm mit einer vorhandenen SQLite-Ablage ausführen.

```sh
python3 docs/Experimente/DynamischeUnterkante/dynamische-unterkante.py Daten/dev.sqlite
```

Die Option `--abstaende` ergänzt die Untersuchung der
[Diagonalabstände von 1 bis 14](../Diagonalabstaende/README.md).
Der [Brute-Force-Vergleich](../UnterkanteBruteForce/README.md) untersucht die Auswirkungen auf die Suche.
