# Crib RPG revision 2: the grid run

Status: draft for Bruce, 2026-12-03. Nothing here is decided beyond the direction in `concept.md` › Decisions (2026-12-03). Every number is a placeholder until the simulator sets it.

## Summary

Revision 2 makes the scoring grid the whole game: a solo run of hands, each with a score target that rises as you go. Steps you score past the target pay for the shop, and the shop and prizes build your deck for the hands ahead. Miss a target and the run ends. Bots, the maze and multiplayer are out.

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
                    missed it: the run ends
```

Every hand has the same four stages, in the same order, with the target on screen the whole time. That is the fix for unclear pacing: one loop, one number to beat.

- **The target** shows on the deal screen and as a bar on the grid. Passing it lights the bar; the rest of the turn is surplus.
- **Surplus is money.** Steps past the target pay for the shop. This links a hand's score to what comes next, the way the maze tried to.
- **The crib** goes to you every other hand. Crib hands score more and carry a bigger target, which gives the run a rhythm of small and big hands.
- **The show** still counts the hand and crib as steps toward the target. It stays because it's where cribbage skill pays first.

### A run

```
Run ............................................ 8 hands

  Hand 1  2  3  4  5  6  7  8
  Crib       x     x     x     x
  Target rises each hand; hand 8 is the last
```

A run is 8 hands (placeholder). Win by meeting every target; the run's total steps is the score to beat next time. The deck lasts the run, as it lasts the game now: made cards stay in and burned cards stay out.

Later, and not in the first build: some hands have a twist that changes one rule (no starter, a smaller grid, one suit scores nothing), shown before the deal.

### The shop

After every hand you make, you visit the shop and pay with surplus steps. It keeps the parts of `rules.md` › 4 that build a deck: power jokers, and deck edits (clone, paint, nudge, a made card, burn a card), with the reroll and at most 3 buys. Play edits (dye, join, save) go, since they were for maze plays. Surplus you don't spend is lost, so a big hand pays off only in the shop that follows it.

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

1. Does the timer stay? With a target, the clock is the pressure; a card budget (the stock as the resource) is the other choice, and would make the run calmer.
2. Is surplus the only currency, or do prizes also pay? One currency is simpler.
3. Who deals the crib hands: always you every other hand, or a cut? The proposal says every other hand, for rhythm.
4. Does a missed target end the run, or cost a life (say 2 misses a run)? Ending at once is clearer; lives are kinder for a first playtest.
5. Do the written-to-port rules (spec and fixture in every commit) stay while revision 2's design moves fast? The port is shelved, so the cost buys nothing for now. Keeping `engine.md` and `ui.md` true is still worth it; fixtures for every change may not be.
6. Name: is it still Crib RPG once the maze and pegging are gone?

## Next steps

1. Bruce answers the open questions, or marks this draft up.
2. Record the decisions in `concept.md` › Decisions and rewrite `concept.md` › A round and Phases for the run.
3. Engine and simulator first, for the target curve; then the beta's hand loop.
