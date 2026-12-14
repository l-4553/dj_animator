import SpriteKit

/// What each set is called on screen when the show changes to it.
enum SceneTitles {
    static let names: [String: String] = [
        // Pirates
        "islandOverview": "Die Insel", "islandZoom": "Am Strand", "shipParty": "Party an Bord",
        // Halloween
        "castle": "Das Spukschloss", "hall": "Der Ballsaal", "forest": "Der Geisterwald", "graveyard": "Der Friedhof",
        "dungeon": "Das Verlies", "hell": "Die Hölle",
        // Tiefsee
        "strasse": "Die Straße", "wohnungen": "Die Wohnungen", "uboot": "Das U-Boot", "burgerbar": "Die Burgerbar",
        "quallen": "Die Quallenwiese", "geode": "Die Geode", "theater": "Das Theater",
        // Märchen
        "haensel": "Hänsel und Gretel", "rotkaeppchen": "Rotkäppchen", "schneewittchen": "Schneewittchen",
        "rapunzel": "Rapunzel", "bremen": "Die Bremer Stadtmusikanten",
        // Sick Nature
        "baumdorf": "Das Baumdorf", "lichtung": "Lagerfeuer auf der Lichtung", "wasserfall": "Am Wasserfall",
        "baumkrone": "Rave in der Baumkrone", "waldbrand": "Waldbrand!", "flut": "Die Flut", "sturm": "Der Sturm",
        // Ski
        // Goa
        "anjuna": "Full Moon · Anjuna Beach", "uv": "UV-Dschungel", "flohmarkt": "Flohmarkt Anjuna",
        "chapora": "Chapora Fort", "hilltop": "Hilltop · Vagator", "sonnenaufgang": "Sonnenaufgang",
        "hoadl": "Hoadl · 2340 m", "abfahrt": "Olympia-Abfahrt", "snowpark": "Snowpark", "apres": "Après-Ski",
    ]

    static func title(_ id: String) -> String { names[id] ?? id.prefix(1).uppercased() + id.dropFirst() }
}

extension Stage {
    /// Shows the set's name for four seconds (after `delay`, once the change has happened).
    func announce(_ text: String, after delay: TimeInterval) {
        cam.childNode(withName: "scene-title")?.removeFromParent()
        let (tex, size) = ComicArt.banner(text)
        let s = SKSpriteNode(texture: tex, size: size)
        s.name = "scene-title"
        s.zPosition = 483 // over the set, the beat dimmer and the bubble or snow curtain (and its loose flakes)
        s.position = CGPoint(x: 0, y: self.size.height / 2 - 170)
        s.alpha = 0
        s.setScale(1)
        cam.addChild(s)
        let pop = SKAction.group([SKAction.fadeIn(withDuration: 0.25), SKAction.sequence([SKAction.scale(to: 1.8, duration: 0.2), SKAction.scale(to: 1.6, duration: 0.12)])])
        let wobble = SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.02, duration: 0.5), SKAction.rotate(toAngle: -0.02, duration: 0.5)]))
        s.run(SKAction.sequence([SKAction.wait(forDuration: delay), SKAction.run { s.run(wobble, withKey: "wobble") }, pop,
                                 SKAction.wait(forDuration: 3.45), SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
    }
}
