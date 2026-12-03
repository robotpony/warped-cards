# Crib RPG revision 2: the grid run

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

The timer is a game option, set before a run (Bruce, 2026-12-03):

- **Timed play:** the grid has a clock, and fast play earns time bonuses.
- **Untimed play:** no clock; the stock is the limit. An easy mode, and the base for an endless mode later.

Each mode needs its own target curve from the simulator.

### Clearing the board

Playing every card on the board earns a bonus, or each card left at the end of a hand costs (Bruce, 2026-12-03; which one is open). It replaces the clear-board bonus in `rules.md` › Ending the turn and rewards reading the whole board, not just the best sets.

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

## Scope

In:

- A run mode in the engine: targets, surplus, the crib every other hand, run end.
- `cribmaze-sim` running whole runs with `MatchBot`, to set the target curve and shop prices.
- The shop in the engine and the beta, from `mocks/shop.html` minus play edits.
- The beta's hand loop rebuilt around the four stages, with the target bar.

Out:

- The maze, pegging, duels and maze bots (shelved).
- Bots as opponents and any multiplayer (later, Bruce 2026-12-03).
- Twists, discovered cards in the shop, and badges (after the first playtest).
- The Linux port (shelved).

## Open questions

1. Clearing the board: a bonus for playing every card, or a cost for each card left? A cost per card is felt on every hand; a bonus only when it's earned.
2. Which mode is the default: timed or untimed? And how big are time bonuses?
3. Endless play: how does it end, and what does it score? (`concept.md` › Later ideas has the same question for the maze.)
4. The name. Without the maze it plays like a gem-smash game, not an RPG. A movement layer driven by grid scores (match-3 RPG hybrids do this) might earn the RPG back; that's a design question for after the first run plays.

Answered 2026-12-03 (Bruce): the timer is a mode; surplus plus a clearing bonus pay for the shop; a cut decides the crib; a missed target ends the run; new fixtures pause while no port is active.

## Next steps

1. Bruce answers open questions 1 and 2, or marks this draft up.
2. Rewrite `concept.md` › A round and Phases for the run.
3. Engine and simulator first, for the target curve; then the beta's hand loop.
