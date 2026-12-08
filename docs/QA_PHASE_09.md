# Phase 9 verification

## Review in Godot

Open the workspace `project.godot` in Godot 4.7.2. Press F5 for the normal Main Menu. Open **Settings → Language**, choose **Arabic**, and Apply. Follow Garage, Multiplayer, Race Configuration, and FUSION AI from the Main Menu. For 1v1 locally, use the documented Developer Mode simulation or join `NEON01`.

Open a `scenes/demos/*_tileset_demo.tscn` scene and press F6. Then select the Road layer in the Godot editor and open Terrains to verify placement. Open the `asset_workbench.tscn` demo and inspect atlas cells and data in the game window. The authoritative resources are the four editable files under `resources/tilesets/`.

## Validation performed

| Environment | Result |
| --- | --- |
| Godot 4.7.2 headless | Phase 9 checks passed. The Garage, Phase 4 1v1, Phase 5 Race Configuration, Phase 6 HUD, Phase 7 Pause/Results and Phase 8 Settings/AI regression scenes also passed without engine errors or warnings. A second process reloaded the saved volume, language and Pause binding. |
| OpenGL 1280 × 720 | Captured the tile demos, workbench and Arabic routes. Passed native playback and audio-bus signal checks. |
| OpenGL 1440 × 810 | Captured a full English and Arabic tour, tile demos and workbench. Passed native playback and audio-bus signal checks. |
| OpenGL fullscreen 1920 × 1080 | Captured the tile demos, workbench and Arabic routes. Passed native playback and audio-bus signal checks. |
| OpenGL compact variant | Ran with a 1024 × 768 window request. The captured game area is 1024 × 576 because the project preserves its 16:9 design aspect. |
| Asset validation | All atlas regions and terrain side masks, road curves, T junction, terrain paint and erase, theme ground, custom layer names and runtime values verified. |
| Audio | Mixed output measured on Music and SFX using AudioEffectCapture. Verified bus gain, zero-mute, Master mute, separate cue routing and score sharing/crossfade. Listening quality was not assessed. |
| Localization | Verified live Arabic and persisted preference, native Arabic font, translated screens and local catalog replies including retry. Reviewed the actual rendered shots. |
| Editor evidence | Godot opened the Neon District scene. Desktop control stopped before an editor screenshot was saved. Native runtime workbench screenshots show the loaded TileSet, terrain mode and cell metadata. |

The captures are in `qa_screens/phase9/`. Main evidence names include `tiles_neon_district`, `tiles_port_after_dark`, `tiles_midnight_ridge`, `tileset_terrain_and_components`, `tileset_boundary_data`, `menu_en`, `menu_ar`, `garage_ar`, `multiplayer_entry_ar`, `lobby_ar`, `race_configuration_ar`, `hud_ar`, `pause_ar`, `results_ar`, `settings_ar`, and `assistant_ar`.

Run `res://scenes/qa/phase9_qa.tscn` with a fresh APPDATA path under `.godot/phase9_qa/`. Use `--headless` for the resource and integration assertions, or `--resolution 1440x810` for game-window captures. Add `-- --all-en` for the additional English tour. The runner writes into the isolated profile. F5 continues to launch the normal main scene.

## New and updated file groups

- **Tiles** — `assets/tilesets/`, `resources/tilesets/`, `scenes/demos/`, `scripts/demos/`, `tools/build_phase9_tiles.py`, `tools/build_phase9_demos.gd`.
- **Audio** — `assets/audio/`, `scripts/state/game_audio.gd`, `tools/build_phase9_audio.py`, and connected navigation, UI, lobby, HUD and chat handlers.
- **Localization and UI** — `assets/localization/`, `assets/fonts/NotoSansArabic.ttf`, `assets/fonts/OFL-NotoSansArabic.txt`, `project.godot`, `scripts/state/game_settings.gd`, screen and shared component scripts, and HUD rendering helpers.
- **Animation** — `resources/animations/coach_scan.tres`, animated avatar and motion-sensitive transition updates.
- **QA and docs** — `scenes/qa/phase9_qa.tscn`, `scripts/qa/`, `qa_screens/phase9/`, README and the documentation suite.

## Open items

The demo route, map probe, 1v1 service and AI assistant stay independent of final gameplay, networking and backend integration. Legacy raster provenance still needs confirmation before redistribution. Developer screens and workbench labels use English. Branded names and codes stay stable in both locales. Settings, native font spacing, and hit areas were checked at the reference resolutions and compact desktop aspect. See `ROLE_1_REQUIREMENTS_CHECKLIST.md` for role boundaries.

