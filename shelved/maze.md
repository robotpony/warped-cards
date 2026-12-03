# Shelved: the maze

Shelved 2026-12-03 by Bruce, after playing 0.24.1. Revision 2 focuses on the grid game.

## Why

From Bruce's playtest and the commander's review (2026-12-02 and 2026-12-03):

- It looks good, and the mechanics are interesting, but it isn't working as play.
- It's too big. A 900-step golden path means each step counts for little, and movement doesn't feel like real movement.
- Walks mostly play themselves: junction arrows choose the way, so the only real choice is which play to spend. Doors, suits, junctions and hazards add bookkeeping more than decisions.
- The maze turns points into distance, which a pegboard already does. Bruce's view: the mechanic itself may be wrong, not just its numbers.
- It's fragile. In Bruce's game (seed 650918), he closed a ♣14 door on a bridge passage, the only way out of the start area, and Bot 1, with no ♣ plays, no bomb and no key, spent every play of hand 1 against it.
- The scale problem (grid turns score far more steps than a route is long) was seen on 2026-11-14 and deferred; the mock's tuning then aimed at bot stats (hands per game) rather than feel.

## Where its pieces are

The code and specs stay where they are, since they're built and tested; this doc only takes the maze off the plan.

- Design: `cribbage/minigames/maze.md` (the build handoff), `rules.md` › 5 and Moving through the maze, `concept.md` › The maze walk and Decisions (2026-11-14 to 2026-11-17).
- Engine: `engine/swift/Sources/CribMaze/Maze*.swift`, `engine.md` › The maze, `config/maze.json`, `config/bots.json` › maze, `fixtures/mazes.json`, the maze golden records in `fixtures/records/`.
- App: the beta's maze scene (`ui.md` › Scene: Maze), on by default as of 0.24.1 (Settings › Game › Maze game). Whether to turn it off by default is still to decide.
- Mocks: `mocks/maze-board.html` (v12), `mocks/maze-walk.html`, `mocks/maze-tiles.html`, `mocks/maze-retro.html`, `mocks/maze-sets.js`. Research: `maze-inspiration.md`.

## Plan items taken off PLAN.md

From Phase 6 (the maze, prizes and shop):

- [ ] The maze, more of a board game: circular paths, gates, switches, shifts, sized for 5 to 13 hands (`concept.md` › The maze)
- [ ] Gates: what opens each (points, suits, special jokers) and where they go (`rules.md` › Moving through the maze)
- [ ] Spending grid points on gates, switches and shifts (`concept.md` › Decisions, 2026-11-15)
- [ ] Special jokers played during pegging on the maze (`rules.md` › Moving through the maze)
- [ ] Pegging on the maze mock, with grid power multiplying pegging (`rules.md` › 5. Pegging on the maze)
- [ ] Prize cells, and the prize pick mock: where a prize goes, badges (`concept.md` › Deck building and prizes)
- [ ] Maze generator, traps and fog (`concept.md` › The maze)

Phase 6a (the maze in the beta), all built by 0.24.0 except the last:

- [x] The game as hands until a token reaches the goal, capped at `game.maxHands` (15), with 1 to 3 players (engine 0.22.1)
- [x] Bots' grid turns off screen with `MatchBot`, their own power jokers, and a summary (0.22.1; shown before your grid turn from 0.23.1)
- [x] Classic pegging scoring in Swift for duels, checked against `fixtures/pegging.json`
- [x] `config/maze.json`, and the maze generator in the engine, with a fixture per seed
- [x] Plays from the round's sets, turns, walking, doors, switches and closing, as engine actions and events
- [x] Power jokers on the maze, fire and mine hazards, stars
- [x] Stuck: the stir and duels, stuck and landing, with classic pegging
- [x] Maze bots and `cribmaze-sim` whole games (engine 0.22.7)
- [x] The beta's maze scene (0.23.0)
- [ ] A round in the beta: deal, scoring grid, then the maze, until a token reaches the goal; then playtest (`playtests/plan.md`). Plays end to end since 0.23.0; Bruce's first look was 2026-12-02

From Phase 5, Phase 7 and Phase 10:

- [x] The game as hands until a player exits the maze, replacing the 3-turn game (done in Phase 6a)
- [ ] Prototype pegging on the maze with the maze walk (part of Phase 7's first item)
- [ ] Simulate grid power carrying into pegging (`rules.md` › 5. Pegging on the maze)
- [ ] The maze and pegging on it in the beta (part of Phase 10's "The rest of a round")

Also from TODO.md:

- [ ] Shoot maze reference images and motion films into `docs/images/reference/` with `--maze` snapshots and `--frames` (ui.md › Beta-only tools), and add them to `reference.sh` (`@apple-ui`, 2026-11-17)

## Open bugs taken off BUGS.md

All found 2026-12-02 on 0.24.1.

- The maze camera can't be moved: the player should be able to zoom in and out and pan to look at other players and the board, then let the camera follow again (Bruce)
- A key doesn't pass a wrong-suit door: once used, the walk still spends its steps on the door and ends there if it doesn't break (`Maze.swift:269` falls into the own-suit branch). maze.md says it passes; engine.md › Walking says otherwise (door audit)
- Tapping a door with no suit explains it as "Door no suit… Only any steps wear it down… Another suit stops here" (`MazeScene.swift:551`) (door audit)
- The play sheet's Close a door row stays live when no passage can be closed; it greys out only for no suit or the hand's limit (door audit)
- A walk stopped by a door doesn't record which door stopped it: `walk.doors` gets the door only after the stop check (door audit)
- The status line's walk preview only ever says "hits a door", while the play sheet also says "stopped by a door", "breaks a door" and "a key gets it through" (door audit)
- When a mine or fire goes off, it isn't clear what happened to the bot or player: the pause card must make plain which plays were lost and why. The rule stays as it is (Bruce)
- The End turn button under the power jokers is small and pale beside its prompt; it should run the tray's full width in a stronger colour (Bruce). The same button may matter wherever the tray reappears

## Open design questions at shelving

- Closing a door on a bridge (the only way to the goal for a token behind it): allow it, forbid it as the switch rule forbids cutting a cell off (the commander's recommendation), or let any suit wear such a door down. Not decided.
- A bot whose every walk would stop dead still spends its plays walking; it should flip switches or close doors instead.
- The stuck duel only runs at the next hand's maze start, so a trapped player waits out the rest of the hand.
- `maze.md` › Open questions 1 to 6 (minimum closed-door strength, wrong-suit stops, plays per round, landing-duel cost, game length, hazard count).
