# Asset pipeline (Python)

These scripts rebuilt the game's assets from the original 2024 project art and
generated the score/SFX. They are kept for reference and future episodes; the
game itself does not need them (folder is ignored by Godot via `.gdignore`).

* `build_chars.py` – slices old sprite sheets, packs atlases + SpriteFrames.
* `gen_levels.py` / `levels_config.py` – converts old painted scenes + collisions into new level scenes.
* `gen_actors.py` – writes actor/NPC scenes.
* `compose.py` + `synth.py` – original music; `sfx.py` – sound effects.

Paths inside point at the build machine (`/home/claude/...`) — adjust before re-running.
Requires: Python 3, Pillow, numpy, scipy, ffmpeg.
