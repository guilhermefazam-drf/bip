#!/bin/bash
# Renders the island in several configurations into docs/images/ for the README.
# Uses the app's snapshot mode (DR_ISLAND_SNAPSHOT): no screen-recording permission needed.
# DR_ISLAND_DEMO=1 fills every card with made-up data (DemoData.swift), so no real PR, task or name ends up in the images.
# Usage: scripts/screenshots.sh [--no-build]   (APP_OVERRIDE=<path.app> builds and renders there, leaving BIP.app alone)
set -euo pipefail
cd "$(dirname "$0")/.."

[[ "${1:-}" == "--no-build" ]] || scripts/bundle.sh release
OUT="$PWD/docs/images"
mkdir -p "$OUT"
BIN="${APP_OVERRIDE:-BIP.app}/Contents/MacOS/DrIsland"

# No music colours around the closed island: in a still they read as a glitch.
BASE_ARGS=(-musicAurora NO -musicIndicator NO)
APP_ARGS=("${BASE_ARGS[@]}")

# shot <name> <seconds the render takes> [VAR=value ...]
shot() {
    local name="$1" wait="$2"; shift 2
    echo "→ $name"
    rm -f "$OUT/$name.png"
    # Clássico (the default theme) unless the shot says otherwise, whatever this Mac has saved.
    env DR_ISLAND_THEME=classico DR_ISLAND_NO_SPLASH=1 DR_ISLAND_SNAPSHOT="$OUT/$name.png" DR_ISLAND_DEMO=1 "$@" "$BIN" "${APP_ARGS[@]}" >/dev/null 2>&1 &
    local pid=$!
    # Until the render is there, at most <wait> seconds more than usual: a busy Mac launches the app late.
    local ticks=$(( (wait + 15) * 2 ))
    while (( ticks-- > 0 )) && [[ ! -s "$OUT/$name.png" ]]; do sleep 0.5; done
    sleep 1  # let the file, and the menu bar one written at 8 s, finish
    [[ "$name" == island-layers ]] && sleep 6
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    [[ -f "$OUT/$name.png" ]] || { echo "  falhou: $name" >&2; return 1; }
}

shot island-layers       10 DR_ISLAND_STYLE=camadas DR_ISLAND_THEME=neutro DR_ISLAND_COLUMNS=3
shot island-bento         8 DR_ISLAND_STYLE=bento DR_ISLAND_THEME=neutro
shot island-compact       8 DR_ISLAND_STYLE=camadas DR_ISLAND_DENSITY=compact DR_ISLAND_COLUMNS=2
# Alerts in the mini island: the same tests as Definições → Avisos («Testar avisos»/«Testar confetti») and
# Definições → Claude.
for kind in ciFailed ciPassed approved reviewApproved changesRequested conflicts reviewRequested newComment claudeSession; do
    shot "alert-$kind" 7 DR_ISLAND_COLLAPSED=1 DR_ISLAND_PEEK="$kind"
done
shot management             26 DR_ISLAND_PAGE=management DR_ISLAND_FAKE_MANAGEMENT=1 DR_ISLAND_COLUMNS=3
# Off-centre, as on a screen without a notch: the bar at the top right, and the strip open from the bottom.
shot bar-top                8 DR_ISLAND_COLLAPSED=1 DR_ISLAND_PLACEMENT=top:0.85
shot strip-bottom           8 DR_ISLAND_PLACEMENT=bottom:0.5

# GIFs for the README, from stills of the same panel. The presentation at the top (demo.gif) is drawn and animated by
# scripts/tools/make-promo.swift; the two smaller ones only join stills (make-gif.swift).
FRAMES="$(mktemp -d)"
trap 'rm -rf "$FRAMES"' EXIT
gif_frame() {
    local name="$1"; shift
    OUT="$FRAMES" shot "$name" 5 DR_ISLAND_SNAPSHOT_DELAY=1 DR_ISLAND_STYLE=camadas "$@"
}
make_gif() { xcrun swift scripts/tools/make-gif.swift "$OUT/$1.gif" "${@:2}"; }

gif_frame closed DR_ISLAND_COLLAPSED=1
for kind in ciFailed reviewRequested approved; do
    gif_frame "$kind" DR_ISLAND_COLLAPSED=1 DR_ISLAND_PEEK="$kind"
done
# Only the cards the presentation shows, so the two columns fit on screen.
APP_ARGS+=(-showContainers NO -showMemory NO -showSessions NO -showTimeline NO)
gif_frame open DR_ISLAND_COLUMNS=2
APP_ARGS=("${BASE_ARGS[@]}")
OUT="$FRAMES" shot management 26 DR_ISLAND_PAGE=management DR_ISLAND_FAKE_MANAGEMENT=1
# The startup assistant: its welcome and its «O que mostrar» step.
# A click in another app while it renders folds the assistant into the mini island: render again until it is whole.
assistant_frame() {
    local name="$1" step="$2" try height
    for try in {1..15}; do
        gif_frame "$name" DR_ISLAND_ONBOARDING="$step" DR_ISLAND_SNAPSHOT_DELAY=0.3
        cp "$FRAMES/$name.png" "$FRAMES/check.png"
        xcrun swift scripts/tools/crop-transparent.swift "$FRAMES/check.png"
        height=$(sips -g pixelHeight "$FRAMES/check.png" | awk '/pixelHeight/{print $2}')
        rm "$FRAMES/check.png"
        (( height > 600 )) && return 0
    done
    echo "  o assistente ficou sempre minimizado: não cliques noutra app durante a captura" >&2
    return 1
}
# Dragged to an edge, as in the «Leva-a para onde quiseres» scene.
gif_frame right-closed DR_ISLAND_PLACEMENT=right:0.5 DR_ISLAND_COLLAPSED=1
gif_frame right-open DR_ISLAND_PLACEMENT=right:0.5
gif_frame bottom-open DR_ISLAND_PLACEMENT=bottom:0.5
assistant_frame assistant-welcome 0
assistant_frame assistant-cards 3
rm -f "$FRAMES"/*.menubar.png

xcrun swift scripts/tools/make-promo.swift "$FRAMES" "$OUT/demo.gif"
alerts=()
for kind in ciFailed reviewRequested approved; do
    alerts+=("$FRAMES/closed.png:0.8" "$FRAMES/$kind.png:2.2")
done
make_gif demo-alerts 800 "${alerts[@]}"
make_gif demo-management 1000 "$FRAMES/open.png:2.5" "$FRAMES/management.png:3.5"

# The menu bar button is written next to the first render.
mv -f "$OUT/island-layers.png.menubar.png" "$OUT/menu-bar.png" 2>/dev/null || true
rm -f "$OUT"/*.png.menubar.png

# The panel covers the whole screen: keep only the island.
xcrun swift scripts/tools/crop-transparent.swift "$OUT"/*.png
# Retina renders are twice the size a README needs.
for f in "$OUT"/*.png; do
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    (( w > 1400 )) && sips --resampleWidth 1400 "$f" >/dev/null
done
echo "Imagens em $OUT/"
