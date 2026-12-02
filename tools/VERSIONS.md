# Pinned Toolchain Versions

All external tools and dependencies for OVERDRIVE are pinned below.

| Tool / Component | Pinned Version | License | Official Download / Reference |
| --- | --- | --- | --- |
| Godot Engine (Headless & X11 Editor) | `3.6.3-stable` | MIT | [Godot 3.6.3-stable Archive](https://godotengine.org/download/archive/3.6.3-stable/) / [SourceForge Mirror](https://sourceforge.net/projects/godot-engine.mirror/files/3.6.3-stable/) |
| Godot Export Templates | `3.6.3-stable` | MIT | [Godot_v3.6.3-stable_export_templates.tpz](https://sourceforge.net/projects/godot-engine.mirror/files/3.6.3-stable/Godot_v3.6.3-stable_export_templates.tpz/download) |
| GUT (Godot Unit Test for Godot 3.x) | `7.4.2` | MIT | [bitwes/Gut](https://github.com/bitwes/Gut) / [GUT 7.4.2 Docs](https://gut.readthedocs.io/en/v7.4.2/) |
| Xvfb & Mesa llvmpipe | System distro LTS | MIT | Linux distribution packages (`xvfb`, `mesa-utils`, `libgl1-mesa-dri`) |
| Wine (Windows smoke test) | System distro stable | LGPL-2.1 | Linux distribution package (`wine64`) |
| Blender (3D asset work) | `3.6 LTS` / `4.2 LTS` | GPL-2.0+ | Official Blender Foundation release |

*Note: SHA-512 checksum verification is performed automatically by `tools/setup_env.sh` against the official `SHA512-SUMS.txt` published alongside Godot 3.6.3-stable.*
