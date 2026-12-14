import DJAnimatorCore
import SpriteKit

/// A silly cartoon town at the bottom of the sea, with its own places and people: the home street (a teapot
/// and a sunken grand piano to live in), both homes from the inside, a stranded submarine that serves burgers
/// (outside and inside), the jellyfish meadow, a geode with a lodger and the shell theatre. The crew dresses as divers, sailors,
/// merfolk, lobsters and snorkelling tourists, and knows eight extra dance moves (`PirateNode.Move.sea`).
struct DeepSeaAct: VisualAct {
    let id = "tiefsee"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Tiefsee", phraseBars: 8, scenes: [
            .init(id: "strasse", vibes: [.chill: 1, .build: 0.5, .breakdown: 0.3], minBars: 8, maxBars: 24),
            .init(id: "wohnungen", vibes: [.build: 0.9, .chill: 0.6, .drop: 0.4], minBars: 8, maxBars: 24),
            .init(id: "uboot", vibes: [.build: 1, .chill: 0.5, .breakdown: 0.3], minBars: 8, maxBars: 24),
            .init(id: "burgerbar", vibes: [.drop: 0.8, .build: 0.8, .chill: 0.3], minBars: 8, maxBars: 24),
            .init(id: "quallen", vibes: [.breakdown: 1, .chill: 0.7, .drop: 0.3], minBars: 8, maxBars: 24),
            .init(id: "geode", vibes: [.chill: 1, .breakdown: 0.7, .build: 0.4], minBars: 8, maxBars: 24),
            .init(id: "theater", vibes: [.drop: 1, .build: 0.4], minBars: 8, maxBars: 32),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "strasse": SeaStreetScene()
        case "wohnungen": SeaHomesScene()
        case "uboot": SubmarineScene()
        case "burgerbar": BurgerBarScene()
        case "quallen": JellyMeadowScene()
        case "geode": GeodeScene()
        case "theater": ShellTheatreScene()
        default: nil
        }
    }

    var transition: SceneTransition { .bubbles }

    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.jellyBell(0, shades: false), ComicArt.jellySize), (ComicArt.teapotHouse(), ComicArt.teapotSize), (ComicArt.hermit(true), ComicArt.hermitSize),
         (ComicArt.snailTaxi(), ComicArt.snailSize), (ComicArt.puffer(true), ComicArt.pufferSize), (ComicArt.burger(), ComicArt.burgerSize),
         (ComicArt.angler(false), ComicArt.anglerSize), (ComicArt.giantSquid(0), ComicArt.squidSize)]
    }

    private static let wardrobe = Wardrobe(costumes: [.diver, .sailor, .merfolk, .lobster, .snorkel])

    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) {
        (Self.wardrobe.costume(for: profile.id), false)
    }
}
