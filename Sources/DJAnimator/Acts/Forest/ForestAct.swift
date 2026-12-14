import DJAnimatorCore
import SpriteKit

/// "Sick Nature": a village of tree houses in a big friendly forest. The tree folk on the decks, swings, zip
/// line and in the DJ stump all wear crew faces. Four sets: the village by day, the campfire clearing at night,
/// the waterfall lagoon and the rave deck up in the treetops. The crew dresses as farm girls and boys.
struct ForestAct: VisualAct {
    let id = "baumhaus"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Sick Nature", phraseBars: 8, scenes: [
            .init(id: "baumdorf", vibes: [.chill: 1, .build: 0.6, .breakdown: 0.3], minBars: 8, maxBars: 24),
            .init(id: "lichtung", vibes: [.breakdown: 1, .chill: 0.7, .build: 0.3], minBars: 8, maxBars: 24),
            .init(id: "wasserfall", vibes: [.build: 1, .chill: 0.5, .drop: 0.4], minBars: 8, maxBars: 24),
            .init(id: "baumkrone", vibes: [.drop: 1, .build: 0.5], minBars: 8, maxBars: 32),
            .init(id: "waldbrand", vibes: [.drop: 0.9, .build: 0.8], minBars: 8, maxBars: 24),
            .init(id: "flut", vibes: [.breakdown: 0.9, .chill: 0.6, .build: 0.4], minBars: 8, maxBars: 24),
            .init(id: "sturm", vibes: [.build: 1, .drop: 0.7], minBars: 8, maxBars: 24),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "baumdorf": TreeVillageScene()
        case "lichtung": CampfireScene()
        case "wasserfall": LagoonScene()
        case "baumkrone": CanopyScene()
        case "waldbrand": ForestFireScene()
        case "flut": FloodScene()
        case "sturm": StormScene()
        default: nil
        }
    }

    var transition: SceneTransition { .fade }

    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.treehouse(0), ComicArt.treehouseSize), (ComicArt.butterfly(0), ComicArt.butterflySize), (ComicArt.butterfly(1), ComicArt.butterflySize),
         (ComicArt.fallingLeaf(0), ComicArt.leafSize), (ComicArt.treeFolkHat(1), ComicArt.folkHatSize), (ComicArt.tree(0), ComicArt.treeSize)]
    }

    private static let wardrobe = Wardrobe(costumes: [.farmGirl, .farmBoy])

    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) {
        (Self.wardrobe.costume(for: profile.id), false)
    }
}
