#!/bin/sh
# Rendert die Mermaid-Diagramme unter docs/diagramme/*/ mit gemeinsamer Legende
# und gemeinsamem Stil als SVG neben die .mmd-Datei.
#
# Aufruf: docs/diagramme/rendern.sh [-f] [-c] [Datei.mmd ...]
#   ohne Dateien  alle Diagramme
#   -f            auch aktuelle Diagramme neu rendern
#   -c            nur prüfen: meldet veraltete SVGs und Knoten ohne Rolle, Exit 1 bei Befund
#
# Jedes Diagramm weist seinen Knoten Rollen zu (class A,B math). Die Legende entsteht
# je Diagramm aus legend.mmd und enthält nur die genutzten Rollen. Rauten ohne Rolle
# gelten als Entscheidung. Knoten ohne Rolle meldet das Skript.
#
# Jede SVG folgt der Systemdarstellung (hell oder dunkel) mit eigenem Dunkelmodus.
#
# Jede SVG endet mit einem Kommentar, der den Hash ihrer Eingaben trägt (Diagramm,
# Legende, Konfiguration, Stil, Skript). Daran erkennt das Skript veraltete Dateien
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
    cat "$1" legend.mmd mermaid.json mermaid.css rendern.sh | shasum -a 256 | cut -d' ' -f1
}

# Die SVG existiert und trägt den Hash der aktuellen Eingaben.
current() {
    svg=${1%.mmd}.svg
    [ -f "$svg" ] && tail -c 200 "$svg" | grep -q "eingaben: $(stamp "$1")"
}

# Diagrammtext ohne Kommentare, Beschriftungen und Steuerzeilen.
shapes() {
    sed -e 's/%%.*//' -e 's/"[^"]*"//g' -e 's/|[^|]*|//g' "$1" |
        grep -vE '^[[:space:]]*(subgraph|class|classDef|flowchart|direction|end)([[:space:]]|$)' || true
}

# Rollen, die das Diagramm nutzt; Rauten ohne Rolle zählen als Entscheidung.
roles() {
    {
        grep -E '^[[:space:]]*class ' "$1" | awk '{print $3}'
        grep -oE ':::[a-z]+' "$1" | cut -c4-
        shapes "$1" | grep -qE '[A-Za-z0-9_][{]' && echo decision
    } | sort -u
}

# Knoten mit eckiger oder runder Form, aber ohne Rolle.
unroled() {
    assigned=$({
        grep -E '^[[:space:]]*class ' "$1" | awk '{print $2}' | tr ',' '\n'
        grep -oE '[A-Za-z0-9_]+:::' "$1" | tr -d ':'
    } | sort -u)
    for id in $(shapes "$1" | grep -oE '[A-Za-z_][A-Za-z0-9_]*[[(]' | tr -d '[(' | sort -u); do
        echo "$assigned" | grep -qx "$id" || echo "$id"
    done
}

# Legende nur mit den genutzten Rollen, je Zeile vier Einträge.
legend() {
    pattern=$(roles "$1" | paste -sd '|' -)
    [ -n "$pattern" ] || return 0
    entries=$(grep -E ":::($pattern)\$" legend.mmd)
    printf '    subgraph Legend["Legende"]\n        direction LR\n'
    echo "$entries" | sed 's/^/        /'
    echo "$entries" | sed -E 's/^([A-Za-z0-9_]+).*/\1/' |
        awk '{ ids[NR] = $0 } END { for (i = 1; i <= NR; i += 4) {
            line = ids[i]; for (j = i + 1; j < i + 4 && j <= NR; j++) line = line " ~~~ " ids[j]
            print "        " line } }'
    printf '    end\n'
}

render() {
    tmp=${1%.mmd}.tmp.svg
    {
        cat "$1"
        printf '\n'
        legend "$1"
    } | mmdc -q -c mermaid.json -C mermaid.css -i - -o "$tmp"
    # Eigener Dunkelmodus nach Systemdarstellung: Mermaid stellt Regeln aus mermaid.css
    # die Diagramm-ID voran und erreicht das Wurzelelement nicht. Die ganze SVG samt
    # weißem Hintergrund wird invertiert und im Farbton zurückgedreht, damit die
    # Rollenfarben erkennbar bleiben; Safari filtert nur das Wurzelelement, keine <g>.
    # Mit color-scheme dunkeln Browser wie Safari nicht zusätzlich nach eigener Heuristik ab.
    sed -i '' 's|</svg>$|<style>:root{color-scheme:light dark}@media (prefers-color-scheme:dark){:root{filter:invert(.9) hue-rotate(180deg)}}</style></svg>|' "$tmp"
    grep -q 'prefers-color-scheme:dark' "$tmp" || { echo "Dunkelmodus fehlt: $tmp" >&2; exit 1; }
    printf '\n<!-- eingaben: %s -->\n' "$(stamp "$1")" >> "$tmp"
    mv "$tmp" "${1%.mmd}.svg"
    echo "gerendert: ${1%.mmd}.svg"
}

missing=0
for file in $files; do
    for id in $(unroled "$file"); do
        echo "ohne Rolle: $file $id" >&2
        missing=1
    done
done

stale=""
for file in $files; do
    if [ "$force" -eq 1 ] || ! current "$file"; then
        stale="$stale $file"
    fi
done

if [ "$check" -eq 1 ]; then
    for file in $stale; do echo "veraltet oder fehlend: ${file%.mmd}.svg" >&2; done
    [ -z "$stale" ] && [ "$missing" -eq 0 ] && { echo "Alle SVGs sind aktuell."; exit 0; }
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
