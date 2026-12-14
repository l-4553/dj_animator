import DJAnimatorCore
import SpriteKit

/// Axamer Lizum, top to bottom: the Hoadl summit with the Hoadl-Haus and the Olympia-Express, the Olympic
/// downhill of 1964/1976, the snowpark and après-ski at the valley station under the glowing Kalkkögel.
/// Skiers and snowboarders (all with crew faces) throw saltos, backflips and 360s off every bump.
struct SkiAct: VisualAct {
    let id = "lizum"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Ski", phraseBars: 8, scenes: [
            .init(id: "hoadl", vibes: [.chill: 1, .build: 0.5, .breakdown: 0.4], minBars: 8, maxBars: 24),
            .init(id: "abfahrt", vibes: [.build: 1, .drop: 0.7], minBars: 8, maxBars: 24),
            .init(id: "snowpark", vibes: [.drop: 1, .build: 0.6], minBars: 8, maxBars: 24),
            .init(id: "apres", vibes: [.chill: 0.8, .drop: 0.8, .breakdown: 0.6], minBars: 8, maxBars: 32),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "hoadl": HoadlScene()
        case "abfahrt": DownhillScene()
        case "snowpark": SnowparkScene()
        case "apres": ApresScene()
        default: nil
        }
    }

    var transition: SceneTransition { .snow }

    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.skis(board: false, 0), ComicArt.skisSize), (ComicArt.skis(board: true, 1), ComicArt.skisSize), (ComicArt.snowflake(), ComicArt.snowflakeSize),
         (ComicArt.snowman(), ComicArt.skiSnowmanSize), (ComicArt.summitCross(), ComicArt.crossSize), (ComicArt.gate(red: true), ComicArt.skiGateSize)]
    }

    private static let wardrobe = Wardrobe(costumes: [.farmGirl, .farmBoy])

    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) {
        (Self.wardrobe.costume(for: profile.id), false)
    }
}
