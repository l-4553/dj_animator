#!/usr/bin/env bash
# Exports the README's cast from the app itself: every character of a few scenes as a sprite in
# docs/images/characters/, and a lineup of some of them in docs/images/cast.png. Runs a hidden debug instance per
# scene with an empty content folder, so only generated crew appear (no photos from your faces folder).
# (The landing page's videos and dancers come from scripts/record-web.sh.)
# Needs an unlocked screen. Run: scripts/export-web.sh
set -euo pipefail
cd "$(dirname "$0")/.."

# act scene  (see the acts' defaultManifest for the ids)
SCENES=(
    "pirates shipParty"
    "pirates castle"
    "goa anjuna"
    "goa hilltop"
    "maerchen haensel"
    "maerchen bremen"
)

swift build --product DJAnimator
BIN="$(swift build --show-bin-path)/DJAnimator"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/content"
rm -rf docs/images/characters
mkdir -p docs/images/characters

for entry in "${SCENES[@]}"; do
    read -r act scene <<<"$entry"
    out="$TMP/$act-$scene"
    DJANIMATOR_BACKGROUND=1 DJANIMATOR_OUTPUT_SCREEN=0 DJANIMATOR_DEMO=1 DJANIMATOR_MIN_CREW=10 \
        DJANIMATOR_CONTENT="$TMP/content" DJANIMATOR_ACT="$act" DJANIMATOR_SCENE="$scene" DJANIMATOR_EXPORT="$out" \
        "$BIN" >/dev/null 2>&1 &
    pid=$!
    for _ in $(seq 1 45); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
    kill "$pid" 2>/dev/null || true
    if [ ! -f "$out/scene.json" ]; then echo "No export for $act $scene (screen locked?)"; exit 1; fi
    # Every character as a sprite.
    for f in "$out"/char-*.png; do
        case "$f" in *char-campfire-*) continue ;; esac # props, not characters
        [ -e "$f" ] && cp "$f" "docs/images/characters/$act-$scene-$(basename "$f" | sed 's/^char-//')"
    done
    for f in "$out"/crew-*.png; do
        python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print([c for c in d['crew'] if c['src']==sys.argv[2]][0]['flip'])" "$out/scene.json" "$(basename "$f")" | grep -q True \
            && sips -f horizontal "$f" --out "docs/images/characters/$act-$scene-$(basename "$f")" >/dev/null \
            || cp "$f" "docs/images/characters/$act-$scene-$(basename "$f")"
    done
    echo "Exported $act $scene"
done

# The README's cast: a few of every act's crew and characters in a row.
C=docs/images/characters
swift scripts/cast-lineup.swift docs/images/cast.png \
    $C/pirates-shipParty-crew-0.png $C/pirates-shipParty-mermaid-0.png $C/pirates-castle-knight-0.png \
    $C/pirates-shipParty-crew-4.png $C/pirates-shipParty-sealion-0.png $C/goa-anjuna-crew-1.png \
    $C/goa-anjuna-treefolk-4.png $C/goa-hilltop-crew-3.png $C/maerchen-haensel-hansel-0.png \
    $C/maerchen-haensel-witch-0.png $C/maerchen-bremen-bremen-0.png $C/maerchen-bremen-crew-2.png \
    $C/pirates-shipParty-crew-7.png
echo "Wrote docs/images/characters and docs/images/cast.png"
