# Credits & Third-Party Licenses

OVERDRIVE is licensed under **GPL-2.0**. All third-party tools, libraries, fonts, and assets planned or used are listed below.

| Asset / Tool | Author | License | Source URL | Modifications |
| --- | --- | --- | --- | --- |
| Godot Engine 3.6.3 | Godot Engine contributors | MIT | https://godotengine.org/download/archive/3.6.3-stable/ | Unmodified engine & export templates |
| GUT 7.4.2 | bitwes | MIT | https://github.com/bitwes/Gut | Unmodified test framework (to be installed via `tools/setup_env.sh`) |
| Saira, Exo 2, Rajdhani (Planned Phase 1) | Omnibus-Type / Natanael Gama / Indian Type Foundry | SIL OFL 1.1 | https://fonts.google.com/ | Unmodified `DynamicFont` integration |
| Kenney City Kit & Car Kit (Planned Phase 1/4) | Kenney | CC0 1.0 | https://kenney-assets.itch.io/city-kit-roads | Restyled materials, neon signage, lightmap UVs |
| ambientCG Asphalt & Road Textures (Planned Phase 1) | Lennart Demes (ambientCG) | CC0 1.0 | https://ambientcg.com/a/Road007 | Downscaled S3TC + wet puddle roughness masks |

## Fonts in use (vendored in res://fonts/)

| Font | Author | License | Source | Modifications |
| --- | --- | --- | --- | --- |
| Exo 2 Bold Italic (`Exo2-BoldItalic.ttf`) | Natanael Gama | SIL OFL 1.1 | https://fonts.google.com/specimen/Exo+2 | None (static instance from Google Fonts) |
| Rajdhani Bold / SemiBold | Indian Type Foundry | SIL OFL 1.1 | https://fonts.google.com/specimen/Rajdhani | None |
| Liberation Sans Narrow (fallback) | Red Hat / Liberation Fonts | SIL OFL 1.1 | https://github.com/liberationfonts/liberation-fonts | None |

## Real circuit recreations (Speed Dreams tracks)

| Track | Author | License | Source URL | Modifications |
| --- | --- | --- | --- | --- |
| Circuito del Jarama (`res://tracks/jarama/`) | Leandro Vergara (leillo1975) | CC BY 4.0 | https://codeberg.org/leillo1975/jarama | Converted AC3D to chunked OBJ via `tools/ac3d_to_obj.py`; textures copied unmodified; centreline extracted from track mesh |
| Spa-Francorchamps "ardennen-spa" (`res://tracks/spa/`) | Leandro Vergara (leillo1975) | CC BY 4.0 | https://codeberg.org/leillo1975/ardennen-spa | Converted AC3D to chunked OBJ via `tools/ac3d_to_atlas.py`; non-tiling textures downscaled and packed into atlas pages, tiling textures downscaled to power-of-two; centreline extracted from track mesh |
| Circuito Vasco Sameiro, Braga (`res://tracks/braga/`) | Leandro Vergara (leillo1975) | CC BY 4.0 | https://codeberg.org/leillo1975/braga | Converted AC3D to chunked OBJ via `tools/ac3d_to_atlas.py`; non-tiling textures packed into atlas pages, tiling textures kept standalone; centreline extracted from track mesh. Source is the author's own first track and he calls it unfinished. |
| Dijon-Prenois (`res://tracks/dijon/`) | Leandro Vergara (leillo1975), original track by TFL | CC BY 4.0 | https://codeberg.org/leillo1975/dijon | Converted AC3D to chunked OBJ via `tools/ac3d_to_atlas.py`; non-tiling textures packed into atlas pages, tiling textures kept standalone; centreline extracted from track mesh |
| Fuente Alamo (`res://tracks/fuente_alamo/`) | Leandro Vergara (leillo1975) | CC BY 4.0 | https://codeberg.org/leillo1975/fuente-alamo | Converted AC3D to chunked OBJ via `tools/ac3d_to_atlas.py`; non-tiling textures packed into atlas pages, tiling textures kept standalone; centreline extracted from track mesh |
| Cheste, Circuit Ricardo Tormo (`res://tracks/cheste/`) | Leandro Vergara (leillo1975) | CC BY 4.0 | https://codeberg.org/leillo1975/cheste | Converted AC3D to chunked OBJ via `tools/ac3d_to_atlas.py`; non-tiling textures packed into atlas pages, tiling textures kept standalone; centreline extracted from track mesh. Source is a layout-only work in progress. |

## Engine, tyre and music audio (`res://audio/`)

| Asset | Author | License | Source URL | Modifications |
| --- | --- | --- | --- | --- |
| `audio/engines/engine_idle.wav`, `engine_low.wav`, `engine_mid.wav`, `engine_high.wav` | Project-generated | GPL-2.0 (this project) | `tools/gen_engine_loops.py` | Synthesised: 45/58/72/92 Hz fundamentals with a full harmonic series, so the bands stay audible on a phone speaker |
| `loop_0.wav` ... `loop_5_0.wav` (candidate engine loops, not shipped) | domasx2, cut from a public-domain pdsounds.org recording | CC0 1.0 | https://opengameart.org/content/racing-car-engine-sound-loops | Measured and mapped to the four engine bands but NOT used: 99.6-100% of the energy sits below 200 Hz, which a phone speaker cannot reproduce. Mapping and spectra in `docs/AUDIO-BRANCH.md` |
| `audio/sfx/tire_screech.wav` | audible-edge (Tom Haigh), submitted by qubodup | CC BY 3.0 | https://opengameart.org/content/car-tire-squeal-skid-loop | `tires_squal_loop.wav` downconverted from mono 96000 Hz 24-bit to mono 22050 Hz 16-bit and level-matched (-0.75 dB); no trimming, the recording starts on the squeal |
| `audio/sfx/impact_heavy.wav` | qubodup | CC0 1.0 | https://opengameart.org/content/crash-collision | `qubodup-crash.ogg` converted to mono 22050 Hz 16-bit, peak normalised and soft-clipped (tanh, drive 2.6) to bring the body of the crash up to the level of the thud it replaces; 0.58 s |
| `audio/music/neon_synthwave_house.ogg` | Fupi | CC0 1.0 | https://opengameart.org/content/synthwave-house-loop | Unmodified `synthwavehouse_0.ogg`, 50.5 s, imported with loop enabled |
