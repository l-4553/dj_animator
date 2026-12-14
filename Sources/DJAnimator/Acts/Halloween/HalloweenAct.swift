import DJAnimatorCore
import SpriteKit

/// Halloween night: a haunted castle hall, a magic forest, a graveyard, the dungeon and hell itself.
/// The crew dresses up (vampires, witches, skeletons, knights, pirates, farm girls and boys, spread evenly)
/// and carries pistols, machetes, shovels and grave candles besides the usual gear.
struct HalloweenAct: VisualAct {
    let id = "halloween"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Halloween", phraseBars: 8, scenes: [
            .init(id: "hall", vibes: [.chill: 1, .build: 0.4, .breakdown: 0.5], minBars: 8, maxBars: 24),
            .init(id: "forest", vibes: [.breakdown: 1, .chill: 0.8, .build: 0.3], minBars: 8, maxBars: 24),
            .init(id: "graveyard", vibes: [.build: 1, .drop: 0.5, .chill: 0.3], minBars: 8, maxBars: 24),
            .init(id: "dungeon", vibes: [.build: 0.7, .drop: 0.7, .breakdown: 0.3], minBars: 8, maxBars: 24),
            .init(id: "hell", vibes: [.drop: 1, .build: 0.3], minBars: 8, maxBars: 32),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "hall": CastleHallScene()
        case "forest": MagicForestScene()
        case "graveyard": GraveyardScene()
        case "dungeon": DungeonScene()
        case "hell": HellScene()
        default: nil
        }
    }

    var transition: SceneTransition { .fade }
    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.bat(frame: 0), ComicArt.batSize), (ComicArt.pumpkin(0), ComicArt.pumpkinSize), (ComicArt.skull(), ComicArt.skullSize),
         (ComicArt.spider(frame: 0), ComicArt.spiderSize), (ComicArt.witchRider(0), ComicArt.witchRiderSize),
         (ComicArt.ghost(frame: 0), ComicArt.ghostSize), (ComicArt.crow(frame: 0), ComicArt.crowSize), (ComicArt.cauldron(), ComicArt.cauldronSize)]
    }

    /// A huge ghost, witch or dragon sweeping past right in front of the screen while the sets fade over.
    func transitionFlyer(leftToRight ltr: Bool) -> Critter? {
        let c: Critter = switch Int.random(in: 0..<3) {
        case 0: Critters.floatingGhost(scale: .random(in: 3.2...4), leftToRight: ltr)
        case 1: Critters.witchOnBroom(y: 0, leftToRight: ltr, scale: .random(in: 2.6...3.2), duration: 1, color: .random(in: 0..<6))
        default: Critters.faceDragon(y: 0, leftToRight: ltr, scale: .random(in: 2.2...2.7), duration: 1, breathe: false) { _, _, _, _ in }
        }
        c.removeAllActions() // the stage flies it
        return c
    }

    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) {
        (Wardrobe.shared.costume(for: profile.id), true)
    }
}

/// Hands out costumes so they're spread evenly: each new face gets the least-worn one (ties broken by
/// the face's name, so it's stable), and keeps it for as long as the app runs.
final class Wardrobe {
    static let shared = Wardrobe(costumes: [.vampire, .witch, .skeleton, .knight, .pirate, .farmGirl, .farmBoy])
    let costumes: [PirateNode.Costume]
    private var assigned: [String: PirateNode.Costume] = [:]

    init(costumes: [PirateNode.Costume]) { self.costumes = costumes }

    func costume(for id: String) -> PirateNode.Costume {
        if let c = assigned[id] { return c }
        let counts = costumes.map { c in assigned.values.filter { $0 == c }.count }
        let least = counts.min() ?? 0
        let options = costumes.indices.filter { counts[$0] == least }
        var h: UInt64 = 1469598103934665603
        for b in id.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        let pick = costumes[options[Int(h % UInt64(options.count))]]
        assigned[id] = pick
        return pick
    }
}
