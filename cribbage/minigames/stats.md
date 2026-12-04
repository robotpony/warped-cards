# Crib RPG: Stats and Simulator

Status: ideation, 2026-11-14. Phase 2 of the plan in [concept.md](concept.md).

## Summary

Stats have two main jobs:

1. Balance: compare scoring curves between bots. How fast does each kind of player move through the maze, where do their steps come from, and does any strategy, seat or prize pull too far ahead?
2. Timing: how long real games, rounds and turns would take.

The engine records every event in a log from the first build. The simulator plays bot games on a modelled clock and can run at a chosen multiple of real time, such as 100x or 1000x, so we can see how long real games would last without waiting for them. Classic cribbage runs through the same engine as the baseline, so every comparison is against something measured, not remembered.

## Principles

1. Log events, not totals. Totals can be rebuilt from events, but events can't be rebuilt from totals.
2. Every event carries a time on the modelled clock, so timing comes from the same log as scoring.
3. Every game can be replayed from its seed and the players' choices.
4. The simulator and the app run the same Swift engine and write the same record format, so real and simulated games can be compared.
5. Classic cribbage is the baseline. We measure it in our own simulator before setting targets.
6. A stat earns its place by answering a tuning question. If nobody would change a rule because of it, cut it.

## Scoring curves

A scoring curve is a player's position in the maze (steps from the start along the main route) plotted over the game. We plot it against round number and against modelled time.

What we compare:

- Bot against bot: random, greedy and planning, and the same bot with different skill settings, such as how well they find sets.
- Seat against seat: dealer first or second, and seat order with 3 players.
- Rules against rules: the same bots under two rule sets (A/B), so a rule change shows its effect directly.
- Crib RPG against classic: the same bots playing classic cribbage, with points instead of steps.

What we look for:

- Spread: how far apart the curves end up, and how early a game is decided.
- Lead changes, and comebacks from behind at the halfway point.
- Where steps come from: his heels, pegging (by reason), match turns (by combo, single or multi), power levels, prizes; and steps spent on doors.
- Flat spots, where a player is stuck at a gate or bounced back, and sudden jumps from big multis or prizes.

## Timing

Each action has a modelled duration: playing a card, choosing at a fork, tracing a set, using a special joker, choosing a prize, and watching animations, including the score breakdown (the mock records real tracing times). There are two profiles to start with: human speed and bot speed (what a bot turn looks like on screen). The durations are guesses until mocks and playtests give us real ones.

From the modelled clock we report:

- Length of a game, a round, a pegging phase and a match turn.
- Waiting time: how long the human waits during bot turns.
- How match turns play out as the stock is used up: swaps, matches and steps over time, and where returns flatten. This is how we set the turn timer and card budget.

## Simulator

- Runs N games for a configuration (players, bot levels and skills, maze size, rules options, timing profile) from a base seed.
- Runs at a chosen speed against the modelled clock: 1x (real time, to watch a game play out), 100x, 1000x, or as fast as possible for bulk runs. The speed only changes how fast results arrive; the modelled times in the log are the same at any speed.
- Writes the event logs, then a report: scoring curves, timing, and each stat below with its average, its spread and a check against its target.
- Compares two configurations side by side.
- Includes classic cribbage as the control.

## Event log

One JSON Lines file per game. Each line is one event, with a sequence number, modelled time, round, player and type. The rules version is in every log, so logs from old rules don't get mixed with new ones.

| Group | Events |
|---|---|
| Game | game_start (seed, players, bot levels, maze size, timing profile, rules version), round_start, game_end (winner, positions) |
| Deal | deal, discard (kept, thrown), cut, heels |
| Pegging | card_played, peg_score (reason, points, scoring card), go |
| Maze | step, fork_choice (options, choice), gate (suit, passed, bounced, stopped), prize_cell, fog_reveal |
| Match | turn_start (rules version, hand, crib, starter, stock size), score (cards, single or multi, combos, steps, power bonus), trace_no_score, swap, bomb, arm and disarm, prize_won, best sets left on the board, turn_end (reason: timer, budget, empty stock or player) |
| Prizes | prize_won (source, tier, kind), prize_placed (deck or player layer), prize_used |

## Mock playtests

The match turn mock saves every finished turn, from people and from its bot, as one JSON line: the rules version, settings, hand, crib, starter, their classic count, every set scored and the totals. Runs are copied or downloaded from the mock and kept in [playtests](playtests/README.md).

The goal is graphs, not just tables: steps per turn for each run over time, grouped by rules version and settings, showing the min, max and spread. That shows whether a rule change narrowed the range or only moved the mean, and how far people sit below the bot. Runs from different rules versions MUST NOT be pooled.

## Other stats

These back up the curves with specific checks.

| Question | Stat |
|---|---|
| Is the game the right length? | Hands per game (target 5 to 13); modelled time per game |
| Is it fair by seat? | Win rate by seat and by first dealer |
| Is the match turn too strong or weak? | Match steps vs pegging steps per round; sets, singles and multis per turn; steps lost to doors |
| Does the hand still matter? | Link between a hand's classic value and its match-turn steps; how often the best discard differs from classic's |
| How much does finding sets matter? | Best sets available vs found, by player and bot level; steps left on the board |
| Is the maze working? | Branch choices, gate bounces and steps lost, steps spent on doors, prize cells reached |
| Are prizes balanced? | Prizes per game by tier and source; win rate by prizes held; how often deck prizes help someone else |
| Is the reach joker too strong? | See Reach joker below |

### Reach joker

The reach joker (match rules r19) raises the hand size, the cards a set can pick, for a while. Its odds are in `rules.json` › `specials.reach`; each turn record holds what it rolled and what it led to:

- Events: `reach` (id, cards, seconds, new hand size) and `reach_over` (id, hand size after). A score between them was made under the reach, and its positions show how many cards it picked.
- Turn totals in `turn_end`: `reaches`, `reachCards` and `reachSeconds` (sums of what was rolled), `reachScores`, `reachSteps` and `reachBest` (sets scored while a reach was in effect), and `bigScores` and `bigSteps` (sets that picked more than `maxSet`).

Graph, by rules version and by player or bot level, against the odds in force:

1. Steps per turn and prize tiers, with and without reaches used.
2. Steps from sets scored under a reach, as a share of the turn's steps.
3. Steps per set by cards picked (2 to 6), to show what a bigger hand is worth.
4. When in the turn a reach is played (seconds in, stock left) and how much of its time is used.

`cribmaze-sim run --reach early` has bots play a reach as soon as they hold one; `--reach stuck` (the default) only when no set scores. The two bound what a person might do. The first runs, on 2026-11-15, are in `concept.md` › Decisions.

### Discard hints

Each turn record from the beta has a `deal`: the 6 dealt, the 2 thrown, the bot's throw, the starter, the hint shown (its principle and cards, whether it was asked for, and when), and how long the pick took. To test the principles, compare the grid steps of turns where the player followed the hint's principle with turns where they didn't, and turns with a hint against turns without one (hints off, or thrown before the pause).

## Targets

Set 2026-11-15 (concept.md › Decisions). A hand is one round: one deal, with every stage played once.

- Game length: a typical game runs 5 to 13 hands. At least 90% of games between medium bots SHOULD end in that range (a starting figure, to revisit with playtests). The maze's size, circular paths and gates are the dials.
- No seat wins more than a few points above a fair share (50% with 2 players, 33% with 3).
- Pegging moves the tokens and grid points work the maze (gates, switches, shifts). Neither SHOULD decide a game alone: a player who wins every grid but pegs worse SHOULD NOT always win, and the reverse.
- Prizes SHOULD change results often enough to matter, but a player with no prizes SHOULD still be able to win.
- Classic cribbage stays the baseline for pegging and hands, measured in our own simulator. It no longer sets the game's length.

## Run targets

Set 2026-12-03 for revision 2's first prototype (rules r29, `rules.json` › run), from `cribmaze-sim grid-run`: the medium bot in the player's seat, its classic keep, a person's pace (4 s an action), 1,000 runs from seed 1. Placeholders until people play them.

A target is `start` + `rise` × (hand − 1), plus `cribUplift` on a hand with the crib. The aim (Bruce, 2026-12-03): a timed run clears about 1 run in 3, with most misses after hand 4.

| Hand | Mean steps | p10 | p50 | p90 | With the crib, p50 | Without, p50 | Timed target (no crib, crib) |
|---|---|---|---|---|---|---|---|
| 1 | 226 | 181 | 223 | 275 | 235 | 206 | 125, 150 |
| 2 | 249 | 190 | 239 | 314 | 255 | 223 | 156, 181 |
| 4 | 306 | 216 | 282 | 408 | 300 | 266 | 218, 243 |
| 6 | 374 | 243 | 332 | 541 | 361 | 307 | 280, 305 |
| 8 | 462 | 282 | 401 | 700 | 431 | 374 | 342, 367 |
| 12 | 632 | 360 | 550 | 1,027 | 580 | 516 | endless only |
| 16 | 870 | 447 | 748 | 1,506 | 781 | 690 | endless only |

A hand's steps rise as the run goes on, because made cards stay in the deck and power jokers carry. The spread widens just as fast: some decks snowball.

| Curve (start, rise, crib) | Mode | Cleared | Misses after hand 4 | Hands reached, p50 and p90 |
|---|---|---|---|---|
| 160, 20, 30 | timed | 37% | 41% | 6, 8 |
| 130, 30, 30 | timed | 31% | 64% | 6, 8 |
| **125, 31, 25** (chosen) | timed | 32% | 69% | 7, 8 |
| 120, 32, 30 | timed | 30% | 69% | 6, 8 |
| 125, 31, 25 | endless | 12% reach hand 30 | 76% | 7, 30 |
| **125, 35, 25** (chosen) | endless | 6% reach hand 30 | 68% | 6, 13 |
| 125, 40, 25 | endless | 3% reach hand 30 | 54% | 5, 9 |

Limits:

- At 4 s an action, the bot never runs out the 180 s clock: its turns end on a cleared board (78% of hands) or when no sets are left. So timed and endless play the same for the bot, and endless only differs by having no hand limit. A person is slower and will feel the clock; the targets need play to check.
- About 6% of endless runs snowball past hand 30; endless may need a steeper rise later in the run.
- One bot level and one keep strategy. Weak and strong bots aren't measured yet.

## App telemetry

Decided 2026-11-14, revised the same day: only the beta app records games ([ARCHITECTURE.md](../../ARCHITECTURE.md) › GameRecord). Release builds don't record or send logs. A later idea is to send only a game's seed, config and actions, since seeded shuffles let a game be rebuilt from them (`ARCHITECTURE.md` › Later ideas); if that's ever taken up, these rules apply:

- Sending MUST be opt-in and off by default.
- Logs MUST NOT contain personal details: no names, contacts or device identifiers, only a random install ID.
- The player SHOULD be able to see what's sent and turn it off at any time.
- Real logs use the same format as the simulator's, so their timings can replace our guessed durations.

## Open questions

1. What are good starting durations for human actions? Mocks and early playtests could give us real ones.
2. How long should a bot's match turn take on screen: played out in full, sped up, or skippable?
3. Which bot is the reference opponent for tuning: greedy or planning?
4. How many games per configuration is enough? A first guess is 10,000; the spread of results will tell us.
