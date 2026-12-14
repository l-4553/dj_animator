import Foundation

/// `act.json` inside an act folder, e.g. `~/DJ Animator/acts/pirates/act.json`.
public struct ActManifest: Codable, Equatable, Sendable {
    public struct SceneRule: Codable, Equatable, Sendable {
        public var id: String
        /// How well this scene fits each vibe (0...1). Missing vibes count as 0.
        public var vibes: [Vibe: Double]
        public var minBars: Int
        public var maxBars: Int

        public init(id: String, vibes: [Vibe: Double], minBars: Int = 8, maxBars: Int = 32) {
            self.id = id
            self.vibes = vibes
            self.minBars = minBars
            self.maxBars = maxBars
        }

        public func affinity(_ vibe: Vibe) -> Double { vibes[vibe] ?? 0 }

        enum CodingKeys: String, CodingKey { case id, vibes, minBars, maxBars }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(String.self, forKey: .id)
            let raw = try c.decodeIfPresent([String: Double].self, forKey: .vibes) ?? [:]
            vibes = Dictionary(uniqueKeysWithValues: raw.compactMap { k, v in Vibe(rawValue: k).map { ($0, v) } })
            minBars = try c.decodeIfPresent(Int.self, forKey: .minBars) ?? 8
            maxBars = try c.decodeIfPresent(Int.self, forKey: .maxBars) ?? 32
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(Dictionary(uniqueKeysWithValues: vibes.map { ($0.key.rawValue, $0.value) }), forKey: .vibes)
            try c.encode(minBars, forKey: .minBars)
            try c.encode(maxBars, forKey: .maxBars)
        }
    }

    public var id: String
    public var name: String
    /// Scene changes (other than drops) only happen on multiples of this many bars.
    public var phraseBars: Int
    public var scenes: [SceneRule]

    public init(id: String, name: String, phraseBars: Int = 8, scenes: [SceneRule]) {
        self.id = id
        self.name = name
        self.phraseBars = phraseBars
        self.scenes = scenes
    }

    public static func load(from url: URL) throws -> ActManifest {
        try JSONDecoder().decode(ActManifest.self, from: Data(contentsOf: url))
    }

    public func write(to url: URL) throws {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(self).write(to: url, options: .atomic)
    }
}
