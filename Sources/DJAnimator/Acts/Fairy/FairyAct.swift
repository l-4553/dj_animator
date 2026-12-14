import DJAnimatorCore
import SpriteKit

/// Grimms' fairy tales, one per set, each easy to guess: Hänsel und Gretel (the gingerbread house), Rotkäppchen
/// (the wolf in Grandmother's nightcap), Schneewittchen (mirror, seven dwarfs, poisoned apple, glass coffin),
/// Rapunzel (the tower and her braid) and the Bremer Stadtmusikanten (the animal tower scaring off the robbers).
/// Characters from other tales drop in at random: the frog king, Rumpelstilzchen, Frau Holle, the Sterntaler.
/// The crew dresses as farm girls and boys, princes (knights) and witches.
struct FairyAct: VisualAct {
    let id = "maerchen"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Märchen", phraseBars: 8, scenes: [
            .init(id: "haensel", vibes: [.chill: 1, .build: 0.4, .breakdown: 0.4], minBars: 8, maxBars: 24),
            .init(id: "rotkaeppchen", vibes: [.breakdown: 1, .chill: 0.8, .build: 0.3], minBars: 8, maxBars: 24),
            .init(id: "schneewittchen", vibes: [.build: 1, .breakdown: 0.5, .chill: 0.3], minBars: 8, maxBars: 24),
            .init(id: "rapunzel", vibes: [.build: 0.7, .drop: 0.6, .chill: 0.4], minBars: 8, maxBars: 24),
            .init(id: "bremen", vibes: [.drop: 1, .build: 0.4], minBars: 8, maxBars: 32),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "haensel": HanselGretelScene()
        case "rotkaeppchen": RedRidingHoodScene()
        case "schneewittchen": SnowWhiteScene()
        case "rapunzel": RapunzelScene()
        case "bremen": BremenScene()
        default: nil
        }
    }

    var transition: SceneTransition { .fade }

    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.apple(poison: true), ComicArt.appleSize), (ComicArt.wolf(frame: 0, granny: true, fat: false), ComicArt.wolfSize),
         (ComicArt.gingerbreadHouse(), ComicArt.gingerHouseSize), (ComicArt.frogKing(frame: 0), ComicArt.frogSize),
         (ComicArt.magicMirror(), ComicArt.mirrorSize), (ComicArt.lollipop(0), ComicArt.lollipopSize),
         (ComicArt.donkey(true), ComicArt.donkeySize), (ComicArt.crown(), ComicArt.crownSize)]
    }

    /// A huge witch or dragon sweeping past while the sets fade over ("once upon a time…").
    func transitionFlyer(leftToRight ltr: Bool) -> Critter? {
        let c: Critter = Bool.random()
            ? Critters.witchOnBroom(y: 0, leftToRight: ltr, scale: .random(in: 2.6...3.2), duration: 1, color: .random(in: 0..<6))
            : Critters.faceDragon(y: 0, leftToRight: ltr, scale: .random(in: 2.2...2.7), duration: 1, breathe: false) { _, _, _, _ in }
        c.removeAllActions() // the stage flies it
        return c
    }

    private static let wardrobe = Wardrobe(costumes: [.farmGirl, .farmBoy, .knight, .witch])

    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) {
        (Self.wardrobe.costume(for: profile.id), false)
    }
}
