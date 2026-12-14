import DJAnimatorCore
import SpriteKit

struct PiratesAct: VisualAct {
    let id = "pirates"

    var defaultManifest: ActManifest {
        ActManifest(id: id, name: "Pirates", phraseBars: 8, scenes: [
            .init(id: "islandOverview", vibes: [.chill: 1, .breakdown: 0.8, .build: 0.3], minBars: 8, maxBars: 32),
            .init(id: "islandZoom", vibes: [.build: 1, .chill: 0.5, .drop: 0.4], minBars: 8, maxBars: 24),
            .init(id: "shipParty", vibes: [.drop: 1, .build: 0.3], minBars: 8, maxBars: 32),
            .init(id: "castle", vibes: [.drop: 0.8, .build: 0.6, .breakdown: 0.3], minBars: 8, maxBars: 24),
        ])
    }

    func makeScene(id: String) -> ActScene? {
        switch id {
        case "islandOverview": IslandOverviewScene()
        case "islandZoom": IslandZoomScene()
        case "shipParty": ShipPartyScene()
        case "castle": CastleScene()
        default: nil
        }
    }
}
