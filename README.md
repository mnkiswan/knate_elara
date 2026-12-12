# Knate & Elara

Open `project.godot` in Godot 4.7.2 and press **F5**. Choose an episode to start or resume its checkpoint.

* **Prologue** starts a new journey: the illustrated opening, the basement chase and the portal defense, then straight on into Episode I and, from the Episode I ending, Episode II. Nothing is saved during the Prologue; the Episode I checkpoint is written once Knate reaches the Heartwood. With an Episode I checkpoint already on file, the menu also offers **Replay the Prologue only**, which returns to the title and leaves saves untouched.
* **Episode I · Fate of the Fight** begins with Knate falling into Heartwood Clearing after the portal opens. Older basement checkpoints continue here.
* **Episode II · Frostveil Peaks** opens in Arrival Valley. Its 19 scenes follow the trail through the workers’ colony, rebel town, castle vault and throne room before the queen attacks Assembly Square.

On Windows, checkpoints live under `%APPDATA%/KnateElaraGame`. Episode I uses `savegame.json` and Episode II uses `frostveil_campaign.json`. Earlier Snow Realm saves in `episode2.json` are available from the Episode II menu.

## Browser playtest

A browser build can be exported locally with:

```
godot --headless --path . --export-release "Web Playtest" build/web/index.html
```

The **Browser playtest** GitHub Actions workflow builds the Web version on pull requests and manual runs, then publishes it automatically whenever a commit reaches `main`.

Once GitHub Pages is enabled for this repository (Settings → Pages → Build and deployment → Source → **GitHub Actions**) and the workflow has completed successfully, the public playtest link will be:

**https://mnkiswan.github.io/knate_elara/**

The browser build is single-threaded so it can run on standard HTTPS hosting without special cross-origin headers. Start the game with the page's **Play in browser** button; this also allows the browser to enable game audio. Start with desktop Chrome, Edge or Firefox. Mobile-browser support needs a separate device smoke test. Browser saves are stored locally in that browser; private browsing may not retain them.

Use the **Report a bug or share feedback** link on the playtest page to submit a structured report.

## Editing the campaign

Open **Map Flow → Regions** and select the region. Double-click a map to edit its scene. Dragging changes its position on the board. **Connect levels** links two walkable points for travel in both directions. Use **Cut links** to reveal all connections in a region and click a highlighted line to cut it. Right-clicking a visible line works too. Paired doors disconnect both ways. In **Portal Links**, right-click a wire to cut only that direction. Grey story transitions are locked. **Undo** restores a cut. The board layout is stored in `addons/map_flow/region_layout.cfg` and door overrides in `data/world/map_connections.tres`.

| What | Where | How |
|---|---|---|
| Episode selector | `scenes/main/title.tscn` | Edit the two episode cards in the Inspector. Keep the unique names EpisodeOne and EpisodeTwo. |
| Menu appearance | `scenes/ui/episode_card.tscn` and `assets/ui/theme/game_theme.tres` | Adjust card layout, type and button styles. |
| Story routes | `src/autoload/game.gd` | Keep level IDs stable for saves and portals. |
| Forest and castle | `scenes/levels/` and `src/levels/` | Edit scene geometry and the matching story scripts. |
| Snow Region | `scenes/levels/snow/` and `src/levels/snow_campaign.gd` | Edit the LayoutPoints markers and quest conditions. Scene order lives in `src/levels/snow_campaign_layout.gd`. |
| Heartwood people | `src/levels/heartwood.gd`, `src/world/market.gd` | Farmers, gardeners, children and the Elder are animated folk (`assets/characters/folk/`, cut by `tools/story/folk_sprites.py`). The nine painted portraits are the market's merchants only: their stalls, signs, wares and lines are in `Market.MERCHANTS`. |
| Daily life | `src/world/items.gd`, `jobs.gd`, `forest_events.gd`, `home_life.gd` | Items (names, prices, whose bag), gigs and favours, forest forage and events, cooking, gifts and home upgrades. Item icons: `tools/story/item_icons.py`. Satchel: I / LB / Bag button. Free days between Seasons: `Life.free_home()` in `src/levels/life.gd`. |
| Snow Realm characters | `scenes/actors/snow_realm/*.tscn` | Each character scene sets its directional sheet, movement speed, and routine. Citizens run `snow_citizen.gd`; enemies and the archer run their combat controllers. `snow_motion.gd` drives the procedural pose clips from the directional art. |
| Snow Realm effects | `src/fx/snow_effects.gd` | Gold pulses mark clues and supplies. Colored circles mark royal strikes, frost attacks, and Isolde’s ward. The two shader files retain their upstream author, CC0 license, and source in their headers. |

## Testing and export

Run these from the project directory with Godot on your path.

```
godot --headless --fixed-fps 60 --path . res://tests/flow_test.tscn
godot --headless --fixed-fps 120 --path . res://tests/snow_realm_flow.tscn
godot --headless --path . res://tests/flask_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/prologue_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/gamepad_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/touch_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/aim_assist_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/heartwood_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/snake_test.tscn
godot --headless --fixed-fps 60 --path . res://tests/daily_life_test.tscn
```

The Windows preset builds one self-contained `KnateElara.exe` (x86-64, game data embedded). Export it with **Project → Export → Windows Desktop**, or `godot --headless --export-release "Windows Desktop" build/windows/KnateElara.exe`.

The Android preset targets ARM64 devices and uses the package name `com.knate.knateelara`. Export a debug build through **Project → Export → Android**. Build outputs default to `build/windows/` and `build/android/`; these local artifacts are ignored by Git.

GitHub Actions runs the headless import and test suite on pushes to `main` / `codex/**` and on pull requests. The workflow is defined in `.github/workflows/godot-checks.yml`.

## Art notes

Episode I uses the project's original asset pack. Episode II combines the artist's
Snow Castle room bases and prop atlas with Snow Realm environment and character concepts. Sound
effects and the hearth, grimoire, journey and boss cues use the project's own score. Area music
for the title, prologue chase, Heartwood, castle and the Frostveil snow realm comes from CC0 and
CC-BY tracks on OpenGameArt.org; `assets/audio/music/SOURCES.tsv` lists each track's author, page,
licence and attribution, and the credits screen names them.
