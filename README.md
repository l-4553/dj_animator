# DJ Animator

A native macOS visualizer for DJ sets. It listens to whatever the Mac is playing (Spotify, Rekordbox, anything), analyzes tempo, beats and vibe, and drives comic-style scenes that switch with the music.

## Run

```sh
make run      # release build → build/DJ Animator.app, then open it
make debug    # debug build, runs in the terminal with logs
make test     # analysis/director/live FX unit tests
scripts/make-icon.sh  # redraws the app icon (Resources/AppIcon.icns)
```

Requires macOS 15+. Building needs only the Command Line Tools. On first start macOS asks for **System Audio Recording** permission. If you missed the prompt, enable it under *System Settings → Privacy & Security → Screen & System Audio Recording*. The app is ad-hoc signed, so macOS may ask again after a rebuild. Set `SIGN_IDENTITY="Apple Development: …"` to keep the permission across rebuilds.

When the show changes to another scene, the scene's name appears at the top for four seconds (not while the curtain is closed).

Fire a lot of strobe or lightning hits in a row and the picture gets darker in between, so the flashes stand out more; it brightens again a few seconds after the last hit.

*Show → Fade the edges to black* (off by default) adds a short fade to solid black at all four edges of the picture, a little wider and rounder in the corners (like the rim of a fisheye lens but without the warp; the rest of the picture stays fully visible), and puts each act's own ornaments in the corners: rope and an anchor (Pirates), spider webs (Halloween), golden scrollwork (Märchen), seaweed and coral (Tiefsee), vines and toadstools (Sick Nature), snowdrifts (Ski) and neon mandalas with marigolds (Goa).

*Show → Dim to the beat* (off by default) makes the picture flash bright on every beat and get darker until the next one.

While DJ Animator runs, the Mac and its displays don't go to sleep (like `caffeinate -d`); normal sleep returns when you quit it.

Choose the source in the settings on the right, under *Audio* (for testing without music, start it with `DJANIMATOR_DEMO=1` for a built-in demo track):

- **System Audio:** the music this Mac is playing.
- **Microphone:** the music in the room, e.g. when another computer plays it. DJ Animator evens out the level by itself and uses the input picked under *System Settings → Sound → Input*. macOS asks for the Microphone permission the first time. Live FX don't work with it.


## Windows & keys

The keys below are named as on a German keyboard. DJ Animator uses the key *positions*, so they sit in the same place on any keyboard, and the soundboard labels each key with what your layout types on it (on a US keyboard, for example, `Ü Ö Ä # + <` are `[ ; ' \ ] \``, and `Y`/`Z` swap). The labels follow when you switch the input source.

The menus and settings are in English or German, following the system language (or the app's language under *System Settings → General → Language & Region → Applications*).

- **Control panel:** tempo (BPM, tap), vibe meters, output (display, fullscreen, *Output preview* and *Now playing* in the control window), audio source, show (drop blur, curtain), scene length, crew and soundboard folders (*Open Folder* / *Change Folder…*, the latter moves the whole content folder). Drop mode itself lives on the soundboard (DROP key, `⏎`, on the bottom row next to the Live FX switch).
  - `Tab`: tap tempo. A tapped tempo (and its beat) holds until the detected tempo changes for real (a different tempo for ~5 s; half/double-time mix-ups don't count). `÷2` / `×2` fix half-time or double-time detection.
  - `<`: off-beat on/off (also the *Off-beat* button next to `×2`). While on, every beat-driven light, glow and move hits halfway between the beats. On by default, remembered.
  - `1`–`7`: jump to a scene of the current act (most acts have five, Tiefsee has seven, Sick Nature seven). Turn off *Auto-switch* to hold a scene.
  - `F`: toggle fullscreen output.
  - `⌘,`: open the control panel (it's the settings page).
- **Scene length** slider: sets a fixed time (5–60 s) per scene when auto-switching. At 0, scenes follow the act.json rules. Drops still switch right away. Picking a scene by hand (also the one that's already on) restarts its timer, and a detected drop doesn't jump away from it before its time is up.
- **Soundboard** (left part of the control window, `⌘S` shows/hides it): the control window is separate from the output, so it can sit on a different screen than the fullscreen output. `⇧⌘S` brings it to the front as the active window (and shows it if hidden).
  - The dropdown next to the *Soundboard* title switches the act (**Pirates**, **Halloween**, **Märchen**, **Tiefsee**, **Sick Nature**, **Ski** or **Goa**). The curtain closes, the new act is set up behind it and the curtain opens again. Every act uses the same faces. Sounds lying directly in `soundboard/` are shared by every act; sounds in `soundboard/<Act>/` only show while that act is on, and they come first, so they get the keys when there are more sounds than keys. Shared pads show a small stack icon. DJ Animator never moves or copies sounds between these folders; if an act folder has a file with the same name as a shared one, only the act's copy shows.
  - **Even loudness:** every sound is leveled to the same loudness when it's loaded (quiet ones come up, loud ones go down, peaks are limited softly). The files themselves are untouched.
  - **Pictures by name:** some sounds get their own picture instead of a speech bubble, picked by the file name: *illuminati* (Illuminati pyramid with rays), *cannon* (cannon smoke and a cannonball), *horn* (sound waves from the bottom corners), *bruh* (everything goes gray), *cash/money* (raining banknotes and coins), *crickets* (night falls, a tumbleweed rolls by), *fbi/police* (red and blue lights, door kicks), *high scream* (white flash, everyone jumps), *scream* (shaking, red pulse), *jubel/cheer* (confetti), *jump* (everyone jumps), *laugh* (HAHA bubbles), *rewind* (◀◀ and tape lines), *siren* (the Ö siren while it plays), *surprise* (red ! above everyone), *sus* (spotlight on one person), *wow* (golden fireworks), *yay/yaaay* (balloons). Any other name keeps the bubbles, bursts and banners. Stopping a long sound removes its picture too.
  - Pads are laid out like a QWERTZ keyboard on `Q`–`P` and `A`–`L` (19 pads). Sounds beyond that are listed below. The bottom row `Y`–`M` holds the live FX (see below).
  - Silence at the start and end of a sound file is skipped (the file itself stays untouched), so a pad sounds the instant you hit it.
  - Each pad has a playback bar, and every key flashes when it's hit (mouse or keyboard). Hitting a short pad again layers another copy of the sound instead of restarting it, and the pad shows ×N. A sound longer than 3 s stops instead when its pad is hit while it plays.
  - There's a master volume, and `Esc` stops everything.
  - From any DJ Animator window, including the fullscreen output, use `⌥` plus the pad's key (see the *Sounds* menu). `⌘.` stops all sounds.
- **Bottom of the soundboard** (switch each on in Output; the faces and settings columns run the full height): on the left a small live preview of the output (it starts off on every launch: click the eye in its corner to start mirroring, and macOS asks for the Screen Recording permission the first time; click it to bring the output window to the front, also after it was closed), on the right what Spotify or Apple Music is playing (drag the divider above them to make both bigger or smaller, and the one between them to share the width): title, artist, time played and time left, the next track (Music only), and previous · play/pause · next (needs the Automation permission).
- **Output window:** goes on the second display when one is connected. Fullscreen is macOS's own: the output gets its own desktop (Space) and the menu bar hides. `F`, `⌘F`, the settings switch, the green title-bar button and `⌃⌘F` all do it; `Esc` returns it to a window.

## Show

- **Curtain title:** while the curtain is closed, the DJ's name hangs in front of it in big 3D comic letters. Once the curtain is fully shut, it floats in from the top, typing itself out, then drifts and turns slowly. When the curtain opens it falls out of the frame. Every time the curtain shuts completely, a new scene is set up behind it, so it opens on something new (unless auto-switching is off). Type it in the *Title* field next to the act dropdown (pre-filled with *DJ superkLASSE*); it goes on stage when you press Return or stop typing for 2 s, and then the keys play the soundboard again. The same name is billed on the stages in the scenes (the Goa booths and hilltop stage, the Schirmbar, the Halloween hall and hell gate, the pirate ship's sail, the tree-top DJ stump and the shell theatre) and changes there too as soon as the title does.
- **Scene changes:** in the Pirates act the old scenery slides out through the nearest edge and the new one slides in, while a wall of clouds and fog rolls across the screen, every piece with its own size, opacity and speed. In the Halloween act the picture dips through a dark color while the old scenery fades out and the new one fades in; on a drop the dip starts with a bright color flash.
- **Drops:** a detected drop switches drop mode on by itself, and it goes off again once the drop is over (at most 16 bars). `⏎` switches it by hand at any time; for 30 s after that, detected drops are ignored.
- **Beat:** every critter (horses, the forest troll, the devil, spiders, flyers, fires, ghosts…) has its own random accent on the beat: it speeds up for a moment, and fires, lights, lanterns and ghosts also light up. Ground spiders dash on every beat. Now and then a few of the crew jump on the beat for a couple of beats.
- **Keys:**
  - `⏎`: drop mode (the bass punch on every beat can come with a short zoom blur over the whole picture; *Motion blur on the drop* in the settings is off by default and best left off on laptops with less graphics power). While it's on, the DROP key shows a stopwatch in its top right corner (red after a minute).
  - `Ü`: everybody jumps (in a handstand, they jump on their hands).
  - `Ä`: a color flash that drops into darkness, with a few small black act silhouettes (skulls, ships, parrots… or bats, pumpkins, witches…) that show only inside the flash. Hold it to repeat on every beat. It's also on the soundboard (between `Ö` and `#`), held with the mouse.
  - `Ö`: a siren (visual only), switched on and off like drop mode. While it's on, the screen pulses red on every beat and goes dark in between, and a big see-through beacon stands on the bottom edge of the screen and spins (half a turn per beat), flaring brighter and more solid on each beat. It's also on the soundboard, between `L` and `Ä` like on a German keyboard; its key shows a stopwatch like the DROP key.
  - `#`: lightning.
  - `+`: fireworks.

## Live FX

Effects on the music itself, played like a DJ mixer's beat FX: each one is on **only while its key is held**. Switch them on with **LIVE FX** (on the soundboard's bottom row, or in the settings). They always start off.

| Key | Effect | While held | After release |
|---|---|---|---|
| `Y` | Echo | ½-beat ping-pong echo | repeats ring out |
| `X` | Reverb | big hall | tail rings out |
| `C` | Fade | fades to silence over 2 beats, and the curtain closes with it | fades back in over 2 beats while the curtain opens again |
| `V` | Pitch ↑ | glides up an octave over 1 beat | back to normal in 0.1 s |
| `B` | Pitch ↓ | glides down an octave over 1 beat | back to normal in 0.1 s |
| `N` | Filter | low-pass sweep down over 2 beats: highs disappear, the music gets muffled until only bass and kick are left | opens again in 0.2 s |
| `M` | Roll | repeats the last ¼ beat | back to live |

- Keys combine. `C` + `Y` together is the classic echo-out: the music fades, the echo keeps going.
- You can also hold the keys with the mouse.
- Beat lengths follow the detected BPM (tap tempo helps).
- **How it works:** while LIVE FX is on, a second process tap that is *muted while tapped* silences the original playback, and DJ Animator plays the music itself through the effects on the same output device. This adds a few ms of latency. Switching LIVE FX off, or quitting or crashing DJ Animator, gives the audio back to the original apps. The beat analysis always hears the untouched music.
- **System Audio only:** it needs the System Audio source. It doesn't work with the Demo Track or while the screen is locked (macOS stops audio capture then).
- **Self-test on real hardware:** run `scripts/fx-selftest.sh` after `make app`. It plays a quiet test tone, holds every effect, records what DJ Animator really outputs and prints PASS/FAIL.

## Content folder

Default `~/DJ Animator` (changeable with *Change Folder…* under Crew or Soundboard in the control panel):

```
~/DJ Animator/faces/   # drop PNG/JPG/HEIC faces here, even while a set is running (used by every act)
  hidden/        # faces clicked away in the face column
~/DJ Animator/acts/pirates/
  act.json      # scene rules (created on first run)
~/DJ Animator/acts/halloween/
  act.json
~/DJ Animator/soundboard/
  *.mp3 …       # shared by every act
  Pirates/      # mp3/wav/m4a/aif… one pad per file, picked up live (only in the Pirates act)
  Halloween/    # only in the Halloween act
```

The act folders are named after the act.

## Acts

- **Pirates:** island overview, island zoom, ship party and castle.
- **Halloween:** five scary scenes with dim lighting (dark screen edges, with torches, candles and lava lighting up their surroundings), fog, cobwebs, spiders, bats, ghosts, crows and jack-o'-lanterns.
  - **Castle hall:** fireplace, moonlit windows, swinging chandeliers.
  - **Magic forest:** trees with faces, glowing toadstools, will-o'-the-wisps, an owl, a bubbling cauldron.
  - **Graveyard:** full moon, crypt, tombstones; skeletons climb out of their graves and dance.
  - **Dungeon:** shackles, a rack, an iron maiden, cages swinging from the ceiling, each with a skeleton slumped inside. Skeletons (dancing ones too) sometimes wear crew faces instead of their skulls, like the other side characters.
  - **Hell:** a lava lake, the devil's gate, flames flaring on the beat. Every 16 bars the devil stomps in, raises his trident and laughs; flames burst from the ground and the crew runs.
  - The crew is dressed up evenly as vampires (long cape), witches, skeletons, knights, pirates, farm girls and farm boys. Each face keeps its costume.
  - Besides the usual gear they carry pistols, machetes, shovels and grave candles.
  - They interact: one sneaks up and scares another ("BOO!"), pistol shootouts, sword/machete duels, dancing in pairs, chases, piggyback rides, toasts, and in the forest and graveyard tree climbing and digging.
  - Witches on brooms and dragons fly past. Both wear crew faces when a face is free; a pirate may step off stage for a while to lend theirs.
- **Märchen:** five Grimm fairy tales, each built so you can guess it. No speech bubbles, just the sets, the characters and short comic sound words. The fairy-tale characters wear crew faces; a face changes behind a puff of magic smoke. The seven dwarfs may also wear faces of crew members who are on stage, and repeat faces when there are too few. The crew dresses as farm girls, farm boys, knights (princes) and witches.
  - **Hänsel und Gretel:** the candy-covered gingerbread house, the witch's oven, Hänsel in a cage poking out a bone ("KNÖCHELCHEN!"), a breadcrumb trail the doves peck up, dancing gingerbread men. The crew nibbles at the house ("KNUSPER!"). On the drop the witch shoots out of the oven and it rains candy.
  - **Rotkäppchen:** the whole tale as a loop. Red Riding Hood meets the wolf and picks flowers. The wolf runs ahead and peeks out of Grandmother's window in her nightcap. She arrives at the door, the wolf leans further out (big ears, eyes, hands, mouth…) and HAPPS! The fat wolf snores, a crew member plays the hunter (SCHNIPP SCHNAPP), stones go in, and the wolf runs off.
  - **Schneewittchen:** behind the seven mountains. The seven dwarfs march between their mine and their cottage ("HEIHO!", "GLÜCK AUF!"). The magic mirror comes alive now and then, Snow White lies in the glass coffin, apples fall from the tree and it snows. On the drop she coughs up the apple piece and sits up.
  - **Rapunzel:** the doorless tower at sunset. Rapunzel leans out and sings while the crew climbs her braid. On the drop the scissors cut the braid (it grows back). Rose hedges with thorns sit in front.
  - **Bremer Stadtmusikanten:** night in the forest, with the "BREMEN 3 KM" signpost and the city far away. Donkey, dog, cat and rooster stand stacked at the robbers' lit window. Their concert ("I-A! WAU WAU! MIAU! KIKERIKI!", KLIRR!) sends the robbers running.
  - Guests from other tales drop in at random: the frog king hopping after his golden ball, Rumpelstilzchen dancing round his fire and sinking into the ground, Frau Holle shaking her feather bed (snow), the Sterntaler (stars and coins rain), witches and dragons.
- **Tiefsee:** a silly cartoon town at the bottom of the sea, with its own places and people. Residents of six species in all kinds of clothes stroll, queue, eat, play and cheer in every scene; fish schools, an anglerfish and a giant squid swim past, and the Planktonbande, three tiny glowing creatures, raves on a huge boombox (everywhere but in the theatre). The crew dresses as divers, sailors, merfolk, lobsters and snorkelling tourists and knows eight extra moves: raise the roof, the wave (running through the whole crew), robot, worm, moonwalk, front crawl, noodle arms and conga lines. Scenes change behind a curtain of bubbles that rises from below.
- **Sick Nature:** a village of tree houses in a big friendly forest, in seven scenes: the village by day (houses on giant trees, a rope bridge, a rope ladder, someone whizzing down the zip line every few bars), the campfire clearing at night (lit windows, paper lanterns, fireflies, an owl), the waterfall lagoon (a swing, folk diving from the deck into the water, a rainbow on the drop) the rave deck in the treetops at sunset (a DJ in a hollow stump, swings to the beat), and three cartoon disasters: the forest fire (burning trees, firefighter folk hosing the flames to the beat, a water bomber on the drop), the flood (the valley under water up to the tree houses, folk drifting past in swim rings, a rubber duck and a whole floating house, the water surging on the drop) and the storm (a tornado whirling up planks, buckets, a cow and a few villagers, lightning on the beat). The tree folk on the decks, swings, zip line and in the DJ stump, and those strolling through, all wear crew faces; they may repeat faces, so every one of them shows a photo. The crew dresses as farm girls and boys.
- **Ski:** a ski day at Axamer Lizum from top to bottom, in four scenes: the Hoadl summit (2340 m) with the Hoadl-Haus and its sun terrace, the summit cross, the jagged Kalkkögel behind and the Olympia-Express funicular pulling in; the Olympic downhill of 1964 and 1976 with slalom gates, safety nets and fans along the run; the snowpark with a big kicker, a rail and three judges holding up their scores; and après-ski at the valley station with folk dancing on the Schirmbar counter under the glowing Kalkkögel. Skiers and snowboarders, all with crew faces, ride through and throw saltos, backflips, 360s and grabs off every bump.
- **Goa:** psytrance in Goa, in six scenes: a full moon party on Anjuna beach with a bamboo booth between speaker stacks and fire dancers swinging poi; the UV jungle with glowing string-art mandalas, painted tapestries and a parachute over the floor; the Anjuna flea market with spice, scarf and brass stalls, a chai cart and a cow strolling through; Chapora Fort at sunset with folk dancing on the battlements, fishing boats and a drum circle; the Hilltop stage in Vagator with a giant turning mandala and lasers; and sunrise on the beach. Everybody wears crew faces with tie-dye headbands, marigold wreaths, straw hats or crochet caps, and marigolds rain down on the drop. Between the scenes a psychedelic trip takes over: a turning fractal kaleidoscope bursts open from the middle with grinning mushrooms and glowing mandalas whirling in it, the scene changes behind it and it rushes out like a tunnel.
  - *Straße:* a teapot and a sunken grand piano as homes, snail taxis, a Ferris wheel. On a drop the teapot boils over and the piano plays itself.
  - *Wohnungen:* both homes from the inside, with a hammock, a gramophone and a trampoline. On a drop the parties spill into each other.
  - *U-Boot:* a stranded submarine turned burger bar, with a neon sign and a queue. On a drop it shakes loose.
  - *Burgerbar:* Oma Schwamm, a steaming chimney sponge, flips burgers, the octopus juggles, the pufferfish waiter grumbles. On a drop the toppings fly and the waiter blows up like a balloon.
  - *Quallen:* glowing jellyfish dance in formations.
  - *Geode:* Kalle the sea cucumber just wants to chill in a big stone while everyone dances around it. It swings open now and then, and on a drop.
  - *Theater:* a fish orchestra, a lobster conductor and a hopping audience, with pyro and bubble cannons on a drop.

- **Sounds:** the file name, without its extension, is the pad's title. When a pad plays:
  - The sky takes the pad's colour while the sound runs.
  - The title appears, picked at random each time, as a pirate's speech bubble, a comic burst ("POW!" style), or a banner towed across the sky by a parrot.
  - Comic bursts otherwise only appear on drops.
  - Some keywords in the title add effects: `dragon` makes a fire-breathing dragon fly past, and `cannon`, `boom`, `horn`, `bomb` or `explo` cause a flash and smoke puffs.
  - Soundboard audio doesn't feed the beat tracker, because DJ Animator's own output is excluded from the system tap.

- **Faces:** every image becomes one pirate within about a second; removing the file makes that pirate vanish.
  - Faces are expected to be cut out already (transparent background). They're used as-is, scaled to fit, with a thin ink outline around their shape.
  - The crew is always at least 6: generated pirates fill up until enough real faces exist.
  - Clicking a face in the face column (or its eye) hides it (moves it to `faces/hidden`); clicking it again brings it back. *Unhide all* at the bottom of the column brings every hidden face back.
- **act.json:** each scene has a `vibes` affinity (0–1 for `chill`, `build`, `drop`, `breakdown`), plus `minBars` and `maxBars`.
  - The director switches on `phraseBars` boundaries once a scene has run `minBars` and another scene fits the current vibe better. It forces a switch at `maxBars`.
  - On a detected drop it jumps straight to the best drop scene.
  - Edit the file, then press *Reload act.json*.

## How it works

| Layer | Where | What |
|---|---|---|
| Capture | `DJAnimatorCore/Audio/SystemAudioTap.swift` | Core Audio process tap on all system output (no BlackHole needed) |
| Live FX | `DJAnimatorCore/Audio/LiveFX.swift` | hold-to-play DSP (echo, Freeverb, fades, delay-line pitch shifter, SVF filter, roll) + output limiter |
| Analysis | `DJAnimatorCore/Analysis/` | vDSP FFT → bands, centroid, spectral flux → `BeatTracker` (autocorrelation comb + PLL beat clock) → `VibeClassifier` (bar-level state machine) |
| Events | `DJAnimatorCore/Engine/EventBus.swift` | `.beat`, `.bar`, `.kick`, `.drop`, `.vibeChanged`, `.soundboard(title)`, and `.lyricLine` for later |
| Director | `DJAnimatorCore/Engine/Director.swift` | picks the scene per act from `act.json` |
| Rendering | `DJ Animator/Engine/Stage.swift` | one persistent SpriteKit scene; act scenes are *sets* built from named elements |
| Pirates act | `DJ Animator/Acts/Pirates/` | island overview, beach close-up, ship party, castle |

**Seamless switching:** a scene claims elements by key (`"sun"`, `"sea"`, `"palm-0"`, `"ship-main"`, …).
- Elements the next scene also claims stay on screen and glide to their new spot.
- Elements it doesn't claim move out through the nearest edge and fade.
- New elements move in from an edge and fade in.
- Pirates always stay and jump to their new spots.
- The camera never moves; motion comes from waves, palms, ships and pirates.

All art is procedural: CoreGraphics drawings with thick ink outlines, rasterized once into textures (`DJ Animator/Art/ComicArt.swift`), plus SpriteKit shaders for water, the halftone sky and the drop burst.

### Adding a scene

Subclass `ActScene`. In `build()`, claim elements and set their target layout. Implement `place(_:index:total:)` for pirates and `tick` / `handle` for behavior. Register it in the act's `makeScene` (`PiratesAct`, `HalloweenAct`, `FairyAct`, `DeepSeaAct`) and add a rule to `act.json`. Halloween scenes subclass `HalloweenScene`, which handles the crew, the interactions and the spooky life.

## Debug

```sh
DJANIMATOR_DEMO=1 DJANIMATOR_SNAPSHOT_DIR=/tmp/snaps DJANIMATOR_CYCLE=1 DJANIMATOR_MIN_CREW=14 "./build/DJ Animator.app/Contents/MacOS/DJAnimator"
```

This saves a frame every 4 s, steps through all scenes (with a mid-transition frame) and raises the minimum crew size.

Other variables:

| Variable | Effect |
|---|---|
| `DJANIMATOR_SNAPSHOT_EVERY=sec` | sets the snapshot interval |
| `DJANIMATOR_SCENE=id` | pins a scene |
| `DJANIMATOR_ACT=id` | starts with an act (`pirates`, `halloween`, `maerchen`, `tiefsee`) |
| `DJANIMATOR_DEVIL=1` | sends the devil out every four bars in Hell |
| `DJANIMATOR_SOUNDS=1` | plays a random pad every 1.5 s (`=mute` does the same silently) |
| `DJANIMATOR_FPSLOG=1` | logs the frame rate every 2 s (average, worst frame, frames with the drop blur) |

## Roadmap

- **Soundboard:** global hotkeys that work while Rekordbox or Spotify is in front, MIDI pad controllers, and per-scene reactions to specific sounds.
- **Lyrics:** read the current Spotify track via AppleScript and get synced lyrics (e.g. LRCLIB), with ShazamKit as a fallback for other sources. Rekordbox sets need no lyrics. Lines are shown in an overlay layer on the stage via `VisEvent.lyricLine`.
- More acts: each act is a `VisualAct` with its own content folder and `act.json`.
