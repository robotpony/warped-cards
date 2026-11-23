import CardKit
import Foundation
import GameKit
import Testing
@testable import CribMaze
import CribMazeBots

/// The 3-player deal (rules.md › Deal and discard; engine.md › The deal): 5 each, 1 each thrown and
/// 1 face down to the crib, and both bots' grid turns in a game around the maze.
@Suite struct ThreePlayerTests {
    let config = shortConfig()

    @Test func dealsFiveEachAndOneToTheCrib() {
        var deck = (0..<52).map { Card(standard: $0) }
        var dice = Dice(seed: 9)
        dice.shuffle(&deck, stream: "round", purpose: "shuffle")
        let d = Deal.deal(seed: 9, players: 3)
        #expect(d.player == Array(deck[0..<5]))
        #expect(d.bot == Array(deck[5..<10]))
        #expect(d.bot2 == Array(deck[10..<15]))
        #expect(d.crib == deck[15])
        #expect(d.starter == deck[16])
        // The 2-player deal is unchanged.
        #expect(Deal.deal(seed: 9).bot2 == nil)
    }

    @Test func ownDecksDealBothBotsFromOneShuffle() {
        let d = Deal.deal(seed: 4, deck: (0..<52).map { Card(standard: $0) }, botDeck: (0..<52).map { Card(standard: $0) }, players: 3)
        let ids = (d.player + d.bot + d.bot2! + [d.crib!, d.starter]).map(\.id)
        #expect(Set(ids).count == 17)
    }

    @Test func aFiveCardKeepThrowsOne() {
        let five = ["5H", "5D", "JC", "KS", "2C"].map { Card.parse($0)! }
        let k = Deal.classicKeep(five)
        #expect(k.thrown.count == 1 && k.keep.count == 4)
        #expect(k.thrown == [Card.parse("2C")!])
    }

    @Test func theDealRotatesRoundThreeSeats() {
        var g = MatchGame(config: config, seed: 1, firstDealer: false, bots: 2, maxHands: 6)
        var seen: [Int] = []
        for _ in 0..<4 {
            seen.append(g.dealerSeat)
            let s = g.setup(fixedHand: nil, warned: true)
            var (t, _) = MatchTurn.start(config: config, setup: s, dice: Dice(seed: 1))
            _ = try? t.apply(.endTurn)
            g.finish(t, events: [])
        }
        #expect(seen == [1, 2, 0, 1])
        #expect(MatchGame(config: config, seed: 1, bots: 1).seats == 2)
    }

    @Test func aWholeGameWithTwoBots() throws {
        let (run, steps) = try mazeGame(config, seed: 3, players: 3)
        let events = steps.flatMap(\.events)
        let hands = run.state.game.results.count
        var bots: [Int] = [], plays: [Int] = []
        for e in events {
            switch e {
            case .botTurn(let seat, _, _, _, _, _, _, _): bots.append(seat)
            case .handPlays(let seat, _, let kept): plays.append(seat); #expect(kept.count == 4)
            case .deal(let p, let b, _, let b2, let c): #expect(p.count == 5 && b.count == 5 && b2?.count == 5 && c != nil)
            case .discard(let k, let t, let bk, let bt, let b2k, let b2t):
                #expect(k.count == 4 && t.count == 1 && bk.count == 4 && bt.count == 1 && b2k?.count == 4 && b2t?.count == 1)
            case .match(.turnStart): break
            default: break
            }
        }
        #expect(bots == Array([[1, 2]].repeated(hands).joined()))
        #expect(plays == Array([[0, 1, 2]].repeated(hands).joined()))
    }

    /// Every seat sees the same crib, the dealer's throw first and the face-down card last, and holds
    /// the other two seats' kept cards out of its stock.
    @Test func eachSeatSeesTheSameCrib() {
        let d = Deal.deal(seed: 2, players: 3)
        let thrown = d.seats.map { Deal.classicKeep($0).thrown }
        let kept = d.seats.map { Deal.classicKeep($0).keep }
        let a = Deal.setup(seed: 2, me: 0, dealerSeat: 2, dealt: d, thrown: thrown, kept: kept[0])
        let b = Deal.setup(seed: 2, me: 2, dealerSeat: 2, dealt: d, thrown: thrown, kept: kept[2])
        let crib = (thrown[2] + thrown[0] + thrown[1] + [d.crib!]).map(\.notation)
        #expect(a.fixedCrib == crib && b.fixedCrib == crib)
        #expect(a.dealer == false && b.dealer == true)
        #expect(a.held == (kept[1] + kept[2]).map(\.notation))
        #expect(b.held == (kept[0] + kept[1]).map(\.notation))
    }
}

private extension Array {
    func repeated(_ n: Int) -> [Element] { (0..<n).flatMap { _ in self } }
}
