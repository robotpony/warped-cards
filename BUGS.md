# Bugs

Open bugs first. Each entry is one line: what goes wrong, then (version, who found it, date). The details go in the spec or the commit, not here.

## Open

- The maze camera can't be moved: the player should be able to zoom in and out and pan to look at other players and the board, then let the camera follow again (ui.md › Scene: Maze; maze.md › The screen › Camera) (0.24.1, Bruce, 2026-12-02)
- A key doesn't pass a wrong-suit door: once used, the walk still spends its steps on the door and ends there if it doesn't break (`Maze.swift:269` falls into the own-suit branch). maze.md says it passes; engine.md › Walking says otherwise and needs fixing too (0.24.1, door audit, 2026-12-02)
- Tapping a door with no suit explains it as "Door no suit… Only any steps wear it down… Another suit stops here" (`MazeScene.swift:551`) (0.24.1, door audit, 2026-12-02)
- The play sheet's Close a door row stays live when no passage can be closed (for example, every one ruled out by the no-retaliation rule); it greys out only for no suit or the hand's limit (0.24.1, door audit, 2026-12-02)
- A walk stopped by a door doesn't record which door stopped it: `walk.doors` gets the door only after the stop check (0.24.1, door audit, 2026-12-02)
- The status line's walk preview only ever says "hits a door", while the play sheet also says "stopped by a door", "breaks a door" and "a key gets it through" (0.24.1, door audit, 2026-12-02)
- When a mine or fire goes off on the maze, it isn't clear what happened to the bot or player: the pause card must make plain which plays were lost and why (the rule stays: a mine takes 2 or 3 random plays running over it, 6 or 7 stopping on it; Bruce, 2026-12-02) (maze.md › Hazards › On screen) (0.24.1, Bruce, 2026-12-02)
- On the maze, the End turn button under the power jokers is small and pale beside its prompt; it should run the tray's full width in a stronger, actionable colour (ui.md › Scene: Maze) (0.24.1, Bruce, 2026-12-02)
- No joker reveal: an extra card on the board shows only a toast, and the timer keeps running (ui.md › Gaps 1) (0.15.1, ui.md review, 2026-11-16)
- The left-over warning shows once per hand, not once per player ever; `warned` is never carried in (ui.md › Gaps 3) (0.15.1, ui.md review, 2026-11-16)
- A joker armed from the board can't be cancelled by tapping it again; an armed bomb bombs its own cell (ui.md › Gaps 7) (0.15.1, ui.md review, 2026-11-16)
- A failed swap or bomb target drops the board source, so the next try uses a tray joker (ui.md › Gaps 8) (0.15.1, ui.md review, 2026-11-16)
- A new game during a breakdown may put the old turn's board back when the breakdown ends; not seen yet (ui.md › Gaps 10) (0.15.1, ui.md review, 2026-11-16)
- A stuck board ending itself is recorded as reason `player`, so the feed says "You ended the turn" (ui.md › Gaps 11) (0.15.1, ui.md review, 2026-11-16)
- The Command-N menu item says "New Turn" but starts a new game (ui.md › Gaps 15) (0.15.1, ui.md review, 2026-11-16)
- The deal always deals the bot's card first, even when the bot deals (ui.md › Gaps 16) (0.15.1, ui.md review, 2026-11-16)
- With a config field missing, edge power per level falls back to 50% in the info card and chips but 10% in the breakdown (ui.md › Gaps 20) (0.15.1, ui.md review, 2026-11-16)
- The hand's info card says "The 4 cards you kept from the deal" with the Deal setting off (ui.md › Gaps 23) (0.15.1, ui.md review, 2026-11-16)

## Fixed

- A grid card's multiplier coin (such as ×1.1) disappears when the card flies up into the score breakdown; the score counts it, but the coin isn't shown (0.24.0, Bruce, 2026-12-02; fixed in 0.24.1)
- Action times in records ran on through breakdowns and info cards; game time now stops when the turn timer does (ui.md › Gaps 4) (0.15.2, ui.md review, 2026-11-16)
- The app kept its own copies of the neon colours and the breakdown pace; it now reads `palette.json` and `timing.json` (ui.md › Gaps 18, 19) (0.15.2, ui.md review, 2026-11-16)
