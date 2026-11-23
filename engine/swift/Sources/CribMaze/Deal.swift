// The deal before a match turn (rules.md › Deal and discard): with 2 players, 6 cards each and 2 each
// thrown to the crib; with 3, 5 each, 1 each thrown and 1 face down to the crib; then the starter. The player picks their own throw; a bot keeps its best
// classic hand. The kept hands, the crib and the starter then set up the match turn.
import CardKit
import CribbageKit
import GameKit

public struct Dealt: Sendable, Equatable {
    public let player: [Card]
    public let bot: [Card]
    public let starter: Card
    /// With 3 players: seat 2's 5, and the card dealt face down to the crib.
    public let bot2: [Card]?
    public let crib: Card?
    public init(player: [Card], bot: [Card], starter: Card, bot2: [Card]? = nil, crib: Card? = nil) {
        self.player = player; self.bot = bot; self.starter = starter; self.bot2 = bot2; self.crib = crib
    }
    /// Each seat's dealt cards, seat 0 first.
    public var seats: [[Card]] { [player, bot] + (bot2.map { [$0] } ?? []) }
}

public enum Deal {
    /// Deals from the turn's seed (stream `round`, purpose `shuffle`): the player's 6, the bot's 6,
    /// then the starter, cut from the rest. `deck` is the game's deck (r23; a standard deck if
    /// missing). With `botDeck` (each player builds their own), the bot's 6 come from its own deck
    /// instead (purpose `bot_shuffle`), less any card already dealt, and the starter is the 7th card
    /// of the player's deck.
    /// With 3 players (engine.md › The deal), 5 each: the player's 5, seat 1's, seat 2's, the crib's
    /// face-down card, then the starter. With the bots' own deck, the player's 5, the crib card and
    /// the starter come from the player's, and both bots' 5 from one shuffle of the bots' deck.
    public static func deal(seed: UInt64, deck given: [Card]? = nil, botDeck: [Card]? = nil, players: Int = 2) -> Dealt {
        var dice = Dice(seed: seed)
        return deal(dice: &dice, deck: given, botDeck: botDeck, players: players)
    }

    /// The same deal, drawn from a game's dice so the record keeps its rolls.
    public static func deal(dice: inout Dice, deck given: [Card]? = nil, botDeck: [Card]? = nil, players: Int = 2) -> Dealt {
        var deck = given ?? (0..<52).map { Card(standard: $0) }
        dice.shuffle(&deck, stream: "round", purpose: "shuffle")
        if players == 3 {
            guard var own = botDeck else {
                return Dealt(player: Array(deck[0..<5]), bot: Array(deck[5..<10]), starter: deck[16], bot2: Array(deck[10..<15]), crib: deck[15])
            }
            let taken = Set(deck[0..<7].map(\.id))
            own.removeAll { taken.contains($0.id) }
            dice.shuffle(&own, stream: "round", purpose: "bot_shuffle")
            return Dealt(player: Array(deck[0..<5]), bot: Array(own[0..<5]), starter: deck[6], bot2: Array(own[5..<10]), crib: deck[5])
        }
        guard var own = botDeck else { return Dealt(player: Array(deck[0..<6]), bot: Array(deck[6..<12]), starter: deck[12]) }
        let taken = Set(deck[0..<7].map(\.id))
        own.removeAll { taken.contains($0.id) }
        dice.shuffle(&own, stream: "round", purpose: "bot_shuffle")
        return Dealt(player: Array(deck[0..<6]), bot: Array(own[0..<6]), starter: deck[6])
    }

    /// The best 4 to keep by classic count: the hand's total over every starter the deal leaves
    /// (hand flushes and his nobs count), which ranks keeps as the mean does. Totals are integers,
    /// so every language breaks ties the same way (engine.md › The deal). First found wins a tie.
    /// Takes 6 cards (throws 2, pairs in index order) or 5 (throws 1, in index order). Returns (keep, throw).
    public static func classicKeep(_ six: [Card], scoring: Scoring = Scoring()) -> (keep: [Card], thrown: [Card]) {
        let ids = Set(six.map(\.id))
        let starters = (0..<52).filter { !ids.contains($0) }.map { Card(standard: $0) }
        var throwSets: [[Int]] = []
        if six.count == 5 { throwSets = (0..<5).map { [$0] } } else {
            for a in 0..<six.count { for b in (a + 1)..<six.count { throwSets.append([a, b]) } }
        }
        var best: (Int, [Card], [Card])?
        for t in throwSets {
            let keep = six.enumerated().filter { !t.contains($0.offset) }.map(\.element)
            let v = classicTotal(keep, starters: starters, scoring: scoring)
            if best == nil || v > best!.0 { best = (v, keep, t.map { six[$0] }) }
        }
        return (best!.1, best!.2)
    }

    /// A 4-card hand's mean classic count over these starters, for showing.
    public static func classicValue(_ keep: [Card], starters: [Card], scoring: Scoring = Scoring()) -> Double {
        Double(classicTotal(keep, starters: starters, scoring: scoring)) / Double(starters.count)
    }

    /// A 4-card hand's total classic count over these starters.
    public static func classicTotal(_ keep: [Card], starters: [Card], scoring: Scoring = Scoring()) -> Int {
        var total = 0
        for st in starters {
            let cards = (keep + [st]).map { (rank: $0.rank, suit: $0.suit!) }
            var o = CountOptions(flushMin: 4, handFlush4: true)
            if let j = keep.firstIndex(where: { $0.rank == 11 && $0.suit == st.suit }) { o.nobs = [4, j] }
            total += count(cards, o, scoring: scoring).total
        }
        return total
    }

    /// The match turn's setup for any seat (`me`), from a finished deal of 2 or 3 seats: `thrown` is
    /// each seat's throw, `kept` is `me`'s 4 in the order laid h0 to h3. The crib is the dealer's
    /// throw, then each other seat's from the seat after the dealer, then the face-down card; the
    /// other seats' kept cards, in the order dealt and seat order, are held out of the stock.
    public static func setup(seed: UInt64, me: Int, dealerSeat: Int, dealt: Dealt, thrown: [[Card]], kept: [Card], tray: [String: Int]? = nil, warned: Bool = false, deck: [Card]? = nil) -> TurnSetup {
        let seats = dealt.seats, n = seats.count
        var crib: [Card] = []
        for i in 0..<n { crib += thrown[(dealerSeat + i) % n] }
        if let c = dealt.crib { crib.append(c) }
        var held: [Card] = []
        for (i, cards) in seats.enumerated() where i != me {
            let gone = Set(thrown[i].map(\.id))
            held += cards.filter { !gone.contains($0.id) }
        }
        var s = TurnSetup(seed: seed, dealer: dealerSeat == me, tray: tray, warned: warned,
                          fixedHand: kept.map(\.notation), fixedStarter: dealt.starter.notation)
        s.fixedCrib = crib.map(\.notation)
        s.held = held.map(\.notation)
        if let deck {
            s.deck = deck
            s.dealt = DealtCards(hand: kept, crib: crib, held: held, starter: dealt.starter)
        }
        return s
    }

    /// The match turn's setup from a finished deal: the player's kept 4, the starter, the crib
    /// (the player's and bot's throws; on the grid only when the player deals) and the bot's hand,
    /// which stays out of the stock.
    /// `kept` is the player's 4 in the order they sorted them (r24), laid h0 to h3; without it, the
    /// order they were dealt.
    public static func setup(seed: UInt64, dealer: Bool, dealt: Dealt, thrown: [Card], botThrown: [Card], kept: [Card]? = nil, tray: [String: Int]? = nil, warned: Bool = false, deck: [Card]? = nil) -> TurnSetup {
        let thrownIDs = Set(thrown.map(\.id)), botIDs = Set(botThrown.map(\.id))
        let hand = kept ?? dealt.player.filter { !thrownIDs.contains($0.id) }
        var s = TurnSetup(seed: seed, dealer: dealer, tray: tray, warned: warned,
                          fixedHand: hand.map(\.notation),
                          fixedStarter: dealt.starter.notation)
        // The dealer's own throw goes first in the crib, as it lies down the side.
        s.fixedCrib = (dealer ? thrown + botThrown : botThrown + thrown).map(\.notation)
        s.held = dealt.bot.filter { !botIDs.contains($0.id) }.map(\.notation)
        // From a game's deck, the cards themselves: made cards share notation with standard ones.
        if let deck {
            s.deck = deck
            s.dealt = DealtCards(hand: hand, crib: dealer ? thrown + botThrown : botThrown + thrown,
                                 held: dealt.bot.filter { !botIDs.contains($0.id) }, starter: dealt.starter)
        }
        return s
    }
}
