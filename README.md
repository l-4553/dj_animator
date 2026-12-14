# DJ Animator

**Comic scenes that dance to your DJ set.** DJ Animator is a macOS app for a second screen or a projector. It listens to the music, finds the tempo, the beat and the drops, and puts on a show to match: pirates partying on a ship, a full moon party in Goa, fairy tales, a deep-sea town and more. Put your friends' faces on the crew and they dance along.

![The pirate ship party, with the DJ's name on the sail](docs/images/scenes/pirates-shipParty.jpg)

![Some of the cast: pirates, a mermaid, a knight, a sea lion, Goa ravers, Hansel, the witch and the Bremen town musicians](docs/images/cast.png)

## What it does

- **Follows the music.** It listens to whatever the Mac plays (Spotify, Rekordbox, anything) or to the room through the microphone. It detects tempo, beats and drops, and the scenes switch with the energy of the set.
- **Seven acts, 38 scenes:** Pirates, Halloween, Märchen (Grimm's fairy tales), Tiefsee (a deep-sea town), Sick Nature (tree houses and cartoon disasters), Ski and Goa. Every character dances on the beat, and every scene has its own little stories and a big moment on the drop.
- **Your crew on stage.** Drop photos of your friends into a folder. Backgrounds are cut out automatically and the faces join the show as pirates, witches, ravers or fairy-tale characters.
- **Your name on the stages.** The DJ's name hangs in front of the curtain and is billed on the stages, booths and banners in the scenes.
- **A soundboard.** Every sound file becomes a pad on your keyboard. Playing one shows its name on stage, and sounds like *cannon*, *scream*, *money* or *crickets* get their own pictures.
- **Show effects on keys:** drop mode, everybody jumps, strobe, siren, lightning and fireworks.
- **Live FX on the music itself,** held like a DJ mixer's beat FX: echo, reverb, fade, pitch up and down, filter and roll, timed to the beat.
- **Made for a live show:** a fullscreen output on the second display, a control window with a live preview and what's playing, keys that sit in the same place on every keyboard layout, and English or German menus.

## The acts

| | | |
|---|---|---|
| ![Pirates: the castle](docs/images/scenes/pirates-castle.jpg) | ![Goa: full moon party at Anjuna](docs/images/scenes/goa-anjuna.jpg) | ![Goa: the Hilltop stage](docs/images/scenes/goa-hilltop.jpg) |
| ![Märchen: Hansel and Gretel](docs/images/scenes/maerchen-haensel.jpg) | ![Märchen: the Town Musicians of Bremen](docs/images/scenes/maerchen-bremen.jpg) | ![Pirates: the ship party](docs/images/scenes/pirates-shipParty.jpg) |

- **Pirates:** an island, a beach, a ship party and a castle in the woods. Scenes slide away behind rolling clouds.
- **Halloween:** a castle hall, a magic forest, a graveyard where skeletons climb out to dance, a dungeon and hell itself, where the devil stomps in every 16 bars.
- **Märchen:** Hansel and Gretel, Little Red Riding Hood, Snow White, Rapunzel and the Town Musicians of Bremen, each told as a little loop. Guests from other tales drop in.
- **Tiefsee:** a cartoon town at the bottom of the sea, with a submarine burger bar, a jellyfish disco and a shell theatre. Scenes change behind rising bubbles.
- **Sick Nature:** tree houses in a friendly forest, a rave deck in the treetops, and three cartoon disasters: fire, flood and storm.
- **Ski:** a ski day at Axamer Lizum, from the summit and the downhill run to the snowpark and après-ski.
- **Goa:** a full moon party on Anjuna beach, the UV jungle, the flea market, Chapora Fort, the Hilltop stage and sunrise. Scenes change through a psychedelic kaleidoscope.

## Keys

Every key works in every DJ Animator window, including the fullscreen output. The keys sit in the same place on every keyboard, and the soundboard shows what your layout types on them. Listed here as on a German keyboard:

| Key | What it does |
|---|---|
| `1`–`9` | jump to a scene (`0` turns automatic scene changes on or off) |
| `Q`–`L` | play the soundboard pads |
| `Y`–`M` (hold) | live FX: echo, reverb, fade, pitch ↑, pitch ↓, filter, roll |
| `⏎` | drop mode |
| `Ü` | everybody jumps |
| `Ä` (hold) | strobe on every beat |
| `Ö` | siren |
| `#` / `+` | lightning / fireworks |
| `Tab` | tap the tempo |
| `F` | fullscreen output |

## Your content

Everything you add lives in one folder, `~/DJ Animator` (you can move it in the settings):

```
~/DJ Animator/
  faces/          photos of your crew, used in every act
  soundboard/     sounds for every act
    Pirates/      sounds only for the Pirates act (one folder per act)
```

New faces and sounds show up while the show is running.

## Get it

There are no downloads yet. To build it yourself you need macOS 15 or later and the Xcode Command Line Tools:

```sh
make run      # builds build/DJ Animator.app and opens it
```

On first start macOS asks for permission to record system audio, which is how DJ Animator hears the music. The landing page in `docs/` is made from the app's own scenes with `scripts/export-web.sh`.
