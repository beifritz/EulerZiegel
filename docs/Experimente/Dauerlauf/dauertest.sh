#!/bin/sh
# Dauertest der CLI mit Ablage: Pause per Signal, Abbruch mit kill -9 und Neustart.
# Vergleicht Abdeckung und Funde mit einem ungestörten Kontrolllauf.
#
# Aufruf: docs/Experimente/Dauerlauf/dauertest.sh <eulerziegel> [Suchargumente ...]
#   <eulerziegel>    Pfad zur CLI (Release-Build)
#   Suchargumente    Standard: --algo brute-force --mode direct --ranges 1-400000
#                    --workers 4 --range-size 1000 (rund 50 s ungestört auf einem M1 Pro)
# Umgebung: PAUSE_S (Dauer der Pause, Standard 3), KILL_AFTER_S (Laufzeit vor jedem
# kill -9, Standard 12, länger als die Sicherungsfrist von 10 s), KILLS (Anzahl der
# Abbrüche, Standard 2).
# Exitcode 0, wenn alle Prüfungen bestehen, sonst 1.
set -eu

[ $# -ge 1 ] || { echo "Aufruf: $0 <eulerziegel> [Suchargumente ...]" >&2; exit 2; }
cli=$1
shift
[ $# -gt 0 ] || set -- --algo brute-force --mode direct --ranges 1-400000 --workers 4 --range-size 1000
pause_s=${PAUSE_S:-3}
kill_after_s=${KILL_AFTER_S:-12}
kills=${KILLS:-2}

work=$(mktemp -d)
control_db=$work/kontrolle.sqlite
test_db=$work/test.sqlite
failed=0
echo "Arbeitsordner: $work"

check() {
    if [ "$2" = "$3" ]; then
        echo "ok:     $1 ($2)"
    else
        echo "FEHLER: $1 (erwartet $3, erhalten $2)"
        failed=1
    fi
}

edges() { sqlite3 "$1" "SELECT coalesce(sum(end_edge - start_edge + 1), 0) FROM ranges"; }

# Wartet bis zu 60 s auf eine Zeile in einer Datei.
wait_for() {
    tries=0
    until grep -qx "$2" "$1"; do
        tries=$((tries + 1))
        [ $tries -le 600 ] || { echo "FEHLER: „$2“ nicht erschienen"; return 1; }
        sleep 0.1
    done
}

echo "1. Kontrolllauf ohne Störung"
"$cli" "$@" --store "$control_db" > "$work/kontrolle.out" 2> "$work/kontrolle.err"

echo "2. Testlauf mit Pause"
"$cli" "$@" --store "$test_db" > "$work/lauf1.out" 2> "$work/lauf1.err" &
pid=$!
sleep 1
kill -USR1 $pid
wait_for "$work/lauf1.err" "Pausiert"
before=$(edges "$test_db")
sleep "$pause_s"
check "Abdeckung steht während der Pause" "$(edges "$test_db")" "$before"
kill -USR2 $pid
wait_for "$work/lauf1.err" "Fortgesetzt"

# 3. Abbrüche mit kill -9 und Neustart; der erste Abbruch trifft den Lauf mit Pause.
round=1
last=0
while [ $round -le "$kills" ]; do
    sleep "$kill_after_s"
    if ! kill -0 $pid 2>/dev/null; then
        echo "Hinweis: Lauf $round war vor dem Abbruch fertig; Bereich vergrößern oder KILL_AFTER_S verkürzen"
        break
    fi
    before=$(edges "$test_db")
    # Jeder Lauf soll vor dem Abbruch gesichert haben, sonst prüft der Neustart nichts Neues.
    check "Lauf $round hat vor dem Abbruch gesichert" "$([ "$before" -gt "$last" ] && echo ja || echo nein)" "ja"
    last=$before
    kill -9 $pid
    wait $pid 2>/dev/null || true
    echo "3.$round kill -9 bei $before gesicherten Kanten, Neustart"
    round=$((round + 1))
    "$cli" "$@" --store "$test_db" > "$work/lauf$round.out" 2> "$work/lauf$round.err" &
    pid=$!
done
status=0
wait $pid || status=$?
check "Exitcode des letzten Laufs" "$status" "0"

echo "4. Vergleich mit dem Kontrolllauf"
check "gesicherte Kanten" "$(edges "$test_db")" "$(edges "$control_db")"
# Überlappungen: Ein Bereich beginnt vor dem Ende seines Vorgängers.
overlaps=$(sqlite3 "$test_db" "SELECT count(*) FROM (SELECT start_edge, lag(end_edge)
    OVER (PARTITION BY series_id ORDER BY start_edge) AS previous FROM ranges) WHERE start_edge <= previous")
check "Überlappungen" "$overlaps" "0"
gaps=$(sqlite3 "$test_db" "SELECT count(*) FROM (SELECT start_edge, lag(end_edge)
    OVER (PARTITION BY series_id ORDER BY start_edge) AS previous FROM ranges) WHERE start_edge > previous + 1")
check "Lücken" "$gaps" "0"
sqlite3 "$control_db" "SELECT a, b, c FROM findings ORDER BY a, b, c" > "$work/kontrolle.funde"
sqlite3 "$test_db" "SELECT a, b, c FROM findings ORDER BY a, b, c" > "$work/test.funde"
check "Funde" "$(wc -l < "$work/test.funde" | tr -d ' ')" "$(wc -l < "$work/kontrolle.funde" | tr -d ' ')"
if cmp -s "$work/kontrolle.funde" "$work/test.funde"; then
    echo "ok:     Funde identisch"
else
    echo "FEHLER: Funde unterscheiden sich (diff $work/kontrolle.funde $work/test.funde)"
    failed=1
fi
# Abgebrochene Läufe bleiben als `running` stehen und gelten beim Lesen als „unerwartet beendet“.
check "abgebrochene Läufe" "$(sqlite3 "$test_db" "SELECT count(*) FROM runs WHERE status = 'running'")" "$((round - 1))"
check "abgeschlossene Läufe" "$(sqlite3 "$test_db" "SELECT count(*) FROM runs WHERE status = 'finished'")" "1"

if [ $failed -eq 0 ]; then
    echo "Alle Prüfungen bestanden."
    rm -rf "$work"
else
    echo "Prüfungen fehlgeschlagen; Dateien bleiben in $work"
fi
exit $failed
