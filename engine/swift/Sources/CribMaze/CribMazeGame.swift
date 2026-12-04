// A whole Crib RPG game as GameKit's GameRules (engine.md › The game), so it can be run, recorded
// and replayed one step at a time. A game is a sequence of hands; each hand is a deal (or fixed
// cards), then a match turn. In a game around the maze (Config.mazeGame, maze.md › The game around
// the maze), each bot also plays a grid turn of its own, and hands go on until a token reaches the
// goal, at most game.maxHands.
//
// Each hand starts its dice again from the hand's seed (MatchGame.turnSeed), so a hand plays
// exactly as MatchGame and the simulator play it. No clock, no files, no randomness of its own.
import CardKit
import CribbageKit
import GameKit

public enum CribMazeGame: GameRules {
    public static let gameID = "crib-maze"
    public static var rulesVersion: String { MatchTurn.rulesVersion }
    /// Keep in step with `specVersion` in cribbage/minigames/spec.json (spec.test.js checks it).
    public static let specVersion = 21

    /// The config files, plus who deals first. Encoded flat, so a record's config reads like the files.
    public struct Config: Codable, Sendable, Equatable {
        public var files: CribMaze.Config
        public var firstDealer: Bool
        /// A game around the maze (maze.md › The game around the maze): bots play grid turns of
        /// their own, and hands go on until a token reaches the goal, at most `game.maxHands`. Off,
        /// the game is `game.turns` hands and only the player's grid turn is played. Written to a
        /// record's header only when on.
        public var mazeGame: Bool
        /// Revision 2's run (r29, engine.md › The run): `timed` or `endless`, or none for a game of
        /// `game.turns` turns. Needs `run` in rules.json, and no maze. Written to a record's header
        /// only when set.
        public var run: String?
        public init(_ files: CribMaze.Config, firstDealer: Bool = true, mazeGame: Bool = false, run: String? = nil) {
            self.files = files; self.firstDealer = firstDealer; self.mazeGame = mazeGame; self.run = run
        }

        enum Keys: String, CodingKey { case firstDealer, mazeGame, run }
        public init(from decoder: Decoder) throws {
            files = try CribMaze.Config(from: decoder)
            try files.validate()
            let c = try decoder.container(keyedBy: Keys.self)
            firstDealer = try c.decode(Bool.self, forKey: .firstDealer)
            mazeGame = try c.decodeIfPresent(Bool.self, forKey: .mazeGame) ?? false
            run = try c.decodeIfPresent(String.self, forKey: .run)
        }
        public func encode(to encoder: Encoder) throws {
            try files.encode(to: encoder)
            var c = encoder.container(keyedBy: Keys.self)
            try c.encode(firstDealer, forKey: .firstDealer)
            if mazeGame { try c.encode(true, forKey: .mazeGame) }
            if let run { try c.encode(run, forKey: .run) }
        }
    }

    /// A bot's own grid turn this hand, played off screen (maze.md › The game around the maze).
    public struct BotTurn: Sendable {
        public let seat: Int
        public let turn: MatchTurn
        public let events: [MatchEvent]
    }

    /// How a hand is set up: the app's settings at the time, so a record replays them.
    public struct HandOptions: Codable, Sendable, Equatable {
        /// Deal 6 and throw 2 to the crib first. Off, or with fixed cards, the hand comes straight
        /// off the deck.
        public var deal: Bool
        /// Fixed cards (tests, the beta's Strong hand): a hand of 4 and a starter.
        public var fixedHand: [String]?
        public var fixedStarter: String?
        /// This hand's card budget and timer, in place of rules.json's (0 is the whole stock, and off).
        public var cardBudget: Int?
        public var timerSeconds: Int?
        /// Whether the player has seen the left-over warning.
        public var warned: Bool
        public init(deal: Bool = true, fixedHand: [String]? = nil, fixedStarter: String? = nil, cardBudget: Int? = nil, timerSeconds: Int? = nil, warned: Bool = false) {
            self.deal = deal; self.fixedHand = fixedHand; self.fixedStarter = fixedStarter
            self.cardBudget = cardBudget; self.timerSeconds = timerSeconds; self.warned = warned
        }
    }

    public enum Stage: Sendable {
        /// Before the first hand.
        case ready
        /// The deal: your 6 (5 with 3 players), each bot's, the starter, and seat 1's throw (its best
        /// classic keep; seat 2's is found the same way at the discard).
        case dealing(Dealt, botThrown: [Card], options: HandOptions)
        case playing(MatchTurn)
        /// The hand's maze phase, after its last grid turn (a game around the maze).
        case maze(MatchTurn)
        /// A hand is over and another is to come.
        case handOver(MatchTurn)
        case over(MatchTurn)
    }

    public struct State: Sendable {
        public let config: Config
        /// Who sits where: seat 0 is the player (a person, or a bot in the simulator), the rest bots.
        public let players: [PlayerSeat]
        public internal(set) var game: MatchGame
        /// This hand's bot grid turns, in seat order (a game around the maze).
        public internal(set) var botTurns: [BotTurn] = []
        /// Each seat's 4 kept cards this hand, in the order laid along the hand row.
        public internal(set) var kept: [[Card]] = []
        /// Each seat's plays this hand, once the grid turns are over (a game around the maze).
        public internal(set) var plays: [[MazePlay]] = []
        /// The next play's ID: plays are numbered from 1 through the game.
        var nextPlayID = 1
        /// The maze, in a game around the maze with `maze.json`; built when the game starts.
        public internal(set) var maze: Maze?
        /// The hand's result, kept from the end of its grid turn until its maze phase ends.
        var handResult: TurnResult?
        public internal(set) var stage: Stage = .ready
        /// The hand being played, or the last one played; 0 before the first.
        public internal(set) var hand = 0
        /// The match turn's events so far, for its result.
        var turnEvents: [MatchEvent] = []

        /// How many seats play (1 to 3). Only a game around the maze gives the bots turns of their own.
        public var seatCount: Int { config.mazeGame ? players.count : 1 }

        /// The match turn being played or just played.
        public var turn: MatchTurn? {
            switch stage {
            case .playing(let t), .maze(let t), .handOver(let t), .over(let t): t
            case .ready, .dealing: nil
            }
        }
        public var over: Bool { if case .over = stage { true } else { false } }
    }

    public enum Action: Sendable, Equatable {
        /// Starts the next hand (the app sends it, with its settings).
        case startHand(HandOptions)
        /// The player's 2 cards for the crib (1 with 3 players), and (r24) the 4 they keep, in the order they sorted
        /// them, which is the order they lie along the hand row. Without `kept`, the dealt order.
        case discard(thrown: [CardRef], kept: [CardRef]? = nil)
        case match(MatchAction)
        /// A maze action, by the seat whose turn it is.
        case maze(MazeAction)
    }

    public enum Event: Sendable, Equatable {
        case gameStart(hands: Int, shared: Bool, firstDealer: Bool, deckSize: Int)
        case handStart(hand: Int, seed: String, dealer: Bool, deckSize: Int, options: HandOptions)
        /// With 3 players, also seat 2's 5 (`bot2`) and the card dealt face down to the crib.
        case deal(player: [CardRef], bot: [CardRef], starter: CardRef, bot2: [CardRef]? = nil, crib: CardRef? = nil)
        /// With 3 players, also seat 2's kept 4 and its throw.
        case discard(kept: [CardRef], thrown: [CardRef], botKept: [CardRef], botThrown: [CardRef], bot2Kept: [CardRef]? = nil, bot2Thrown: [CardRef]? = nil)
        case match(MatchEvent)
        case handEnd(result: TurnResult)
        case gameEnd(hands: Int, steps: Int)
        /// A run's cut for the crib (r29): each side's card, the ties cut again, and whether the
        /// player has the crib.
        case cut(player: CardRef, bot: CardRef, recuts: Int, crib: Bool)
        /// A run's target for the hand (r29), set after the cut.
        case target(hand: Int, steps: Int, crib: Bool)
        /// A run is over (r29): after the last hand of a timed run, or a missed target. `cleared`
        /// says every target was made.
        case runEnd(mode: String, hands: Int, steps: Int, cleared: Bool)
        /// A bot's own grid turn, played off screen before the player's: its result only.
        case botTurn(seat: Int, steps: Int, best: Int?, tier: String?, prize: String?, made: [CardRef], burned: [CardRef], tray: [String: Int])
        /// A seat's plays for the maze, biggest first, and the 4 cards it kept, once every grid turn is over.
        case handPlays(seat: Int, plays: [MazePlay], kept: [CardRef])
        case maze(MazeEvent)
    }

    public struct Result: Codable, Sendable, Equatable {
        public let hands: [TurnResult]
        public let steps: Int
    }

    /// The run's mode, when the game is a run (rules.json has `run`, and no maze).
    static func runMode(_ config: Config) -> String? {
        guard let r = config.run, !config.mazeGame, config.files.rules.run != nil, ["timed", "endless"].contains(r) else { return nil }
        return r
    }

    // MARK: Rules

    public static func start(_ config: Config, players: [PlayerSeat], dice: inout Dice) -> (State, [Event]) {
        let bots = config.mazeGame ? max(0, players.count - 1) : 0
        let g = MatchGame(config: config.files, seed: dice.seed, firstDealer: config.firstDealer, bots: bots,
                          maxHands: config.mazeGame ? (config.files.rules.game?.maxHands ?? 15) : nil, mode: runMode(config))
        var state = State(config: config, players: players, game: g)
        var ev: [Event] = [.gameStart(hands: g.turns, shared: g.shared, firstDealer: g.firstDealer, deckSize: g.deck.count)]
        if config.mazeGame, let mc = config.files.maze {
            let m = Maze(config: mc, board: Maze.build(mc, seed: dice.seed), seats: Array(players.prefix(max(1, state.seatCount))), dice: dice)
            state.maze = m
            ev.append(.maze(m.builtEvent))
        }
        return (state, ev)
    }

    public static func apply(_ action: Action, by player: PlayerID?, to state: inout State, dice: inout Dice) throws -> [Event] {
        switch (action, state.stage) {
        case (.startHand(let o), .ready), (.startHand(let o), .handOver):
            state.hand = state.game.turn
            dice.reseed(state.game.turnSeed)
            // A run (r29) cuts for the crib before the deal, on its own stream.
            var cut: Event?
            if state.game.mode != nil {
                let c = MatchGame.cut(state.game.deck.cards, dice: &dice)
                state.game.setCut(player: c.player, bot: c.bot)
                cut = .cut(player: CardRef(c.player), bot: CardRef(c.bot), recuts: c.recuts, crib: state.game.dealer)
            }
            let g = state.game
            var ev: [Event] = [.handStart(hand: g.turn, seed: String(g.turnSeed), dealer: g.dealer, deckSize: g.deck.count, options: o)]
            if let cut, let target = g.target(crib: g.dealer) { ev += [cut, .target(hand: g.turn, steps: target, crib: g.dealer)] }
            if o.deal && o.fixedHand == nil {
                let dealt = Deal.deal(dice: &dice, deck: g.deck.cards, botDeck: g.botDeck?.cards, players: g.seats)
                let botThrown = Deal.classicKeep(dealt.bot, scoring: state.config.files.rules.scoring).thrown
                state.stage = .dealing(dealt, botThrown: botThrown, options: o)
                ev.append(.deal(player: dealt.player.map(CardRef.init), bot: dealt.bot.map(CardRef.init), starter: CardRef(dealt.starter),
                                bot2: dealt.bot2?.map(CardRef.init), crib: dealt.crib.map(CardRef.init)))
            } else {
                let setup = g.setup(fixedHand: o.fixedHand, fixedStarter: o.fixedStarter, warned: o.warned)
                state.botTurns = []
                ev += startTurn(setup, o, &state, &dice)
                if let t = state.turn { state.kept = [Board.hand.compactMap { t.state.cells[$0] }] }
            }
            return ev
        case (.discard(let thrown, let kept), .dealing(let dealt, let botThrown, let o)):
            let ids = thrown.map(\.id)
            let cards = ids.compactMap { id in dealt.player.first { $0.id == id } }
            let throwing = dealt.player.count - 4
            guard cards.count == throwing, Set(ids).count == throwing else {
                throw IllegalAction(throwing == 1 ? "throw 1 of your 5 cards to the crib" : "throw 2 of your 6 cards to the crib")
            }
            var keep = dealt.player.filter { !ids.contains($0.id) }
            if let k = kept {
                let order = k.compactMap { r in keep.first { $0.id == r.id } }
                guard order.count == 4, Set(order.map(\.id)).count == 4 else { throw IllegalAction("kept must be the other 4 of your \(dealt.player.count), each once") }
                keep = order
            }
            let botKeep = dealt.bot.filter { c in !botThrown.contains { $0.id == c.id } }
            let bot2 = dealt.bot2.map { Deal.classicKeep($0, scoring: state.config.files.rules.scoring) }
            let thrownBy = [cards, botThrown] + (bot2.map { [$0.thrown] } ?? [])
            let keeps = [botKeep] + (bot2.map { [$0.keep] } ?? [])
            var ev: [Event] = [.discard(kept: keep.map(CardRef.init), thrown: cards.map(CardRef.init), botKept: botKeep.map(CardRef.init), botThrown: botThrown.map(CardRef.init),
                                        bot2Kept: bot2?.keep.map(CardRef.init), bot2Thrown: bot2?.thrown.map(CardRef.init))]
            state.kept = [keep]
            state.botTurns = []
            if state.seatCount >= 2 {
                // Bots play their own grid turns first, in seat order, each from its own seed, then
                // the player's turn starts again from the hand's.
                for seat in 1..<min(state.seatCount, dealt.seats.count) {
                    let laid = keeps[seat - 1].sorted { $0.id < $1.id }
                    state.kept.append(laid)
                    let setup = state.game.botSetup(seat: seat, dealt: dealt, thrown: thrownBy, kept: laid)
                    let b = botGridTurn(seat: seat, setup: setup, state: state, dice: &dice)
                    state.botTurns.append(b)
                    ev.append(botTurnEvent(b))
                }
                dice.reseed(state.game.turnSeed)
            }
            ev += startTurn(state.game.setup(dealt: dealt, thrown: thrownBy, kept: keep, warned: o.warned), o, &state, &dice)
            return ev
        case (.match(let a), .playing(var t)):
            t.dice = dice
            let e = try t.apply(a)
            dice = t.dice
            return afterTurn(t, e, &state, &dice)
        case (.startHand, _): throw IllegalAction(state.over ? "the game is over" : "a hand is being played")
        case (.discard, _): throw IllegalAction("there's no deal to throw from")
        case (.maze(let a), .maze(let t)):
            guard var m = state.maze else { throw IllegalAction("there's no maze") }
            m.dice = dice
            var ev = try m.apply(a, by: player).map(Event.maze)
            dice = m.dice
            state.maze = m
            ev += afterMaze(t, &state)
            return ev
        case (.match, _): throw IllegalAction("no match turn is being played")
        case (.maze, _): throw IllegalAction("the maze isn't being played")
        }
    }

    public static func hand(of state: State) -> Int? { state.hand == 0 ? nil : state.hand }

    public static func result(of state: State) -> Result? {
        state.over ? Result(hands: state.game.results, steps: state.game.steps) : nil
    }

    /// Starts the hand's match turn on the game's dice, with the hand's budget and timer.
    private static func startTurn(_ setup: TurnSetup, _ o: HandOptions, _ state: inout State, _ dice: inout Dice) -> [Event] {
        var c = state.config.files
        if let b = o.cardBudget { c.rules.match.cardBudget = b }
        if let s = o.timerSeconds { c.rules.match.timerSeconds = s }
        // An endless run has no clock.
        if state.game.mode == "endless" { c.rules.match.timerSeconds = 0 }
        state.turnEvents = []
        let (t, e) = MatchTurn.start(config: c, setup: setup, dice: dice)
        dice = t.dice
        return afterTurn(t, e, &state, &dice)
    }

    /// Keeps the turn's events, and when it's over finishes the hand, and the game after the last.
    private static func afterTurn(_ t: MatchTurn, _ e: [MatchEvent], _ state: inout State, _ dice: inout Dice) -> [Event] {
        state.turnEvents += e
        var ev = e.map(Event.match)
        guard t.state.over else { state.stage = .playing(t); return ev }
        if state.config.mazeGame {
            ev += finishGrid(t, &state, &dice)
            return ev
        }
        let r = state.game.finish(t, events: state.turnEvents)
        ev.append(.handEnd(result: r))
        if state.game.over {
            state.stage = .over(t)
            if let mode = state.game.mode {
                ev.append(.runEnd(mode: mode, hands: state.game.results.count, steps: state.game.steps, cleared: !state.game.missed))
            }
            ev.append(.gameEnd(hands: state.game.results.count, steps: state.game.steps))
        } else {
            state.stage = .handOver(t)
        }
        return ev
    }
}

// MARK: - A game around the maze

extension CribMazeGame {
    /// A bot plays its own grid turn to the end, off screen, with `MatchBot` at its seat's level
    /// (an unknown level plays as `medium`). The turn draws from the game's dice, started again
    /// from the bot's seed; the bot's own choices draw from its own dice, from the same seed. A
    /// reach or timed key ends after `bots.reachActions` of its actions.
    static func botGridTurn(seat: Int, setup: TurnSetup, state: State, dice: inout Dice) -> BotTurn {
        let files = state.config.files
        let level = state.players.first { $0.seat == seat }?.level ?? "medium"
        let bot = MatchBot(config: files, id: level, seat: seat) ?? MatchBot(config: files, id: "medium", seat: seat) ?? MatchBot(level: files.bots.match[0], seat: seat)
        dice.reseed(setup.seed)
        var (t, ev) = MatchTurn.start(config: files, setup: setup, dice: dice)
        var own = Dice(seed: setup.seed)
        var acted = 0, ends: [Int: Int] = [:]
        let every = files.bots.reachActions ?? 5
        while !t.state.over {
            let a = bot.choose(t, dice: &own)
            // Bots send only legal actions; should one not be, the turn ends.
            let e = (try? t.apply(a)) ?? ((try? t.apply(.endTurn)) ?? [])
            ev += e; acted += 1
            for x in e { if let (id, _) = x.startedReach { ends[id] = acted + every } }
            for (id, end) in ends.sorted(by: { $0.key < $1.key }) where end <= acted && !t.state.over {
                ends[id] = nil
                ev += (try? t.apply(.reachOver(id: id))) ?? []
            }
        }
        dice = t.dice
        return BotTurn(seat: seat, turn: t, events: ev)
    }

    static func botTurnEvent(_ b: BotTurn) -> Event {
        var tier: String?, prize: String?
        for e in b.events { if case .prizeWon(let ti, _, _, let special) = e { tier = ti; prize = special } }
        var tray = b.turn.state.tray
        if let p = prize { tray[p, default: 0] += 1 }
        return .botTurn(seat: b.seat, steps: b.turn.state.steps, best: b.turn.state.bestPoints, tier: tier, prize: prize,
                        made: b.turn.state.made.map(CardRef.init), burned: b.turn.state.burned.map(CardRef.init), tray: tray)
    }

    /// Every grid turn of the hand is over: deck changes apply (the player's, then each bot's), and
    /// each seat's sets and counts become its plays for the maze.
    static func finishGrid(_ t: MatchTurn, _ state: inout State, _ dice: inout Dice) -> [Event] {
        let dealerSeat = state.game.dealerSeat
        let r = state.game.finish(t, events: state.turnEvents, bots: state.botTurns.map { ($0.seat, $0.turn, $0.events) })
        var ev: [Event] = []
        state.plays = []
        for seat in 0..<state.seatCount {
            let events = seat == 0 ? state.turnEvents : (state.botTurns.first { $0.seat == seat }?.events ?? [])
            let plays = Plays.from(events, nextID: &state.nextPlayID)
            state.plays.append(plays)
            ev.append(.handPlays(seat: seat, plays: plays, kept: (seat < state.kept.count ? state.kept[seat] : []).map(CardRef.init)))
        }
        state.handResult = r
        if var m = state.maze {
            let jokers = [state.game.tray] + state.game.botTrays
            let steps = [r.steps] + state.botTurns.map(\.turn.state.steps)
            m.dice = dice
            ev += m.startHand(r.turn, dealer: dealerSeat < m.tokens.count ? dealerSeat : 0, plays: state.plays, kept: state.kept, jokers: jokers, gridSteps: steps).map(Event.maze)
            dice = m.dice
            state.maze = m
            state.stage = .maze(t)
            return ev + afterMaze(t, &state)
        }
        // Without maze.json there's no maze phase: the hand ends now.
        ev.append(.handEnd(result: r))
        if state.game.over {
            state.stage = .over(t)
            ev.append(.gameEnd(hands: state.game.results.count, steps: state.game.steps))
        } else {
            state.stage = .handOver(t)
        }
        return ev
    }
}

extension CribMazeGame {
    /// After a maze action: the game ends at the goal; when every play is used the hand ends, and
    /// after the last hand the cap picks the winner.
    static func afterMaze(_ t: MatchTurn, _ state: inout State) -> [Event] {
        guard var m = state.maze, let r = state.handResult else { return [] }
        var ev: [Event] = []
        if m.over {
            state.game.ended = true
        } else if m.turn == nil && m.duel == nil {
            if state.game.results.count >= state.game.turns { ev.append(.maze(m.capWinner())); state.game.ended = true }
        } else {
            return []
        }
        state.game.setJokers(m.tokens.map(\.jokers))
        state.maze = m
        state.handResult = nil
        ev.append(.handEnd(result: r))
        if state.game.over {
            state.stage = .over(t)
            ev.append(.gameEnd(hands: state.game.results.count, steps: state.game.steps))
        } else {
            state.stage = .handOver(t)
        }
        return ev
    }
}

extension CribMazeGame.Event {
    /// The match turn's own event, if this is one.
    public var matchEvent: MatchEvent? { if case .match(let e) = self { e } else { nil } }
    /// The maze's own event, if this is one.
    public var mazeEvent: MazeEvent? { if case .maze(let e) = self { e } else { nil } }
}

// MARK: - Coding

// Actions and events are written flat: the match turn's own (`{"trace": …}`, `{"turnStart": …}`)
// sit beside the game's (`{"startHand": …}`, `{"handEnd": …}`), so records read like the mocks' logs.

private struct AnyKey: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

private func firstKey(_ decoder: Decoder) throws -> String? {
    try decoder.container(keyedBy: AnyKey.self).allKeys.first?.stringValue
}

extension CribMazeGame.Action: Codable {
    private enum Own: Codable { case startHand(options: CribMazeGame.HandOptions), discard(thrown: [CardRef], kept: [CardRef]?) }

    public init(from decoder: Decoder) throws {
        switch try firstKey(decoder) {
        case "startHand", "discard":
            switch try Own(from: decoder) {
            case .startHand(let o): self = .startHand(o)
            case .discard(let t, let k): self = .discard(thrown: t, kept: k)
            }
        case let k? where MazeAction.names.contains(k): self = .maze(try MazeAction(from: decoder))
        default: self = .match(try MatchAction(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .startHand(let o): try Own.startHand(options: o).encode(to: encoder)
        case .discard(let t, let k): try Own.discard(thrown: t, kept: k).encode(to: encoder)
        case .match(let a): try a.encode(to: encoder)
        case .maze(let a): try a.encode(to: encoder)
        }
    }
}

extension CribMazeGame.Event: Codable {
    private enum Own: Codable {
        case gameStart(hands: Int, shared: Bool, firstDealer: Bool, deckSize: Int)
        case handStart(hand: Int, seed: String, dealer: Bool, deckSize: Int, options: CribMazeGame.HandOptions)
        case deal(player: [CardRef], bot: [CardRef], starter: CardRef, bot2: [CardRef]?, crib: CardRef?)
        case discard(kept: [CardRef], thrown: [CardRef], botKept: [CardRef], botThrown: [CardRef], bot2Kept: [CardRef]?, bot2Thrown: [CardRef]?)
        case handEnd(result: TurnResult)
        case gameEnd(hands: Int, steps: Int)
        case botTurn(seat: Int, steps: Int, best: Int?, tier: String?, prize: String?, made: [CardRef], burned: [CardRef], tray: [String: Int])
        case handPlays(seat: Int, plays: [MazePlay], kept: [CardRef])
        case cut(player: CardRef, bot: CardRef, recuts: Int, crib: Bool)
        case target(hand: Int, steps: Int, crib: Bool)
        case runEnd(mode: String, hands: Int, steps: Int, cleared: Bool)
    }
    private static let ownKeys: Set<String> = ["gameStart", "handStart", "deal", "discard", "handEnd", "gameEnd", "botTurn", "handPlays", "cut", "target", "runEnd"]

    public init(from decoder: Decoder) throws {
        if let k = try firstKey(decoder), MazeEvent.names.contains(k) { self = .maze(try MazeEvent(from: decoder)); return }
        guard let k = try firstKey(decoder), Self.ownKeys.contains(k) else { self = .match(try MatchEvent(from: decoder)); return }
        switch try Own(from: decoder) {
        case .gameStart(let h, let s, let f, let d): self = .gameStart(hands: h, shared: s, firstDealer: f, deckSize: d)
        case .handStart(let h, let s, let d, let n, let o): self = .handStart(hand: h, seed: s, dealer: d, deckSize: n, options: o)
        case .deal(let p, let b, let s, let b2, let c): self = .deal(player: p, bot: b, starter: s, bot2: b2, crib: c)
        case .discard(let k, let t, let bk, let bt, let b2k, let b2t): self = .discard(kept: k, thrown: t, botKept: bk, botThrown: bt, bot2Kept: b2k, bot2Thrown: b2t)
        case .handEnd(let r): self = .handEnd(result: r)
        case .gameEnd(let h, let s): self = .gameEnd(hands: h, steps: s)
        case .botTurn(let a, let b, let c, let d, let e, let f, let g, let h): self = .botTurn(seat: a, steps: b, best: c, tier: d, prize: e, made: f, burned: g, tray: h)
        case .handPlays(let a, let b, let c): self = .handPlays(seat: a, plays: b, kept: c)
        case .cut(let p, let b, let r, let c): self = .cut(player: p, bot: b, recuts: r, crib: c)
        case .target(let h, let s, let c): self = .target(hand: h, steps: s, crib: c)
        case .runEnd(let m, let h, let s, let c): self = .runEnd(mode: m, hands: h, steps: s, cleared: c)
        }
    }

    public func encode(to encoder: Encoder) throws {
        let own: Own
        switch self {
        case .match(let e): try e.encode(to: encoder); return
        case .maze(let e): try e.encode(to: encoder); return
        case .gameStart(let h, let s, let f, let d): own = .gameStart(hands: h, shared: s, firstDealer: f, deckSize: d)
        case .handStart(let h, let s, let d, let n, let o): own = .handStart(hand: h, seed: s, dealer: d, deckSize: n, options: o)
        case .deal(let p, let b, let s, let b2, let c): own = .deal(player: p, bot: b, starter: s, bot2: b2, crib: c)
        case .discard(let k, let t, let bk, let bt, let b2k, let b2t): own = .discard(kept: k, thrown: t, botKept: bk, botThrown: bt, bot2Kept: b2k, bot2Thrown: b2t)
        case .handEnd(let r): own = .handEnd(result: r)
        case .gameEnd(let h, let s): own = .gameEnd(hands: h, steps: s)
        case .botTurn(let a, let b, let c, let d, let e, let f, let g, let h): own = .botTurn(seat: a, steps: b, best: c, tier: d, prize: e, made: f, burned: g, tray: h)
        case .handPlays(let a, let b, let c): own = .handPlays(seat: a, plays: b, kept: c)
        case .cut(let p, let b, let r, let c): own = .cut(player: p, bot: b, recuts: r, crib: c)
        case .target(let h, let s, let c): own = .target(hand: h, steps: s, crib: c)
        case .runEnd(let m, let h, let s, let c): own = .runEnd(mode: m, hands: h, steps: s, cleared: c)
        }
        try own.encode(to: encoder)
    }
}
