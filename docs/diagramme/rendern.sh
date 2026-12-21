#!/bin/sh
# Rendert die Mermaid-Diagramme unter docs/diagramme/*/ mit gemeinsamer Legende
# und gemeinsamem Stil als SVG neben die .mmd-Datei.
#
# Aufruf: docs/diagramme/rendern.sh [-f] [-c] [Datei.mmd ...]
#   ohne Dateien  alle Diagramme
#   -f            auch aktuelle Diagramme neu rendern
#   -c            nur prüfen: meldet fehlende oder veraltete SVGs, Exit 1 bei Befund
#
# Jede SVG endet mit einem Kommentar, der den Hash ihrer Eingaben trägt (Diagramm,
# Legende, Konfiguration, Stil). Daran erkennt das Skript veraltete Dateien
# unabhängig von Dateizeiten, also auch nach einem git checkout.
set -eu

caller=$(pwd)
cd "$(dirname "$0")"

force=0
check=0
while getopts fc opt; do
    case $opt in
        f) force=1 ;;
        c) check=1 ;;
        *) echo "Aufruf: $0 [-f] [-c] [Datei.mmd ...]" >&2; exit 2 ;;
    esac
done
shift $((OPTIND - 1))

# Dateiangaben beziehen sich auf das Aufrufverzeichnis.
files=""
for arg in "$@"; do
    case $arg in
        /*) files="$files $arg" ;;
        *) files="$files $caller/$arg" ;;
    esac
done
[ -n "$files" ] || files=$(ls */*.mmd)

# Hash aus Diagramm und gemeinsamen Eingaben.
stamp() {
    cat "$1" legend.mmd mermaid.json mermaid.css | shasum -a 256 | cut -d' ' -f1
}

# Die SVG existiert und trägt den Hash der aktuellen Eingaben.
current() {
    svg=${1%.mmd}.svg
    [ -f "$svg" ] && tail -c 200 "$svg" | grep -q "eingaben: $(stamp "$1")"
}

render() {
    tmp=${1%.mmd}.tmp.svg
    {
        cat "$1"
        printf '\n'
        cat legend.mmd
    } | mmdc -q -c mermaid.json -C mermaid.css -i - -o "$tmp"
    printf '\n<!-- eingaben: %s -->\n' "$(stamp "$1")" >> "$tmp"
    mv "$tmp" "${1%.mmd}.svg"
    echo "gerendert: ${1%.mmd}.svg"
}

stale=""
for file in $files; do
    if [ "$force" -eq 1 ] || ! current "$file"; then
        stale="$stale $file"
    fi
done

if [ "$check" -eq 1 ]; then
    [ -z "$stale" ] && { echo "Alle SVGs sind aktuell."; exit 0; }
    for file in $stale; do echo "veraltet oder fehlend: ${file%.mmd}.svg" >&2; done
    exit 1
fi

[ -n "$stale" ] || { echo "Alle SVGs sind aktuell."; exit 0; }

command -v mmdc >/dev/null 2>&1 || {
    echo "mmdc fehlt (Mermaid CLI): npm install -g @mermaid-js/mermaid-cli" >&2
    exit 1
}

# Jeder mmdc-Aufruf startet einen eigenen Browser; parallel ist deutlich schneller.
pids=""
for file in $stale; do
    render "$file" &
    pids="$pids $!"
done
failed=0
for pid in $pids; do
    wait "$pid" || failed=1
done
exit $failed
