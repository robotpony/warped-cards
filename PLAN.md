# PLAN.md

The tracker for Warped Cards' work, phase by phase. Each item is one line that points at its spec.

Where things live:

- **Concept, decisions and learnings for each game:** the game's `concept.md` (Crib RPG: [cribbage/minigames/concept.md](cribbage/minigames/concept.md)).
- **Player-facing rules:** the game's `rules.md`. **Stats and the simulator:** `stats.md`.
- **Mocks and their findings:** `mocks/README.md`. **Playtest data and plans:** `playtests/`.
- **Small next tasks:** [TODO.md](TODO.md). **Bugs:** [BUGS.md](BUGS.md). **Changes:** [apps/apple/CHANGELOG.md](apps/apple/CHANGELOG.md) (the Mac app), [CHANGELOG.md](CHANGELOG.md) (spec).

Phases are Crib RPG's, as in its concept doc's Plan section. Two tracks run side by side: design (rules and mocks) and engine (spec, Swift engine, simulator). The Mac beta app follows the engine; iOS comes after it. How the code fits together: [ARCHITECTURE.md](ARCHITECTURE.md).

A game, as decided 2026-11-15: title, menu, start, cut for first dealer, then hands (deal, scoring grid, shop, pegging on the maze) until a player exits the maze, in 5 to 13 hands (`concept.md` › Decisions). The maze is shelved (2026-12-03), so revision 2 will redefine this.

Next: revision 2, the grid game as a solo run with rising score targets, the shop and deck building; no multiplayer yet (Bruce, 2026-12-03). Draft: [revision-2.md](cribbage/minigames/revision-2.md); first the beta prototype (› First prototype). The maze and the Linux port are shelved: [shelved/](shelved/README.md).

## Done

- Phase 1 · Rules draft: rules drafts 1 to 5, now match rules r23 (`cribbage/minigames/rules.md`)
- Phase 2 · Stats and simulator ideation: scoring curves, timing, event log, telemetry, mock playtests (`stats.md`)
- Phase 3 · Mocks: cards, the match turn (frozen at r16), breakdown, effects, jokers v3 and joker reveals (`mocks/README.md`)
- Phase 4 · Engine spec: match turn, the game, classic cribbage baseline, config files and shared fixtures (`engine.md`, `config/`, `fixtures/`)
- Phase 5 · Swift engine, so far: foundations, classic counting, match turn rules in Swift, bots and `cribmaze-sim` (`ARCHITECTURE.md` › A, B, D)
- Phase 6 · Maze walk mock v1 and the maze tiles style guide (`mocks/maze-walk.html`, `mocks/maze-tiles.html`)
- Phase 6b · Deal and discard screen with a principle hint; deck edits, first cut: made cards stay, the burn joker, the deck shown (`engine.md` › The game)
- Phase 7 · First tuning passes: prizes and edge power from r16 to r22, and hand flushes in r18 (`concept.md` › Decisions, 2026-11-15)
- Phase 10 · Swift app: architecture agreed; Mac beta (Noddy Yookerspiel) with breakdown playback, card movement, the score's flight to the step count, the clock, hints, and signed, notarized release builds (`ARCHITECTURE.md` › E, `RELEASING.md`)

## Phase 5 · Swift engine and simulator

- [x] GameRecord: records, replay, counts; next, before more deck edits (`ARCHITECTURE.md` › C, 0.15.0)
- [ ] Classic cribbage hands, pegging and bots in Swift (`ARCHITECTURE.md` › D)
- [ ] Bots that burn, and bots' grid turns that change the deck (`rules.md` › Match turns)
- [ ] Stats reports and graphs, hands per game first (`stats.md` › Targets)

## Phase 6 · Prizes and shop

- [ ] Power slots: how many, and how you get more (`concept.md` › Open questions)
- [ ] Shop mock, after the scoring grid, started 2026-11-17 alongside the maze build: what you pay with, what's for sale (`rules.md` › 4. The shop)
- [ ] Transitions between mini games, and bonus effects (`concept.md` › Transitions and effects)


## Phase 6b · Game flow and deck building

- [ ] Title, menu and start, and the cut for first dealer (`concept.md` › A round)
- [ ] More deck edits: paint, nudge, clone, forge, merge, badges (`mocks/joker-inventory.html`)
- [ ] Grow the joker inventory and pick the first chips and new jokers to build (`mocks/joker-inventory.html`)
- [ ] Jokers dealt into a hand: wild, with a power each (`rules.md` › A joker dealt into a hand)
- [x] Bots' grid turns as a sequence of results before yours, hands face down (`rules.md` › Match turns) (0.23.1; both bots from 0.24.0)

## Phase 7 · Tuning

- [ ] Playtest the grid (phases 5b to 5e), then prototype the shop, then the cut and the bots' turns (`concept.md` › Phases, Bruce 2026-11-17; the maze is shelved)
- [ ] Tune with simulation and playtests until the numbers hold up (`stats.md` › Targets)
- [ ] Playtest r26 at its current edge power (25% of steps, was 52%), then add tools that raise scores rather than retuning it (Bruce, `concept.md` › Decisions, 2026-11-17)
- [ ] Retune prizes and made multipliers for a game of hands; later hands score more as the deck builds (`concept.md` › Decisions, r23)
- [ ] Balance the reach joker: it dominates when used at once (`concept.md` › Decisions, 2026-11-15)
- [ ] Design what else raises the pick limit for a while: combos, prizes (`engine.md` › Pick limit)
- [ ] Tune bot levels so medium scores like a person (`playtests/plan.md`)
- [ ] Tune the stuck-board grace (25 s) and hints from playtests (`rules.md` › Ending the turn)
- [ ] Prove or drop each discard principle, the flush one first (`config/hints.json`)

## Phase 8 · Face-card art

- [ ] Full graphics for J, Q and K (letters until then)

## Phase 9 · Card backs

- [ ] More backs (crosshatch until then)

## Phase 10 · Swift app

- [ ] First human playtest of the beta, a whole game (`playtests/plan.md`; its scope waits on revision 2)
- [ ] Publish the first release on GitHub, after the first playtest (`RELEASING.md`)
- [ ] Joker reveals, and the begin and end effects, in the beta (`ARCHITECTURE.md` › Effects)
- [ ] More hints: an idle player, a missed set, a joker never used (`apps/apple/Shared/Hints.swift`)
- [ ] Beta tools: records, replay, stats, animation lab, tuning; after GameRecord (`ARCHITECTURE.md` › F)
- [ ] The rest of a round: the shop and whatever revision 2 puts after the grid, as each design settles (`ARCHITECTURE.md` › G)
- [ ] iOS, and TestFlight for sharing the beta (`ARCHITECTURE.md` › H)
