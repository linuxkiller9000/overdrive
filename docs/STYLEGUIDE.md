# OVERDRIVE UI/UX & Visual Style Guide

## Mood Board (Described in Words)
- **Asphalt Legends kinetic energy:** High-contrast midnight asphalt streaked with cyan and magenta reflections, razor-sharp slanted typography, aggressive camera FOV kicks, and punchy stunt popups that celebrate speed without cluttering the racing line.
- **Blur neon street-combat atmosphere:** Rain-slicked metropolitan nights, glowing holographic power-up lanes, crisp radial threat indicators, and dark frosted-glass HUD plates that keep high-speed combat readable at 300+ km/h.
- **Premium live-game menus:** Zero flat static screens—deep navy-black canvas (`#0A0F1E`), live 3D garage lighting behind translucent slanted cards, responsive controller-first focus scaling, and crisp 250 ms diagonal screen transitions.

## Color Palette
| Token | Hex | Usage |
| --- | --- | --- |
| Base Background | `#0A0F1E` | Full-screen backdrop, boot screen, deep shadows |
| Glass Panel | `#121A2E` (80% alpha) | Frosted cards, HUD clusters, modal dialogs |
| Neon Cyan | `#00E5FF` | Primary highlight, nitro ready, focus glow |
| Neon Magenta | `#FF2E88` | Shockwave nitro, rival accents, danger/combat |
| Class D | `#9AA4B2` | Entry tier cars |
| Class C | `#3DDC84` | Street sport tier |
| Class B | `#2F8CFF` | Performance tier |
| Class A | `#A259FF` | Supercar tier |
| Class S | `#FFB800` | Hypercar tier |

**Vehicle paint floor.** Black is in the palette, so a black car has to read as a black car and never as a void. The darkest body value used on any car - player roster, traffic or parked prop - is `0.22, 0.22, 0.25`; glass, bumpers and wheels sit at `0.115` to `0.19`. Below about `0.10` nothing separates under the overcast and night lighting and the car becomes a hole in the frame.

## Typography (SIL OFL 1.1)
- **Display / Headlines / Speedometer:** **Saira** or **Exo 2** (Bold Italic) via `DynamicFont`.
- **Body / Labels / Telemetry:** **Rajdhani** (Medium / SemiBold) via `DynamicFont`.
- **Single Theme:** All screens share `res://ui/theme/overdrive_theme.tres`.

## Spacing, Safe Area & Motion
- **Base resolution:** `1920x1080` (`stretch/mode = "2d"`, `stretch/aspect = "expand"`).
- **Safe area:** 5% outer margin (`96px` horizontal, `54px` vertical).
- **Motion timings:**
  - Screen transitions: `250 ms` diagonal wipe (`TRANS_QUART`, `EASE_OUT`).
  - Panel/card entrance: `200–400 ms` with `40 ms` stagger per list item.
  - Button focus: scale `1.0 -> 1.05` (`140 ms`, `TRANS_BACK`), press squash `0.96`, paired with UI click SFX.
  - Stunt/takedown popups: punch scale in `< 300 ms`.
- **Controller-first:** Every screen defines a default focused control and complete focus-neighbor chains.

## GLES2-Safe UI Component Specs
- `SlantedPanel`: Parallelogram polygon/shader panel with cut corners and neon edge glow (GLSL 1.20).
- `GlassPanel`: Reads a downsampled 1/4-res `Viewport` blurred via a 2-pass separable blur shader.
- `OdButton`: Slanted interactive button with focus scale, neon rim, and audio hook.
- `StatBar`: Animated fill bar with translucent ghost preview for next upgrade stage.
- `CarCard`: Displays class badge color, rank integer, car name, and star rating.
- `CurrencyCounter`: Smoothly counts up credits/XP via `SceneTreeTween`.
- `StuntPopup`: Punch-scale floating callout for Barrel Roll, 360 Flat Spin, Big Air, Takedown.
- `ScreenTransition`: Full-screen diagonal wipe shader (`250 ms`).
- `ButtonPrompt`: Auto-switches between keyboard and gamepad glyphs (custom/CC0).
