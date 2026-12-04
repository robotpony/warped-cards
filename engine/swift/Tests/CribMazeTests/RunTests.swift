import CardKit
import Foundation
import GameKit
import Testing
@testable import CribMaze
import CribMazeBots

/// Revision 2's run (r29, engine.md › The run): the cut for the crib, the hand's target, a missed
/// target ending the run, and the two modes.
@Suite struct RunTests {
    /// The live config with a known curve, so the tests don't move when the targets are tuned.
    func config(start: Int = 100, rise: Int = 10, uplift: Int = 5, hands: Int = 8) throws -> Config {
        var c = try loadConfig()
        c.rules.run = .init(hands: hands, cribUplift: uplift, timed: .init(start: start, rise: rise), endless: .init(start: start + 1, rise: rise + 1))
        return c
    }

    @Test func theCutDrawsFromItsOwnStream() {
        let deck = (0..<52).map { Card(standard: $0) }
        var a = Dice(seed: 5), b = Dice(seed: 5)
        let x = MatchGame.cut(deck, dice: &a), y = MatchGame.cut(deck, dice: &b)
        #expect(x.player == y.player && x.bot == y.bot && x.recuts == y.recuts)
        #expect(x.player.rank != x.bot.rank && x.player.id != x.bot.id)
        // Every draw is on the cut stream, two per cut, player first.
        #expect(a.rolls.allSatisfy { $0.stream == "cut" })
        #expect(a.rolls.count == 2 * (x.recuts + 1))
        #expect(a.rolls.first?.purpose == "player" && a.rolls.first?.n == 52 && a.rolls[1].n == 51)
    }

    @Test func aTieCutsAgain() {
        // Two ranks only, so ties come often; whatever happens, the last cut differs.
        let deck = [Card(standard: 0), Card(standard: 13), Card(standard: 1), Card(standard: 14)]
        var seen = false
        for s in 1...40 {
            var d = Dice(seed: UInt64(s))
            let c = MatchGame.cut(deck, dice: &d)
            #expect(c.player.rank != c.bot.rank)
            if c.recuts > 0 { seen = true }
        }
        #expect(seen)
    }

    @Test func theTargetRisesAndTheCribAddsToIt() throws {
        let c = try config()
        let g = MatchGame(config: c, seed: 1, mode: "timed")
        #expect(g.turns == 8)
        #expect(g.target(crib: false) == 100 && g.target(crib: true) == 105)
        let e = MatchGame(config: c, seed: 1, mode: "endless")
        #expect(e.turns == 0 && e.target(crib: false) == 101)
        // Outside a run there's no target.
        #expect(MatchGame(config: c, seed: 1).target(crib: true) == nil)
    }

    @Test func aHandStartsWithTheCutAndTheTarget() throws {
        let c = try config()
        var (run, _) = GameRun<CribMazeGame>.start(.init(c, run: "timed"), seed: 21, players: [.bot(0, level: "medium"), .bot(1, level: "classic")])
        let step = try run.send(.startHand(.init(deal: true, warned: true)), by: 0, clockMs: 0)
        let names = step.events.map { e -> String in
            switch e { case .handStart: "handStart"; case .cut: "cut"; case .target: "target"; case .deal: "deal"; default: "other" }
        }
        #expect(names == ["handStart", "cut", "target", "deal"])
        guard case .cut(let p, let b, _, let crib) = step.events[1], case .target(1, let t, let tc) = step.events[2],
              case .handStart(_, _, let dealer, _, _) = step.events[0] else { Issue.record("no cut or target"); return }
        #expect(crib == (Card(standard: p.id).rank < Card(standard: b.id).rank))
        #expect(dealer == crib && tc == crib)
        #expect(t == 100 + (crib ? 5 : 0))
        #expect(step.rolls.prefix(2).allSatisfy { $0.stream == "cut" })
    }

    /// Plays a run with the medium bot and returns its events.
    func play(_ c: Config, mode: String, seed: UInt64) throws -> (GameRun<CribMazeGame>, [CribMazeGame.Event]) {
        var (run, opening) = GameRun<CribMazeGame>.start(.init(c, run: mode), seed: seed, players: [.bot(0, level: "medium"), .bot(1, level: "classic")])
        var ev = opening.events, dice = Dice(seed: seed)
        try MatchBot(config: c, id: "medium")!.play(&run, options: .init(deal: true, warned: true), dice: &dice, msPerAction: 4000, timed: true) { ev += $0.events }
        return (run, ev)
    }

    @Test func aMissedTargetEndsTheRunAtOnce() throws {
        // A target no hand can make: the run ends after hand 1.
        let (run, ev) = try play(try config(start: 5000, rise: 0), mode: "timed", seed: 3)
        #expect(run.state.game.results.count == 1 && run.state.game.missed)
        #expect(ev.contains { if case .runEnd("timed", 1, _, false) = $0 { true } else { false } })
        guard let r = run.result else { Issue.record("the run didn't end"); return }
        #expect(r.hands[0].target == 5000 + (r.hands[0].dealer ? 5 : 0))
    }

    @Test func aTimedRunLastsItsHands() throws {
        let (run, ev) = try play(try config(start: 0, rise: 0, uplift: 0, hands: 3), mode: "timed", seed: 4)
        #expect(run.state.game.results.count == 3 && !run.state.game.missed)
        #expect(ev.contains { if case .runEnd("timed", 3, _, true) = $0 { true } else { false } })
        // Each hand's crib went by its cut.
        let cuts = ev.compactMap { e -> Bool? in if case .cut(_, _, _, let crib) = e { crib } else { nil } }
        #expect(cuts == run.state.game.results.map(\.dealer))
    }

    @Test func anEndlessRunHasNoClock() throws {
        let c = try config(start: 5000, rise: 0)
        let (_, ev) = try play(c, mode: "endless", seed: 6)
        let timers = ev.compactMap { e -> Int? in if case .match(.turnStart(_, _, _, _, _, _, _, let timer, _, _, _, _)) = e { timer } else { nil } }
        #expect(timers == [0])
        #expect(ev.contains { if case .runEnd("endless", 1, _, false) = $0 { true } else { false } })
    }

    @Test func aRunIsWrittenToTheHeader() throws {
        let c = try config()
        let data = try JSONEncoder().encode(CribMazeGame.Config(c, run: "endless"))
        let back = try JSONDecoder().decode(CribMazeGame.Config.self, from: data)
        #expect(back.run == "endless")
        // Without a run, nothing is written, so older records read the same.
        let plain = String(decoding: try JSONEncoder().encode(CribMazeGame.Config(c)), as: UTF8.self)
        #expect(!plain.contains("\"run\":\""))
    }
}
