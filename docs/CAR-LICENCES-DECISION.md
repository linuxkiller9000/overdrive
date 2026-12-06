# Car licences: what we know, and the three ways out

Written 6 December 2026. Every number here comes from the per-car tables in
`cars_generic/CREDITS.md` and `cars_branded/CREDITS.md`, which now name an author, a licence
and a page for all 46 cars.

## Where it stands

- 46 cars. All 46 are identified to a Sketchfab page.
- 29 are **CC BY**: free to use, credit required, commercial use allowed.
- 17 are **CC BY-NC-SA** (16) or **CC BY-NC** (1): credit required, **no commercial use**.
  Every one of those 17 is in `cars_branded/`.
- The 16 generic cars are all CC BY. On their own they are a complete, fully credited roster.

Two things that research cannot fix from here, and both are about the branded folder:

1. **The models are republished by many accounts under different licences.** The same geometry
   appears as CC BY under one account and CC BY-NC-SA under another, and with no licence at all
   under a third. A re-uploader cannot grant a licence they do not hold, so a permissive label on
   a copy is not permission. The credits now point at the earliest publisher, which is the only
   page worth relying on.
2. **They look like game rips.** The BMW is titled "2005 BMW M3 E46 GTR - NFS Most Wanted", and
   several Ddiaz Design titles are catalogue descriptions of cars from racing games. If the
   geometry came out of a commercial game, the Sketchfab licence on it is void and the rights
   holder is the game's publisher, not the uploader. Unproven, and not settleable from here.

## What the exposure actually is

While the game is free and carries a credit line, the non-commercial term is being honoured. A
free download is not commercial use. Nothing here is breached today.

The problem is the **GPL promise**, not the current download. GPL tells every recipient they may
use and redistribute the work commercially. A non-commercial asset shipped in the same
distribution cannot honour that promise, so the two conflict for a GPL release even while the
game is free. It becomes a live breach the day the game is sold, ad-supported, bundled, or put
on a store.

Trademarks are a separate question: using a real marque in a game is a trademark matter, not a
copyright one, and no model licence settles it either way.

And it is not a defect in the game, not a reason to stop working, and not something a credit line
fixes if the rip question ever turns out to be true. In practice, for a free project, the worst
realistic outcome is a takedown of the repo or the release, not a bill.

## Option 1 - leave it

Everything stays. 46 cars, credits honest, no work.

- Costs nothing today.
- The GPL/non-commercial conflict stands as written, and the 17 branded cars would have to come
  out before anything is sold or monetised.
- If the rip question is ever answered the wrong way, the exposure is a takedown.

## Option 2 - delete `cars_branded/`

30 cars go, 16 stay, all CC BY, no non-commercial term anywhere.

Checked in the code, not assumed:

- Nothing crashes. `core/car_roster.gd` skips a folder that is not there, `race/race_manager.gd`
  says in as many words that a missing folder gives a shorter list, and the main menu's rotating
  car falls back to the built-in placeholder, because `MainMenu.gd` only hides it when the
  Aventador model loads.
- One real snag: an existing save keeps whatever car was selected. `Game.ensure_slots` only
  rewrites a path that points at the old `res://data/cars/` stand-ins, so a profile sitting on a
  branded car would try to load a missing file on the next race. One line to fix, in the same
  commit, and I would do it as part of this option.

What he loses, by class:

| class | branded | generic | after |
|---|---|---|---|
| S | 7 | 0 | **0 - the top class disappears** |
| A | 5 | 2 | 2 |
| B | 3 | 6 | 6 |
| C | 9 | 6 | 6 |
| D | 6 | 2 | 2 |

The fastest car in the game becomes a generic B-class. That is the real cost of this option: not
30 cars, but the top of the ladder.

**Cheaper version of the same option.** Only 17 cars carry a non-commercial term. Cutting just
those 17 leaves 29 cars, all CC BY, and keeps 3 of the 7 S-class (aventador, one1, p72), 2 of 5
A-class, and 10 more branded cars. Same licence position as a full delete, at half the loss.

## Option 3 - base game clean, branded set as an opt-in pak

Mechanically easy: the roster already treats `cars_branded/` as an optional folder, so a pak that
drops it in needs no code changes.

It mostly **moves** the exposure rather than reducing it. A pak on the same releases page is
still him distributing the same models under the same licence; "opt-in" changes nothing in
copyright terms, and the rip question follows the files wherever they are posted. It reduces
exposure in exactly one case: if the pak is never published by him at all, or is hosted by
somebody else who takes on the distribution. Anything he uploads under his own name carries his
exposure.

It also costs work that keeps costing: a second build target to keep in step, and a "why is half
the garage missing" question every time somebody installs the base game.

## No recommendation

These are his calls, not ours. The one thing that changed today is that every option can now be
costed, because the cars are no longer a wall of UNKNOWN.
