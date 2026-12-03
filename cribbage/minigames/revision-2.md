# Noddy Yookerspiel revision 2: the grid run

Status: draft, 2026-12-03. Bruce answered the first open questions the same day (`concept.md` › Decisions, 2026-12-03); they're folded in below. Every number is a placeholder until the simulator sets it.

## Summary

Revision 2 makes the scoring grid the whole game: a solo run of hands, each with a score target that rises as you go. Steps you score past the target pay for the shop, and the shop and prizes build your deck for the hands ahead. Miss a target and the run ends at once. Bots, the maze and multiplayer are out.

## Problem

Bruce's verdict on 0.24.1: the grid game has potential, but its pacing and stages are unclear. Today a hand is a deal, a show count, sometimes an opening bonus, sometimes a grid intro, the grid, a summary and a prize. Then the hand repeats 3 times and stops. Nothing says what a good turn is, steps lead nowhere, and the game has no arc. In the maze game, steps meant distance, and that didn't work either (`shelved/maze.md`).

The grid itself works. Tracing sets, edge power, the breakdown and power jokers are the parts that play well. What's missing is a reason for each score and a shape for the game.

## Proposal

### A hand

```
Hand 4 of 8 .................................... Target 160

  1  Deal ......... 6 cards, sort them, throw 2 to the crib
  2  The show ..... hand (and crib on crib hands) counted, as steps
  3  The grid ..... trace sets against the clock; a bar fills
                    toward the target
  4  Result ....... made it: surplus steps, prize, shop
                    missed it: the run ends at once
```

Every hand has the same four stages, in the same order, with the target on screen the whole time. That is the fix for unclear pacing: one loop, one number to beat.

- **The target** shows on the deal screen and as a bar on the grid. Passing it lights the bar; the rest of the turn is surplus.
- **Surplus is money.** Steps past the target pay for the shop. This links a hand's score to what comes next, the way the maze tried to.
- **The crib** goes by a cut each hand, as in cribbage: cut low and it's yours. Crib hands score more, so the target is set after the cut, bigger with the crib.
- **The show** still counts the hand and crib as steps toward the target. It stays because it's where cribbage skill pays first.

### A run

```
Run ............................................ 8 hands

  Hand 1  2  3  4  5  6  7  8
  A cut before each deal: crib or no crib
  Target rises each hand, bigger on crib hands; hand 8 is the last
```

A run is 8 hands (placeholder). Win by meeting every target; the run's total steps is the score to beat next time. The deck lasts the run, as it lasts the game now: made cards stay in and burned cards stay out.

Later, and not in the first build: some hands have a twist that changes one rule (no starter, a smaller grid, one suit scores nothing), shown before the deal.

### Play modes

Picked before a run (Bruce, 2026-12-03):

| Mode | Clock | Ends | Score |
|---|---|---|---|
| Timed (the default) | The grid has a clock; fast play earns time bonuses | After hand 8, or a missed target | Total steps |
| Endless | None; the stock is the limit | A missed target; targets keep rising past hand 8 | Total steps and hands reached |
| Challenges (later) | Set by the challenge | Set by the challenge | Set by the challenge |

Timed is the default, as in most games of this kind. Each mode needs its own target curve from the simulator. Endless ending on a missed target is the commander's reading of "cumulative + rounds", to confirm.

### Clearing the board

Playing every card on the board earns a clearing bonus (Bruce, 2026-12-03). It must be big enough to chase: a placeholder of at least one shop buy (20 steps), set from the simulator so that clearing is worth trading a bigger set for. It replaces the 10-step clear-board bonus in `rules.md` › Ending the turn and rewards reading the whole board, not just the best sets.

### The shop

After every hand you make, you visit the shop and pay with surplus steps and the clearing bonus. It keeps the parts of `rules.md` › 4 that build a deck: power jokers, and deck edits (clone, paint, nudge, a made card, burn a card), with the reroll and at most 3 buys. Play edits (dye, join, save) go, since they were for maze plays. Surplus you don't spend is lost, so a big hand pays off only in the shop that follows it.

### Prizes

The best set's prize tier stays (`rules.md` › Ending the turn), as a power joker for your tray. Prizes and the shop are now the only ways the run grows, so both need tuning together.

### What goes

| Stage now | Revision 2 |
|---|---|
| The opening bonus (power jokers for a big show) | Cut: a second prize system in the middle of the loop. The show still scores steps |
| The grid intro card | Cut from every run; becomes a first-run tutorial |
| Turn summary | Folded into the result: target, surplus, prize, then the shop |
| Bots' turns, the 2-bot deal | Out: the run is solo |
| 3-turn game, maze game | Replaced by the run |

## Success criteria

1. Bruce can say at any moment of a run which stage he's in and what he's aiming for, without asking.
2. A run of 8 hands takes 15 to 25 minutes.
3. Simulated runs (medium bot, 1,000 runs) clear about 1 in 3, with most failures after hand 4. The target curve comes from these runs, not estimates.
4. Shop choices change outcomes: in simulation, a shopping bot clears at least 10 points more of its runs than one that never shops (placeholder margin).

## First prototype

The beta is reworked first, then we iterate from play (Bruce, 2026-12-03):

```
Title ............................ Noddy Yookerspiel, tap to start
  (fades to)
Choose a game
  Timed ........................... the default, highlighted
  Endless ......................... no clock, targets keep rising
  Challenges ...................... shown, greyed: coming later
  (then)
The run: cut, target, deal, show, grid with the target bar, result
```

In the first prototype: the title, the game choice, and the run with the cut, targets, the target bar, the clearing bonus, the best set's prize and the run end. Targets are placeholders from simulated grid turns. Not yet: the shop, time bonuses and challenges.

## Scope

In:

- A run in the engine: targets, surplus, the cut for the crib, the clearing bonus, run end, timed and endless modes.
- `cribmaze-sim` running whole runs with `MatchBot`, to set the target curve and shop prices.
- The shop in the engine and the beta, from `mocks/shop.html` minus play edits.
- The beta's hand loop rebuilt around the four stages, with the target bar.

Out:

- The maze, pegging, duels and maze bots (shelved).
- Bots as opponents and any multiplayer (later, Bruce 2026-12-03).
- Twists, challenges, discovered cards in the shop, and badges (after the first playtest).
- The Linux port (shelved).

## Open questions

1. Time bonuses: what earns them (a fast set, a cleared board) and are they seconds or steps?
2. Endless: does it end at the first missed target? (The commander's reading.)
3. The name. Noddy Yookerspiel stays the working name (Bruce, 2026-12-03). Without the maze it plays like a gem-smash game, not an RPG; a movement layer driven by grid scores might earn a new name later.

Answered 2026-12-03 (Bruce): timed play is the default, with endless and later challenges as modes; surplus plus a significant clearing bonus pay for the shop; a cut decides the crib; a missed target ends the run; endless scores total steps and hands reached; new fixtures pause while no port is active.

## Next steps

1. Rewrite `concept.md` › A round and Phases for the run (done 2026-12-03).
2. Engine and simulator first, for the target curve; then the beta's hand loop.
