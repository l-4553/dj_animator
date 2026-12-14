import DJAnimatorCore
import SpriteKit

/// Goa: full moon on Anjuna beach, the UV jungle, the Anjuna flea market, Chapora Fort at sunset, Hilltop in
/// Vagator and sunrise on the beach. Everybody (crew faces on all of them) in tie-dye and marigolds.
struct GoaAct: VisualAct {
    let id = "goa"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Goa", phraseBars: 8, scenes: [
            .init(id: "anjuna", vibes: [.build: 1, .drop: 0.8, .chill: 0.5], minBars: 8, maxBars: 24),
            .init(id: "uv", vibes: [.drop: 1, .build: 0.7], minBars: 8, maxBars: 24),
            .init(id: "flohmarkt", vibes: [.chill: 1, .breakdown: 0.6], minBars: 8, maxBars: 24),
            .init(id: "chapora", vibes: [.chill: 0.9, .breakdown: 0.8, .build: 0.4], minBars: 8, maxBars: 24),
            .init(id: "hilltop", vibes: [.drop: 1, .build: 0.8], minBars: 8, maxBars: 24),
            .init(id: "sonnenaufgang", vibes: [.breakdown: 1, .chill: 0.8], minBars: 8, maxBars: 32),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "anjuna": FullMoonScene()
        case "uv": UVJungleScene()
        case "flohmarkt": FleaMarketScene()
        case "chapora": ChaporaScene()
        case "hilltop": HilltopScene()
        case "sonnenaufgang": SunriseScene()
        default: nil
        }
    }

    var transition: SceneTransition { .psy }

    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.goaMandala(0), CGSize(width: 160, height: 160)), (ComicArt.goaMandala(2), CGSize(width: 160, height: 160)), (ComicArt.goaMarigold(0), ComicArt.goaMarigoldSize),
         (ComicArt.goaMarigold(1), ComicArt.goaMarigoldSize), (ComicArt.goaDjembe(0), ComicArt.goaDjembeSize), (ComicArt.goaBoatIcon(), ComicArt.goaBoatSize)]
    }

    private static let wardrobe = Wardrobe(costumes: [.farmGirl, .farmBoy])

    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) {
        (Self.wardrobe.costume(for: profile.id), false)
    }
}

private extension ComicArt {
    static func goaBoatIcon() -> SKTexture { goaFishingBoat(0) }
}
