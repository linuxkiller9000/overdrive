# Kenney Car Kit: a decision aid, not a migration

**STATUS: REJECTED as a car swap, 6 December.** The 14.1x triangle saving is real and it does not buy
enough: scaled to the same length the kit's bodies are 2.3-2.5 m wide and 2.1-2.3 m tall against the
roster's 1.63 x 1.09, so a Kenney van sits on the racing line half again as wide and twice as tall as
the car it replaced, and flat cartoon shading beside a detailed hypercar reads as two games. The
branch stays as the record; the colormap defect below is not being chased, because the option is dead.

One use survives: trackside props - cones, barriers, crates - where a cartoon proportion fights
nothing because there is nothing beside it to fight.

Branch `kenney-traffic`. Nothing published, nothing shipped to his phone, hero cars untouched.

## What was done

Seven Kenney bodies (sedan, taxi, van, suv, hatchback-sports, truck, police) were dropped into
`cars_kenney/` with the kit's own `License.txt` (CC0 1.0, Car Kit 3.1, 02-04-2026) and its
`Textures/colormap.png`, and the render rig was given a `--kenney=1` switch that puts one of those
bodies on every AI car, scaled to the length of the car it replaces. Specs, physics, wheels and the
player's car are untouched: this changes only what the field looks like.

Frame: rainy_downtown_a, frame 470, seed 20251205, quality low, traffic on, 1920x1080, llvmpipe.

## The weight question, answered

The field in that frame is 8 cars: the player's aventador_hi plus seven AI cars. Triangles:

| Car in the field | Tris | Kenney body that replaced it | Tris |
| --- | --- | --- | --- |
| e30 | 13,076 | sedan | 2,032 |
| g_class_w263 | 12,516 | taxi | 2,072 |
| maybach_s | 99,161 | van | 2,082 |
| p72 | 21,495 | suv | 2,474 |
| skyline_r32 | 27,173 | hatchback-sports | 2,088 |
| canyon_75_taxi | 20,029 | truck | 2,082 |
| fairheaven_sw | 19,461 | police | 2,304 |
| AI field 212,911 | | Kenney field 15,134 | |

14.1 times lighter for the same seven cars. For scale, the whole kit is 25 vehicle bodies at
1,952-3,464 tris each, 63,197 tris in total, against a roster whose heaviest variant per car sums to
3,571,521 across 46 cars (median 25,384, largest 207,675).

## The look question, and the answer is no

Two things come out of the render and neither is in the kit's favour.

**Scale.** The kit's cars are 1.5 wide by about 2.55-3.25 long, so scaling one to a 4.23 m car makes
it 2.3-2.5 m wide and 2.1-2.3 m tall. The roster's cars are 1.63 wide and 1.09 tall at that length.
In the same lane, beside the hero car, the Kenney bodies are half again as wide and twice as tall:
they read as vans parked on a racing line.

**Style.** Even ignoring scale, a flat-shaded cartoon body with no shut lines, no glass depth and
painted-on lights sits next to a detailed hypercar and the frame reads as two games glued together.
That is the risk that cannot be measured, and looking at the frame I do not think it can be argued
away: the traffic would have to be re-modelled to match, which is the work this kit was meant to avoid.

One rig defect to record: the bodies render black in this frame. The colormap resolves for some models
(the taxi is yellow) and not others, and the cause was not found inside the render budget. That is a
rig problem, not a kit problem, but it means this frame is a shape and scale comparison, not a colour
one.

## What this means for Tuesday

The kit fixes provenance and weight for background cars and cannot touch the cars he actually drives,
because it has no hypercar, no supercar and no coupe. On the look, the honest recommendation is not to
swap the traffic to this kit as it stands: the 14x triangle saving is real, but a 2.4 m wide cartoon
van beside the hero car is a worse outcome than an unverified model that at least looks like a car.

Two routes if provenance has to be closed cheaply: use the kit for props and trackside objects rather
than cars, or find a CC0 car kit with realistic proportions. The blocker is the kit's proportions and
shading, not its licence.

## Reproducing

`cars_kenney/` holds the seven bodies and their licence. The swap itself lives in the dev rig
(`dev/track_view.gd`, `--kenney=1`), which is never committed and never ships.
