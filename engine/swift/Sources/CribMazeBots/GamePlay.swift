// A bot playing a whole game in the player's seat, step by step, as the simulator and the tests run
// it: each deal it keeps its best classic hand, then plays the match turn. A reach ends after
// `reachActions` of its actions (about 20 s at a person's pace), and its dice start again each hand
// from the hand's seed, both as `cribmaze-sim game` has them, so the two play the same games.
import CribMaze
import GameKit

extension MatchBot {
    /// Plays `run` to the end of the game. Every step, the opening one aside, goes to `onStep`.
    /// The game clock moves on `msPerAction` per action. The bot draws from `dice`, its own.
    /// `timed`: a grid turn with its timer on ends (`timeUp`) once its actions have taken the
    /// timer's seconds at `msPerAction` each, as a person at that pace would run out of time.
    public func play(_ run: inout GameRun<CribMazeGame>, options: CribMazeGame.HandOptions, dice: inout Dice, msPerAction: Int,
                     reachActions: Int = 5, mazeStyles: [String] = [], timed: Bool = false, onStep: (Step<CribMazeGame>) throws -> Void) throws {
        var clock = 0, acted = 0, ends: [Int: Int] = [:]
        func send(_ a: CribMazeGame.Action, by player: PlayerID?) throws {
            clock += msPerAction
            let step = try run.send(a, by: player, clockMs: clock)
            try onStep(step)
            for e in step.events { if let (id, _) = e.matchEvent?.startedReach { ends[id] = acted + reachActions } }
        }
        while run.result == nil {
            let s = run.state
            switch s.stage {
            case .ready, .handOver:
                acted = 0; ends = [:]
                dice.reseed(s.game.turnSeed)
                try send(.startHand(options), by: seat)
            case .dealing(let dealt, _, _):
                // A bot lays its 4 kept cards along the hand row in card ID order (r24).
                let keep = Deal.classicKeep(dealt.player, scoring: s.config.files.rules.scoring)
                try send(.discard(thrown: keep.thrown.map(CardRef.init), kept: keep.keep.sorted { $0.id < $1.id }.map(CardRef.init)), by: seat)
            case .playing(let t):
                let limit = t.config.rules.match.timerSeconds * 1000
                if timed, limit > 0, acted * msPerAction >= limit {
                    try send(.match(.timeUp), by: nil)
                    continue
                }
                acted += 1
                try send(.match(choose(t, dice: &dice)), by: seat)
                for (id, end) in ends.sorted(by: { $0.key < $1.key }) where end <= acted {
                    guard case .playing = run.state.stage else { break }
                    ends[id] = nil
                    try send(.match(.reachOver(id: id)), by: nil)
                }
            case .maze:
                guard let m = s.maze, let seat = m.duel.map({ $0.seats[$0.peg.turn] }) ?? m.turn else { return }
                // Each seat's maze style (bots.json › maze), balanced when not given.
                let id = seat < mazeStyles.count ? mazeStyles[seat] : "balanced"
                guard let bot = MazeBot(config: s.config.files, style: id) else { throw IllegalAction("no maze bot style \(id)") }
                try send(.maze(bot.choose(m)), by: seat)
            case .over: return
            }
        }
    }
}
