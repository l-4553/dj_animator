#!/usr/bin/env bash
# Records the landing page's media (docs/media/) from the app itself, with generated crew only (an empty content
# folder, so no photos from your faces folder):
# - scene-<act>.mp4 / .jpg: a 4-bar loop of one scene per act (the scene picker), and drop.mp4 / .jpg: a drop,
# - dancer-<move>.webp: single crew members locked into one dance move, cut out (animated WebP with alpha).
# Each run is a hidden debug instance that renders the show offscreen, frame by frame in real time (see
# Sources/DJAnimator/Recorder.swift). Needs an unlocked screen, ffmpeg, img2webp and ImageMagick. Run: scripts/record-web.sh [only]
# (`only` limits it to names containing that text, e.g. `scene-goa` or `dancer`).
set -euo pipefail
cd "$(dirname "$0")/.."
ONLY="${1:-}"

swift build --product DJAnimator
BIN="$(swift build --show-bin-path)/DJAnimator"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/content" docs/media

# record <name> <act> <scene> [VAR=value …]
record() {
    local name=$1 act=$2 scene=$3; shift 3
    local out="$TMP/$name"
    env DJANIMATOR_BACKGROUND=1 DJANIMATOR_OUTPUT_SCREEN=0 DJANIMATOR_DEMO=1 DJANIMATOR_MIN_CREW=10 \
        DJANIMATOR_CONTENT="$TMP/content" DJANIMATOR_ACT="$act" DJANIMATOR_SCENE="$scene" DJANIMATOR_RECORD="$out" \
        DJANIMATOR_RECORD_AFTER=24 "$@" "$BIN" >/dev/null 2>&1 &
    local pid=$!
    for _ in $(seq 1 240); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
    kill "$pid" 2>/dev/null || true
    if [ ! -f "$out/info.json" ]; then echo "No recording for $name (screen locked?)"; exit 1; fi
}

# scene <name> <act> <scene> [VAR=value …]: the whole frame as a looping video and its first frame as a poster.
scene() {
    local name=$1
    [[ "$name" == *"$ONLY"* ]] || return 0
    record "$@" DJANIMATOR_RECORD_DANCERS=0
    ffmpeg -loglevel error -y -f rawvideo -pix_fmt bgra -s 1920x1080 -framerate 30 -i "$TMP/$name/scene.raw" \
        -vf "scale=1280:-2:flags=lanczos" -c:v libx264 -preset slow -crf 26 -pix_fmt yuv420p -movflags +faststart -an \
        "docs/media/$name.mp4"
    ffmpeg -loglevel error -y -i "docs/media/$name.mp4" -frames:v 1 -q:v 4 "docs/media/$name.jpg"
    rm -f "$TMP/$name/scene.raw"
    echo "Recorded $name ($(du -h "docs/media/$name.mp4" | cut -f1), $(cat "$TMP/$name/info.json"))"
}

# dancers <act> <scene> <move,move…>: each move on its own crew member, two bars, trimmed to the moves' reach.
dancers() {
    local act=$1 scene=$2 moves=$3
    [[ "dancer-$moves" == *"$ONLY"* || "$moves" == *"$ONLY"* ]] || return 0
    local name="dancers-$act"
    record "$name" "$act" "$scene" DJANIMATOR_RECORD_SCENE=0 DJANIMATOR_RECORD_MOVES="$moves" \
        DJANIMATOR_RECORD_BEATS=8 DJANIMATOR_RECORD_ZOOM=4
    local k=0
    IFS=, read -r -a list <<<"$moves"
    for move in "${list[@]}"; do
        local dir="$TMP/$name/dancer-$k"
        k=$((k + 1))
        [ -d "$dir" ] || { echo "No dancer for $move in $act"; continue; }
        # One crop for every frame (the union of where the dancer reaches), so the figure doesn't jump.
        local box
        box=$(magick "$dir"/*.png -background none -layers merge -trim -format '%wx%h%O' info:)
        mkdir -p "$dir/trim"
        magick mogrify -path "$dir/trim" -crop "$box" +repage -resize x300 "$dir"/*.png
        img2webp -loop 0 -lossy -q 60 -m 6 -d 33 "$dir"/trim/*.png -o "docs/media/dancer-$move.webp" >/dev/null 2>&1
        echo "Recorded dancer-$move ($(du -h "docs/media/dancer-$move.webp" | cut -f1))"
    done
}

scene scene-pirates pirates shipParty
scene scene-halloween halloween graveyard
scene scene-maerchen maerchen haensel
scene scene-tiefsee tiefsee quallen
scene scene-baumhaus baumhaus baumkrone
scene scene-lizum lizum apres
scene scene-goa goa anjuna
# The demo track drops at bar 32 (about a minute in): recorded on the drop, as the app detects it.
scene drop pirates castle DJANIMATOR_RECORD_AFTER=70

dancers pirates shipParty moonwalk,salto
dancers halloween graveyard headbang,handstand
dancers tiefsee strasse robot,worm
dancers maerchen haensel hiphop,twist
echo "Wrote docs/media"
