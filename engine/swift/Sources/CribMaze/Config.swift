// Config files (engine.md › Config): rules.json, jokers.json, bots.json.
// Every number and table the rules use comes from here.
import CribbageKit
import Foundation

/// A weighted list, written in JSON as pairs ([["swapper", 60], ["bomb", 40]]) so its order is fixed.
public struct Weights: Codable, Sendable, Equatable {
    public var entries: [(String, Int)]
    public init(_ entries: [(String, Int)]) { self.entries = entries }
    public init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer(); var out: [(String, Int)] = []
        while !c.isAtEnd {
            var pair = try c.nestedUnkeyedContainer()
            out.append((try pair.decode(String.self), try pair.decode(Int.self)))
        }
        entries = out
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.unkeyedContainer()
        for (k, w) in entries { var p = c.nestedUnkeyedContainer(); try p.encode(k); try p.encode(w) }
    }
    public static func == (a: Weights, b: Weights) -> Bool { a.entries.map(\.0) == b.entries.map(\.0) && a.entries.map(\.1) == b.entries.map(\.1) }
}

public struct RulesConfig: Codable, Sendable, Equatable {
    public struct ClearBonus: Codable, Sendable, Equatable { public var kind: String; public var amount: Int }
    public struct EdgePower: Codable, Sendable, Equatable {
        public var start: Int, step: Int, percentPerLevel: Int, combine: String, capPercent: Int
    }
    /// Match rules r26: a power joker for every `per` points a count scores past `from`.
    public struct OpeningBonus: Codable, Sendable, Equatable { public var from: Int, per: Int }
    public struct Opening: Codable, Sendable, Equatable { public var hand: CountOptions, crib: CountOptions; public var bonus: OpeningBonus? }
    public struct Prize: Codable, Sendable, Equatable { public var rareAt: Int, epicAt: Int; public var special: Weights }
    public struct Match: Codable, Sendable, Equatable {
        public var maxSet: Int, flushMin: Int, timerSeconds: Int, cardBudget: Int, leftOverCost: Int
        /// The starter counts with every set, like the starter in a cribbage hand (match rules r16).
        /// Missing in older configs, which means no.
        public var starterJoins: Bool?
        /// Match rules r18, with `starterJoins`: flushes count like a classic hand (4 picked cards of
        /// one suit score a 4-card flush whatever the starter's suit), and the starter is optional (a
        /// set is counted with and without it, and the better score wins). Missing means no.
        public var handFlush: Bool?
        /// Match rules r24: before the grid deals in, the hand (and the dealer's crib) is counted
        /// with the starter as a classic show, with these count options. Missing means no count.
        public var opening: Opening?
        /// Match rules r24: a traced set may hold at most this many cards from the hand and crib
        /// together. Missing means no limit.
        public var maxEdgeCards: Int?
        /// Match rules r28: the most cards a set may ever pick, however many reaches and keys add.
        /// Missing means no cap.
        public var maxPick: Int?
        public var clearBonus: ClearBonus
        public var edgePower: EdgePower
        public var prize: Prize
    }
    public struct Specials: Codable, Sendable, Equatable {
        public var known: [String]
        public var start: [String: Int]
        public var bombShape: String
        /// The reach joker (r19): how many extra cards a set may pick, and for how many seconds,
        /// each a weighted list of [value, weight] pairs.
        public var reach: Reach?
        /// The key joker (r28): hand size up by `cards`, either for the rest of the game or, like a
        /// reach, for a number of seconds. `lasts` weighs "game" against "timed".
        public var key: Key?
    }
    public struct Key: Codable, Sendable, Equatable {
        public var cards: Int
        public var lasts: Weights
        public var seconds: [[Int]]
        public var secondsWeights: [(Int, Int)] { seconds.map { ($0[0], $0[1]) } }
    }
    public struct Reach: Codable, Sendable, Equatable {
        public var cards: [[Int]]
        public var seconds: [[Int]]
        public var cardsWeights: [(Int, Int)] { cards.map { ($0[0], $0[1]) } }
        public var secondsWeights: [(Int, Int)] { seconds.map { ($0[0], $0[1]) } }
    }
    public var version: Int
    public var rulesVersion: String
    public var scoring: Scoring
    public var match: Match
    public var specials: Specials
    /// Deck building (engine.md › The game): whether cards changed by jokers go into the one shared
    /// deck (true, the default) or into each player's own deck, and the fewest cards a deck may be
    /// burned down to (missing means no floor but the cards a turn needs).
    public struct Deck: Codable, Sendable, Equatable {
        public var shared: Bool
        public var minSize: Int?
        public init(shared: Bool, minSize: Int? = nil) { self.shared = shared; self.minSize = minSize }
    }
    public var deck: Deck?
    /// A game (r23): how many match turns it has. Missing means 1. With the maze, a game deals
    /// hands until a token reaches the goal, at most `maxHands` (missing means 15).
    public struct Game: Codable, Sendable, Equatable { public var turns: Int; public var maxHands: Int? }
    public var game: Game?
    /// Revision 2's run (r29, engine.md › The run): a solo run of hands against rising targets.
    /// A hand's target is `start` + `rise` × (hand − 1) for the run's mode, plus `cribUplift` on a
    /// hand where the player has the crib. A timed run is `hands` hands; an endless one has no
    /// limit. Missing means no runs.
    public struct Run: Codable, Sendable, Equatable {
        public struct Curve: Codable, Sendable, Equatable { public var start: Int, rise: Int }
        public var hands: Int
        public var cribUplift: Int
        public var timed: Curve
        public var endless: Curve
        public func curve(_ mode: String) -> Curve { mode == "endless" ? endless : timed }
    }
    public var run: Run?
}

public struct JokersConfig: Codable, Sendable, Equatable {
    public struct Range: Codable, Sendable, Equatable { public var min: Int, max: Int }
    public struct Outcome: Codable, Sendable, Equatable {
        public var goes: String, tier: String
        public var makes: String?, special: String?, amount: Int?
    }
    public var version: Int
    public var perRound: Range
    public var kinds: Weights
    public var extras: [String]
    public var scoringRanks: [Int]
    public var outcomes: [String: Outcome]
    public var tables: [String: Weights]
    /// A made card's multiplier (r20): [percent, weight] pairs, and the cap on all of a set's made
    /// cards multiplied together. Missing means made cards carry no multiplier, as in r19.
    public var madeMultiplier: [[Int]]?
    public var madeCapPercent: Int?
    public var madeWeights: [(Int, Int)] { (madeMultiplier ?? []).map { ($0[0], $0[1]) } }
}

/// hints.json: what each discard principle is worth on the grid, as measured by
/// `cribmaze-sim principles`, and the least worth a principle needs to be shown.
public struct HintsConfig: Codable, Sendable, Equatable {
    public struct Discard: Codable, Sendable, Equatable {
        public var measured: String
        public var worth: Weights
        public var minWorth: Int
    }
    public var version: Int
    public var discard: Discard
}

public struct BotsConfig: Codable, Sendable, Equatable {
    public struct MatchLevel: Codable, Sendable, Equatable { public var id: String, search: String; public var depth: Int?; public var starts: Double? }
    public struct ClassicLevel: Codable, Sendable, Equatable { public var id: String, discard: String, peg: String }
    public var version: Int
    public var match: [MatchLevel]
    public var classic: [ClassicLevel]
    /// The maze bots' styles and how they judge a walk (engine.md › Maze bots). Missing means none.
    public var maze: MazeBots?
    /// A bot has no clock, so a reach or timed key it plays on its own grid turn ends after this
    /// many of its actions (about 20 s at a person's pace). Missing means 5.
    public var reachActions: Int?
}

/// bots.json › maze: the maze bots (engine.md › Maze bots).
public struct MazeBots: Codable, Sendable, Equatable {
    public struct Style: Codable, Sendable, Equatable {
        public var id: String
        /// `best`: the walk that leaves it cheapest to the goal; `biggest`: its biggest play.
        public var walk: String
        /// `never`; `leaderFar`: the leader more than closeLead ahead and under closeNear from the
        /// goal; `levelOrAhead`: the leader no more than closeLead behind it, or ahead.
        public var close: String
        public var closeLead: Int?, closeNear: Int?
        /// `middle` or `biggest`, of its suited plays of `closeMinSteps` or more.
        public var closePlay: String?
        /// Flips a switch whose gain is this or more; missing never flips.
        public var flipGain: Int?
        public var jokers: Bool
        /// Burns when the leader is ahead, or within burnBehind behind it; eager burns and mines always.
        public var burnBehind: Int?
        public var eager: Bool?
        public var reachSaves: Int?, mineLead: Int?, swapLead: Int?
    }
    public struct Judge: Codable, Sendable, Equatable { public var doorBreak: Int, firePass: Int, fireLand: Int, minePass: Int, mineLand: Int }
    public var styles: [Style]
    public var closeMinSteps: Int, closeMinPlays: Int, closeFrom: Int, closeLook: Int
    public var judge: Judge
    public func style(_ id: String) -> Style? { styles.first { $0.id == id } }
}

public struct ConfigError: Error, CustomStringConvertible, Sendable {
    public let description: String
    public init(description: String) { self.description = description }
}

/// Everything a match turn reads.
public struct Config: Codable, Sendable, Equatable {
    public var rules: RulesConfig
    public var jokers: JokersConfig
    public var bots: BotsConfig
    public var hints: HintsConfig?
    /// maze.json: the maze's numbers (engine.md › The maze). Optional: without it, no maze.
    public var maze: MazeConfig?

    public init(rules: RulesConfig, jokers: JokersConfig, bots: BotsConfig, hints: HintsConfig? = nil, maze: MazeConfig? = nil) throws {
        self.rules = rules; self.jokers = jokers; self.bots = bots; self.hints = hints; self.maze = maze
        try validate()
    }

    /// Loads rules.json, jokers.json and bots.json from a folder, and checks them.
    public static func load(from folder: URL) throws -> Config {
        let d = JSONDecoder()
        func read<T: Decodable>(_ name: String) throws -> T {
            let url = folder.appendingPathComponent(name)
            do { return try d.decode(T.self, from: Data(contentsOf: url)) } catch { throw ConfigError(description: "\(name): \(error)") }
        }
        // hints.json is optional: without it, no discard principle is shown.
        let hints: HintsConfig? = FileManager.default.fileExists(atPath: folder.appendingPathComponent("hints.json").path) ? try read("hints.json") : nil
        // maze.json is optional too: without it, a game has no maze.
        let maze: MazeConfig? = FileManager.default.fileExists(atPath: folder.appendingPathComponent("maze.json").path) ? try read("maze.json") : nil
        return try Config(rules: read("rules.json"), jokers: read("jokers.json"), bots: read("bots.json"), hints: hints, maze: maze)
    }

    /// The checks on load (engine.md › Config). A bad file fails loudly.
    public func validate() throws {
        func fail(_ s: String) throws -> Never { throw ConfigError(description: s) }
        func weights(_ w: Weights, _ name: String) throws {
            if w.entries.isEmpty { try fail("\(name): no entries") }
            for (k, v) in w.entries where v <= 0 { try fail("\(name): weight for \(k) must be a positive integer") }
        }
        let m = rules.match
        if m.maxSet < 2 { try fail("match.maxSet must be 2 or more") }
        if let e = m.maxEdgeCards, e < 1 { try fail("match.maxEdgeCards must be 1 or more") }
        if let b = m.opening?.bonus, b.from < 0 || b.per < 1 { try fail("match.opening.bonus needs from of 0 or more and per of 1 or more") }
        if m.prize.epicAt < m.prize.rareAt { try fail("prize.epicAt must be at least rareAt") }
        try weights(m.prize.special, "prize.special")
        for (k, _) in m.prize.special.entries where !rules.specials.known.contains(k) { try fail("prize.special names unknown \(k)") }
        for pair in jokers.madeMultiplier ?? [] where pair.count != 2 || pair[0] < 100 || pair[1] < 1 { try fail("jokers.madeMultiplier: each entry is [percent of 100 or more, weight]") }
        if jokers.perRound.min > jokers.perRound.max { try fail("jokers.perRound: min is above max") }
        try weights(jokers.kinds, "jokers.kinds")
        let kinds = jokers.kinds.entries.map(\.0) + jokers.extras
        for k in kinds where jokers.tables[k] == nil { try fail("jokers: no table for \(k)") }
        for (k, t) in jokers.tables {
            try weights(t, "jokers.tables.\(k)")
            for (o, _) in t.entries where jokers.outcomes[o] == nil { try fail("jokers.tables.\(k) names unknown outcome \(o)") }
        }
        if rules.specials.known.contains("reach") {
            guard let reach = rules.specials.reach else { try fail("specials.reach is missing, but reach is a known special") }
            for (name, list) in [("cards", reach.cards), ("seconds", reach.seconds)] {
                if list.isEmpty { try fail("specials.reach.\(name): no entries") }
                for pair in list where pair.count != 2 || pair[0] < 1 || pair[1] < 1 { try fail("specials.reach.\(name): each entry is [value, weight], both 1 or more") }
            }
            if m.maxSet + (reach.cards.map { $0[0] }.max() ?? 0) > 6 { try fail("specials.reach.cards: maxSet plus the most extra cards must be 6 or less") }
        }
        if let mp = m.maxPick, mp < m.maxSet || mp > 6 { try fail("match.maxPick must be from maxSet to 6") }
        if rules.specials.known.contains("key") {
            guard let key = rules.specials.key else { try fail("specials.key is missing, but key is a known special") }
            if key.cards < 1 { try fail("specials.key.cards must be 1 or more") }
            try weights(key.lasts, "specials.key.lasts")
            for (k, _) in key.lasts.entries where !["game", "timed"].contains(k) { try fail("specials.key.lasts: each entry is game or timed, not \(k)") }
            if key.seconds.isEmpty { try fail("specials.key.seconds: no entries") }
            for pair in key.seconds where pair.count != 2 || pair[0] < 1 || pair[1] < 1 { try fail("specials.key.seconds: each entry is [value, weight], both 1 or more") }
            // Keys for the game stack from turn to turn, so the pick limit needs a cap.
            if m.maxPick == nil { try fail("match.maxPick is needed with the key joker") }
        }
        if let g = rules.game, g.turns < 1 { try fail("game.turns must be 1 or more") }
        if let h = rules.game?.maxHands, h < 1 { try fail("game.maxHands must be 1 or more") }
        if let r = rules.run {
            if r.hands < 1 { try fail("run.hands must be 1 or more") }
            if r.cribUplift < 0 { try fail("run.cribUplift must be 0 or more") }
            for (name, c) in [("timed", r.timed), ("endless", r.endless)] where c.start < 0 || c.rise < 0 {
                try fail("run.\(name): start and rise must be 0 or more")
            }
        }
        if let r = bots.reachActions, r < 1 { try fail("bots.reachActions must be 1 or more") }
        // A turn needs 25 cards: 2 hands of 4, a crib of 4, the starter and a 16-card grid.
        if let d = rules.deck, let min = d.minSize, min < 25 { try fail("deck.minSize must be 25 or more") }
        if !["plus", "square"].contains(rules.specials.bombShape) { try fail("specials.bombShape must be plus or square") }
        if !["add", "each"].contains(m.edgePower.combine) { try fail("edgePower.combine must be add or each") }
        try maze?.validate(known: rules.specials.known)
        for st in bots.maze?.styles ?? [] {
            if !["best", "biggest"].contains(st.walk) { try fail("bots.maze.\(st.id).walk must be best or biggest") }
            if !["never", "leaderFar", "levelOrAhead"].contains(st.close) { try fail("bots.maze.\(st.id).close must be never, leaderFar or levelOrAhead") }
            if st.close != "never" && (st.closeLead == nil || st.closePlay == nil) { try fail("bots.maze.\(st.id): closing needs closeLead and closePlay") }
            if st.close == "leaderFar" && st.closeNear == nil { try fail("bots.maze.\(st.id): leaderFar needs closeNear") }
            if st.jokers && (st.reachSaves == nil || st.swapLead == nil || (st.eager != true && (st.burnBehind == nil || st.mineLead == nil))) { try fail("bots.maze.\(st.id): jokers need burnBehind, reachSaves, mineLead and swapLead (or eager)") }
        }
        for l in bots.match where l.search == "traced" && (l.depth == nil || l.starts == nil) { try fail("bots.match.\(l.id): traced needs depth and starts") }
    }
}
