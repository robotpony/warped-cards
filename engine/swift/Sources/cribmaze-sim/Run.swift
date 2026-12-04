// `cribmaze-sim grid-run --runs 1000 [--mode timed|endless] [--seed 1] [--level medium] [--hands n]
//   [--start n] [--rise n] [--uplift n] [--no-targets] [--config <folder>]`
//
// Plays whole runs (r29, engine.md › The run) with a bot in the player's seat, through the game's
// own steps: the cut, the target, the deal (classic keep), the show and the grid turn, until a
// missed target or, timed, the last hand. The bot plays at a person's pace (timing.json's human
// `trace` per action), and a timed grid turn ends when its actions have used the timer's seconds.
//
// --no-targets sets every target to 0, so every run lasts its hands, to measure the steps a hand
// makes. --hands caps the hands played (endless runs have no limit of their own). --start, --rise
// and --uplift try a target curve without editing rules.json.
//
// It prints the steps per hand (mean and percentiles, with and without the crib), then the runs:
// how many cleared, the hand each missed run ended on, and total steps.
import CribMaze
import CribMazeBots
import Foundation
import GameKit

private struct Stop: Error {}

func runRuns(_ args: [String]) {
    var runs = 1000, mode = "timed", seed: UInt64 = 1, level = "medium", cap: Int?, noTargets = false
    var start: Int?, rise: Int?, uplift: Int?, folder = "../../cribbage/minigames/config"
    var i = 0
    func value() -> String { i += 1; guard i < args.count else { usage("\(args[i - 1]) needs a value") }; return args[i] }
    func number() -> Int { guard let n = Int(value()), n >= 0 else { usage("\(args[i - 1]) needs a number, 0 or more") }; return n }
    while i < args.count {
        switch args[i] {
        case "--runs": runs = max(1, number())
        case "--mode": mode = value(); guard ["timed", "endless"].contains(mode) else { usage("--mode is timed or endless") }
        case "--seed": guard let n = UInt64(value()) else { usage("--seed needs a number") }; seed = n
        case "--level": level = value()
        case "--hands": cap = max(1, number())
        case "--start": start = number()
        case "--rise": rise = number()
        case "--uplift": uplift = number()
        case "--no-targets": noTargets = true
        case "--config": folder = value()
        default: usage("unknown option \(args[i])")
        }
        i += 1
    }
    var config: Config
    do { config = try Config.load(from: URL(fileURLWithPath: folder)) } catch { usage("config: \(error)") }
    guard var run = config.rules.run else { usage("rules.json has no run") }
    func set(_ c: inout RulesConfig.Run.Curve) {
        if let start { c.start = start }
        if let rise { c.rise = rise }
        if noTargets { c.start = 0; c.rise = 0 }
    }
    set(&run.timed); set(&run.endless)
    if let uplift { run.cribUplift = uplift }
    if noTargets { run.cribUplift = 0 }
    config.rules.run = run
    guard let bot = MatchBot(config: config, id: level) else { usage("no bot level \(level) in bots.json") }
    let ms = Int(humanTraceMs(folder))
    let limit = cap ?? (mode == "timed" ? run.hands : 30)

    var steps: [[Int]] = Array(repeating: [], count: limit), crib: [[Int]] = Array(repeating: [], count: limit), noCrib: [[Int]] = Array(repeating: [], count: limit)
    var reasons: [String: Int] = [:], cleared = 0, endedOn: [Int: Int] = [:], totals: [Int] = [], reached: [Int] = [], clears = 0, handsPlayed = 0
    let started = Date()
    for r in 0..<runs {
        let s = seed &+ UInt64(r)
        var (game, _) = GameRun<CribMazeGame>.start(.init(config, run: mode), seed: s, players: [.bot(0, level: level), .bot(1, level: "classic")])
        var dice = Dice(seed: s)
        do {
            try bot.play(&game, options: .init(deal: true, warned: true), dice: &dice, msPerAction: ms, timed: true) { step in
                for e in step.events {
                    if case .handEnd(let h) = e {
                        let k = h.turn - 1
                        if k < limit { steps[k].append(h.steps); if h.dealer { crib[k].append(h.steps) } else { noCrib[k].append(h.steps) } }
                        handsPlayed += 1
                        if h.turn >= limit && !(h.target.map { h.steps < $0 } ?? false) { throw Stop() }
                    }
                    if case .match(.boardCleared) = e { clears += 1 }
                    if case .match(.turnEnd(let why, _)) = e { reasons[why, default: 0] += 1 }
                }
            }
        } catch is Stop {
        } catch { usage("seed \(s): \(error)") }
        let g = game.state.game
        totals.append(g.steps); reached.append(g.results.count)
        if g.missed { endedOn[g.results.count, default: 0] += 1 } else { cleared += 1 }
    }

    let c = run.curve(mode)
    print("cribmaze-sim grid-run · \(config.rules.rulesVersion) · \(mode) · bot \(level) · \(ms) ms an action · \(config.rules.match.timerSeconds) s timer\(mode == "endless" ? " (off: endless)" : "") · seeds \(seed) to \(seed &+ UInt64(runs - 1))")
    print("targets          start \(c.start) · rise \(c.rise) a hand · crib +\(run.cribUplift)\(noTargets ? " (--no-targets)" : "")")
    func pct(_ xs: [Int], _ p: Int) -> Int { let s = xs.sorted(); return s.isEmpty ? 0 : s[min(s.count - 1, s.count * p / 100)] }
    func mean(_ xs: [Int]) -> String { xs.isEmpty ? "-" : String(format: "%.1f", Double(xs.reduce(0, +)) / Double(xs.count)) }
    let head = ["hand", "played", "mean", "p10", "p25", "p50", "p75", "p90", "crib n", "crib mean", "crib p50", "no crib n", "no crib mean", "no crib p50"]
    var rows = [head]
    for k in 0..<limit where !steps[k].isEmpty {
        rows.append(["\(k + 1)", "\(steps[k].count)", mean(steps[k]), "\(pct(steps[k], 10))", "\(pct(steps[k], 25))", "\(pct(steps[k], 50))", "\(pct(steps[k], 75))", "\(pct(steps[k], 90))",
                     "\(crib[k].count)", mean(crib[k]), "\(pct(crib[k], 50))", "\(noCrib[k].count)", mean(noCrib[k]), "\(pct(noCrib[k], 50))"])
    }
    let widths = head.indices.map { col in rows.map { $0[col].count }.max()! }
    for r in rows { print(r.indices.map { col in String(repeating: " ", count: widths[col] - r[col].count) + r[col] }.joined(separator: "  ")) }
    let n = Double(runs)
    print("runs             \(runs) · cleared \(cleared) (\(String(format: "%.0f%%", 100 * Double(cleared) / n)))" + (mode == "endless" || cap != nil ? " (reached the --hands cap)" : ""))
    let missed = endedOn.values.reduce(0, +)
    if missed > 0 {
        let after4 = endedOn.filter { $0.key > 4 }.values.reduce(0, +)
        print("missed on hand   " + endedOn.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: " · ") + " · after hand 4: \(after4) of \(missed) (\(String(format: "%.0f%%", 100 * Double(after4) / Double(missed))))")
    }
    print("hands reached    mean \(mean(reached)) · p50 \(pct(reached, 50)) · p90 \(pct(reached, 90))")
    print("total steps      mean \(mean(totals)) · p50 \(pct(totals, 50)) · p90 \(pct(totals, 90))")
    print("boards cleared   \(clears) of \(handsPlayed) hands (\(String(format: "%.1f%%", 100 * Double(clears) / Double(max(1, handsPlayed)))))")
    print("turns ended      " + reasons.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: " · "))
    print("time             \(String(format: "%.1f", Date().timeIntervalSince(started))) s")
}
