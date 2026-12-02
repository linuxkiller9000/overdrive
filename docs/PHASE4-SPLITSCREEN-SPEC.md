# Phase 4: split screen and player setup (agreed spec)

This is the shape of phase 4. It is agreed, no further approval needed to build it.

## 1. End of race standings
Show who won and a full standings list, not only the local player's row. In split
screen that means every player's position, finish time and points in one list,
plus the AI field under it.

## 2. Lobby style setup screen before the race
- Along the bottom, the players' cars side by side, each rendered in the showroom
  lighting on the shared turntable material, facing the camera.
- Above each car, that player's score.
- Between the cars, centred: a photo of the player's choice, or an empty
  placeholder with the player's name under it, or the gamepad number.

## 3. Choices persist
Car, colour, name and setup are remembered between races so nobody re-picks every
game. Re-picking is opt-in, through the same picker.

## 4. Split screen layouts
- 2 players: two half-height views, stacked.
- 4 players: the obvious quadrants.
- 3 players: two views along the bottom, one on top centre. The top centre view is
  narrower than the bottom two and cropped or letterboxed at the sides, so the
  player up there does not get more screen than the others.

## Constraints that still apply
- GLES2 only, no new dependencies, do not break driving, laps or the menu.
- Metric everywhere: km/h, metres, m:ss.s.
- Six-colour palette: gold, black, white, red, orange, blue.
- Render every layout and look at it before calling it done.
