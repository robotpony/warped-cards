// A game of match turns (engine.md › The game, match rules r23). The deck lasts the game: cards a
// joker makes join it, and burned cards leave it. Power jokers carry over from turn to turn, and a
// turn's prize joins them. No clock, no files, no randomness of its own.
import CardKit
import GameKit

/// A deck that lasts the game: what's in it now, and what's been burned out of it.
public struct GameDeck: Codable, Sendable, Equatable {
    /// Every card in the deck, in ID order: standard cards, then made cards.
    public private(set) var cards: [Card]
    /// Cards burned out of the deck, in the order they were burned.
    public private(set) var burned: [Card] = []

    public init(cards: [Card]) { self.cards = cards.sorted { $0.id < $1.id } }
    public static var standard: GameDeck { GameDeck(cards: (0..<52).map { Card(standard: $0) }) }

    public var count: Int { cards.count }
    public var made: [Card] { cards.filter { $0.kind == .made } }

    /// Adds made cards and removes burned ones, after a turn.
    public mutating func apply(made: [Card], burned gone: [Card]) {
        let goneIDs = Set(gone.map(\.id))
        cards = (cards + made).filter { !goneIDs.contains($0.id) }.sorted { $0.id < $1.id }
        burned += gone
    }
}

/// One finished turn of a game.
public struct TurnResult: Codable, Sendable, Equatable {
    public let turn: Int
    public let dealer: Bool
    public let steps: Int
    public let best: Int?
    /// The prize tier and the power joker it won, which joins the player's power jokers.
    public let tier: String?
    public let prize: String?
    /// Cards made into the deck and burned out of it this turn (a card made and burned in the
    /// same turn is in both).
    public let made: [CardRef]
    public let burned: [CardRef]
    public let deckSize: Int
    /// In a run (r29), the hand's target; the hand is made when its steps reach it.
    public var target: Int? = nil
}

public struct MatchGame: Codable, Sendable, Equatable {
    public let seed: UInt64
    public let turns: Int
    /// Whether everyone is dealt from one shared deck (rules.json deck.shared).
    public let shared: Bool
    /// Whether the player deals the first turn; the deal then alternates.
    public let firstDealer: Bool
    /// The shared deck, or the player's own.
    public private(set) var deck: GameDeck
    /// The bot's own deck, when decks aren't shared. Bots don't play grid turns yet, so it stays
    /// a standard deck.
    public private(set) var botDeck: GameDeck?
    /// The player's power jokers, carried from turn to turn.
    public private(set) var tray: [String: Int]
    public private(set) var results: [TurnResult] = []
    /// Hand size from key jokers that last the game (r28), carried from turn to turn.
    public private(set) var keyCards = 0
    /// Each bot's own power jokers and key cards, seat 1 first, in a game around the maze, where
    /// bots play grid turns of their own (maze.md › The game around the maze). Empty otherwise.
    public private(set) var botTrays: [[String: Int]] = []
    public private(set) var botKeyCards: [Int] = []
    /// A game around the maze ends when a token reaches the goal, before its last hand.
    public internal(set) var ended = false
    /// Revision 2's run (r29, engine.md › The run): `timed` or `endless`, or none for a game of
    /// `game.turns` turns. A timed run is `run.hands` hands (`turns`); an endless run has no limit
    /// (`turns` is 0).
    public let mode: String?
    let run: RulesConfig.Run?
    /// In a run, who has the crib this hand, from the hand's cut (seat 0 or 1).
    public private(set) var cutSeat: Int?
    /// In a run, a hand missed its target, which ends the run.
    public private(set) var missed = false

    /// `bots` is how many bots play grid turns of their own (a game around the maze); `maxHands`
    /// then replaces `game.turns` as the most hands the game deals.
    public init(config: Config, seed: UInt64, firstDealer: Bool = true, bots: Int = 0, maxHands: Int? = nil, mode: String? = nil) {
        self.seed = seed
        let run = mode == nil ? nil : config.rules.run
        self.mode = run == nil ? nil : mode
        self.run = run
        if let run, let mode { turns = mode == "endless" ? 0 : run.hands } else { turns = maxHands ?? config.rules.game?.turns ?? 1 }
        botTrays = [[String: Int]](repeating: config.rules.specials.start, count: bots)
        botKeyCards = [Int](repeating: 0, count: bots)
        shared = config.rules.deck?.shared ?? true
        self.firstDealer = firstDealer
        deck = .standard
        botDeck = shared ? nil : .standard
        tray = config.rules.specials.start
    }

    /// The turn being played or to play next, from 1.
    public var turn: Int { results.count + 1 }
    public var over: Bool { ended || missed || (turns > 0 && results.count >= turns) }
    public var steps: Int { results.reduce(0) { $0 + $1.steps } }
    /// How many seats are dealt in: 2, or 3 when two bots play grid turns of their own.
    public var seats: Int { botTrays.count == 2 ? 3 : 2 }
    /// The dealing seat this turn: seat 0 (the player) or seat 1 deals the first, as `firstDealer`
    /// says, and the deal passes to the next seat (seat + 1, wrapping).
    /// In a run, the hand's cut decides instead (`cutSeat`).
    public var dealerSeat: Int { cutSeat ?? ((firstDealer ? 0 : 1) + results.count) % seats }
    /// Whether the player deals this turn.
    public var dealer: Bool { dealerSeat == 0 }

    /// This turn's seed: the game's seed for turn 1, so a one-turn game plays as a standalone turn
    /// from the same seed; after that, FNV-1a 64 of "<seed>/turn<n>".
    public var turnSeed: UInt64 { turn == 1 ? seed : fnv1a64("\(seed)/turn\(turn)") }

    /// A bot's own seed for its grid turn this hand: FNV-1a 64 of "<turn seed>/seat<n>", so its
    /// turn never shifts the player's.
    public func botSeed(seat: Int) -> UInt64 { fnv1a64("\(turnSeed)/seat\(seat)") }

    /// The setup for a bot's own grid turn: the deal seen from its seat. Its 4 kept
    /// cards are its hand, the player's are held out of the stock, and the grid deals from the deck
    /// as it stood when the hand started (its own, when decks aren't shared).
    public func botSetup(seat: Int, dealt: Dealt, thrown: [Card], botThrown: [Card], botKept: [Card]) -> TurnSetup {
        botSetup(seat: seat, dealt: dealt, thrown: [thrown, botThrown], kept: botKept)
    }

    /// The same for 2 or 3 seats: `thrown` is each seat's throw, seat 0 first, and `kept` the bot's
    /// 4 as laid. The other seats' kept cards are held out of the stock (Deal.setup(me:)).
    public func botSetup(seat: Int, dealt: Dealt, thrown: [[Card]], kept: [Card]) -> TurnSetup {
        var s = Deal.setup(seed: botSeed(seat: seat), me: seat, dealerSeat: dealerSeat, dealt: dealt, thrown: thrown, kept: kept,
                           tray: botTrays[seat - 1], warned: true, deck: (botDeck ?? deck).cards)
        s.keyCards = botKeyCards[seat - 1]
        return s
    }

    /// Ends a hand whose bots played grid turns of their own: the player's turn first, as `finish`,
    /// then each bot's in seat order. A bot's made cards join its deck (the shared one, or its own)
    /// with new IDs after the highest the deck holds, in the order made (a card it made and burned
    /// in the same turn doesn't join), its burned cards leave it,
    /// and its prize joins its own power jokers.
    @discardableResult
    public mutating func finish(_ t: MatchTurn, events: [MatchEvent], bots: [(seat: Int, turn: MatchTurn, events: [MatchEvent])]) -> TurnResult {
        let r = finish(t, events: events)
        for b in bots {
            var d = botDeck ?? deck
            var next = max(200, (d.cards.filter { $0.kind == .made }.map(\.id).max() ?? 199) + 1)
            let burnedIDs = Set(b.turn.state.burned.map(\.id))
            let made = b.turn.state.made.filter { !burnedIDs.contains($0.id) }.map { c -> Card in defer { next += 1 }; return Card(id: next, kind: .made, rank: c.rank, suit: c.suit, percent: c.percent) }
            d.apply(made: made, burned: b.turn.state.burned)
            if botDeck != nil { botDeck = d } else { deck = d }
            var tray = b.turn.state.tray
            for e in b.events { if case .prizeWon(_, _, _, let p) = e { tray[p, default: 0] += 1 } }
            botTrays[b.seat - 1] = tray
            botKeyCards[b.seat - 1] = b.turn.state.keyCards
        }
        return r
    }

    /// The power jokers after a hand's maze, which carry into the next grid turn: seat 0's, then each bot's.
    public mutating func setJokers(_ trays: [[String: Int]]) {
        if let t = trays.first { tray = t }
        for (i, t) in trays.dropFirst().enumerated() where i < botTrays.count { botTrays[i] = t }
    }

    /// In a run, this hand's target: the mode's `start` + `rise` × (hand − 1), plus `cribUplift`
    /// when the player has the crib. None outside a run.
    public func target(crib: Bool) -> Int? {
        guard let run, let mode else { return nil }
        let c = run.curve(mode)
        return c.start + c.rise * (turn - 1) + (crib ? run.cribUplift : 0)
    }

    /// The cut for the crib (r29, engine.md › The run › The cut): from the game's deck in ID order,
    /// the player cuts a card (stream `cut`, purpose `player`, below the deck's size), then the bot
    /// cuts one of the rest (purpose `bot`, below one less; the rest keep their order). The lower
    /// rank has the crib (ace low); on a tie both cut again. `recuts` counts the ties.
    public static func cut(_ deck: [Card], dice: inout Dice) -> (player: Card, bot: Card, recuts: Int) {
        precondition(Set(deck.map(\.rank)).count > 1, "a cut needs two ranks")
        var recuts = 0
        while true {
            var rest = deck
            let p = rest.remove(at: dice.below(rest.count, stream: "cut", purpose: "player"))
            let b = rest[dice.below(rest.count, stream: "cut", purpose: "bot")]
            if p.rank != b.rank { return (p, b, recuts) }
            recuts += 1
        }
    }

    /// Sets who has the crib this hand, from the cut.
    public mutating func setCut(player: Card, bot: Card) { cutSeat = player.rank < bot.rank ? 0 : 1 }

    /// This turn's deal, from the game's deck (and the bot's own, when decks aren't shared).
    public func deal() -> Dealt { Deal.deal(seed: turnSeed, deck: deck.cards, botDeck: botDeck?.cards, players: seats) }

    /// The setup for this turn after a deal.
    public func setup(dealt: Dealt, thrown: [Card], botThrown: [Card], kept: [Card]? = nil, warned: Bool = false) -> TurnSetup {
        var s = Deal.setup(seed: turnSeed, dealer: dealer, dealt: dealt, thrown: thrown, botThrown: botThrown, kept: kept, tray: tray, warned: warned, deck: deck.cards)
        s.keyCards = keyCards
        return s
    }

    /// The player's setup after a deal of 2 or 3 seats: `thrown` is each seat's throw, seat 0 first.
    public func setup(dealt: Dealt, thrown: [[Card]], kept: [Card], warned: Bool = false) -> TurnSetup {
        var s = Deal.setup(seed: turnSeed, me: 0, dealerSeat: dealerSeat, dealt: dealt, thrown: thrown, kept: kept, tray: tray, warned: warned, deck: deck.cards)
        s.keyCards = keyCards
        return s
    }

    /// The setup for this turn with no deal: the hand comes off the top of the game's deck, or is
    /// fixed (tests and scenarios; a fixed card the deck no longer holds is used as given).
    public func setup(fixedHand: [String]? = nil, fixedStarter: String? = nil, warned: Bool = false) -> TurnSetup {
        var s = TurnSetup(seed: turnSeed, dealer: dealer, tray: tray, warned: warned, fixedHand: fixedHand, fixedStarter: fixedStarter)
        s.deck = deck.cards
        s.keyCards = keyCards
        return s
    }

    /// Ends this turn: made cards join the deck, burned cards leave it, the power jokers left over
    /// carry on and the prize's joins them. Bots don't play grid turns yet, so every change is the
    /// player's: into the shared deck, or into the player's own.
    @discardableResult
    public mutating func finish(_ t: MatchTurn, events: [MatchEvent]) -> TurnResult {
        precondition(t.state.over && !over)
        deck.apply(made: t.state.made, burned: t.state.burned)
        tray = t.state.tray
        keyCards = t.state.keyCards
        var tier: String?, prize: String?
        for e in events { if case .prizeWon(let ti, _, _, let special) = e { tier = ti; prize = special } }
        if let p = prize { tray[p, default: 0] += 1 }
        let target = target(crib: dealer)
        let r = TurnResult(turn: turn, dealer: dealer, steps: t.state.steps, best: t.state.bestPoints, tier: tier, prize: prize,
                           made: t.state.made.map(CardRef.init), burned: t.state.burned.map(CardRef.init), deckSize: deck.count, target: target)
        if let target, t.state.steps < target { missed = true }
        results.append(r)
        return r
    }
}
