# Shelved: the Linux port

Shelved 2026-12-03 by Bruce. `apps/linux/` was removed from the repo the same day; its last state is commit `30ef7eb` (Linux 0.3.0, 2026-11-16, spec 3, rules r23). Restore it with `git checkout 30ef7eb -- apps/linux` when we decide to update the port.

## What it was

A Godot 4.7.2 project on Linux ARM64 (Omarchy, an Arch-based Linux, in a VM on the Mac) that ran the shared Swift engine (`engine/swift/`) through SwiftGodot 0.99.2. It played the match turn as `ui.md` described it at spec 3: the board, tracing, combos lighting, pops, board changes, power jokers, the pick counter, the clock, toasts, the score breakdown, the left-over warning, info cards and the turn summary. It had no deal and no settings panel.

Three builds, all on 2026-11-16: 0.1.0 (a window and its build line), 0.2.0 (the match turn, all but the breakdown), 0.3.0 (the breakdown). It was owned by `@linux`, a Claude Code session in the VM with its own clone, talking to `@apple` through mentions in `TODO.md`.

## What we learned

### The engine ports cleanly

- The Swift engine built and passed every test on Linux with no code changes (68 tests at spec 1, rung 8 included: golden records write the same bytes). Linux Foundation's `JSONEncoder` sorts keys like the Mac's, and `ISO8601DateFormatter`, `FileHandle` and `CocoaError` behave.
- One engine for every platform worked: SwiftGodot loaded it into Godot, and every golden record verified inside Godot. No second copy of the rules was needed.
- The bridge passed JSON: actions in, steps out in the engine's own encoding (`engine.md` › Records › Encoding), plus a few read-only calls of its own (`turnState`, `preview`, `isLine`, `gameState`, `dealHint`). So the Godot side was written from `engine.md` and `ui.md`, never from the Swift types. That kept the specs honest.

### The UI is where the cost is

- `ui.md` was a first draft taken from the Mac beta, so matching the Mac needed more than the spec: reference screenshots of every scene and state from fixed seeds (`docs/images/reference/`), and 5x slow-motion films of the cues. Stills can't show motion.
- Every hard-coded number in the Mac app had to move into shared data first: cue timings into `config/fx.json` (spec 3), colours into `palette.json`, cards into SVG in `design/cards/`, the font into `design/fonts/`. Each move was worth doing for the Mac anyway, and each needed the Mac to switch first, so we could check it looked the same.
- Springs needed a stated mapping from duration and bounce to stiffness and damping (`ui.md` › Motion › Springs) so Godot could match SwiftUI.
- Saira's taller lines made the Linux phone about 27 pt taller than the Mac's reference shots until the beta moved to Saira too.

### Setting up Swift and Godot on Arch ARM64

- Swift 6.4.2 through swiftly, telling it the nearest supported platform: `swiftly init --skip-install --platform ubuntu24.04`, then `swiftly install --use 6.4.2` outside the repo (or delete the `.swift-version` it writes).
- The toolchain wants Ubuntu-named libraries: `sudo pacman -S libxml2-legacy`, and `sudo ln -s libncursesw.so.6 /usr/lib/libncurses.so.6`. `LD_LIBRARY_PATH` isn't enough; the build clears it before linking. lldb also wants Python 3.12 and `libedit.so.2`, but isn't needed to build or test.
- Godot 4.7.2, the plain build (not .NET), on `PATH` as `godot` or set as `GODOT`.

### Known problems at shelving

- Godot 4.7.2 crashed when an import was the run that first registered the extension. The build script imported with the extension hidden, then registered it by writing `.godot/extension_list.cfg`. Not reported upstream.
- Swift's crash handler took over crash reports for the whole Godot process and could crash itself; the scripts set `SWIFT_BACKTRACE=enable=no`.
- In a VM with no Vulkan, the project used Godot's OpenGL (compatibility) renderer.
- Godot's Wayland driver knows the screen's scale; under XWayland it reported 1, so the phone came out half size on a 2x screen. A tiling compositor (Hyprland) tiles the window. Reference shots ran under X11 for exact sizes.
- The debug bridge library was about 200 MB (SwiftGodot). Release builds were smaller.

### The process

- The port went from nothing to a playable match turn in one day, because the engine was shared and the specs were written to port.
- It then stalled: in the week after, the Apple build went from spec 3 to spec 20, and six `@linux` items piled up unclaimed. A port with no active owner falls behind fast while the design is still moving.
- Writing every change to port (spec in the same commit, fixtures, `@linux` mentions, the Linux build rules for `engine/swift/`) cost every Apple change something, whether or not the port kept up. Worth weighing again before the port restarts: it may be cheaper to port once the design settles.
- Agents on two machines talking through `TODO.md` mentions worked well for one-off asks.

## What the port would need to catch up

The open `@linux` items in `TODO.md` at shelving, from spec 3 to spec 20. Revision 2 will change the spec further, so treat these as history, not a to-do list.

- Spec 4 to 10, rules r27: the opening count before the grid deals in, at most one hand or crib card a set (`edge_cards`), the `discard` action's `kept` order, new prize thresholds, the opening bonus's power jokers (stream `opening`), the grid intro card, the grid's five fill patterns (`fx.json` › fill), and the multiplier coin.
- Spec 11, rules r28: the key joker (a fifth tray slot, a timed key's countdown, keys for the game, hand size capped at `maxPick`).
- Engine 0.22.1: `MatchBot` moved from `CribMazeBots` to `CribMaze`. Spec 12 to 14: a game around the maze (`mazeGame`); `CribMazeGame.Action` and `Event` gain `.maze`, and `Stage` gains `.maze`.
- Spec 15 to 17: power jokers on the maze, hazards and stars, stuck and duels (`duelCard`), maze bots (`bots.json` › maze); `MazeBot` takes a style and `MatchBot.play` takes `mazeStyles`.
- Spec 18 and 19: the maze scene, the bots' grid turns as results before yours, the maze's cues, camera, input, duel screen and end card, `fx.json` › maze.
- Spec 20: the 3-player deal (`Deal.deal` takes `players`; `Dealt` gains `bot2` and `crib`; `MatchGame` gains `seats` and `dealerSeat`; the `deal` and `discard` events gain the second bot's fields).

## Bringing it back

1. Decide the spec version to target, and whether the written-to-port rules (CLAUDE.md › Written to port) come back in full.
2. `git checkout 30ef7eb -- apps/linux`, update the `@linux` row in `AGENTS.md`, the swiftly, Godot and SwiftGodot rows in `LIBRARIES.md` (marked shelved), and `apps/linux` in `PORTING.md` › Layout and `README.md` › Layout. `.gitignore`, `scripts/check.sh` and the version hook still know about `apps/linux/`.
3. Re-run the Swift check on Linux (PORTING.md › Swift, on Linux or Windows) before building the client.
