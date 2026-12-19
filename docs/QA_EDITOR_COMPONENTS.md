# Godot editor component QA

## Difficulty visual pass

Baseline: published commit `0cb2218`. The local worktree remains uncommitted because end-to-end difficulty acceptance failed.

| Check | Observed result |
| --- | --- |
| Difficulty selection | Pressed F5 in Godot and opened all three cards from Start Racing. The circuit diagrams and independently authored lap/time-limit labels rendered. |
| Easy | Selected one lap manually in the existing Circuit controls. HUD and Results showed 1/1. The track scene and Curve2D are unchanged. |
| Medium | Selected three laps manually in Circuit. The new closed road and matching HUD minimap rendered. The Pause summary displayed lap progress and the Results showed 3/3. The existing demo timer displayed elapsed time. |
| Hard | Circuit was disabled. Using the existing Sprint mode displayed the new closed road, matching HUD minimap and seven rocks. HUD and Results displayed progress rather than five laps. |
| Geometry | Both new curves have coincident start/end coordinates with identical tangent handles. A sampled centerline check returned zero self-crossings. The separate legacy Port Sprint curve remains open. |
| Editor | Viewed the cards in 2D and selected LowerBendRock in its Local tree. Changed its rotation in the Inspector, saved, closed the tab, reopened, verified the changed value and restored the authored scene byte-for-byte. Scene resources keep both vehicle instances separate. |
| Regression | Phase 4–10 suites passed. Graphical Phase 10 passed in actual windows at 1280×720, 1440×810, 1024×768 and 1920×1080 fullscreen. Graphical Phase 9 verified Arabic layout again after lifting the card labels clear of the border. |

Evidence files are in the working project's `qa_screens/difficulty_visual/`. Before captures include `before_configuration.jpg`, `before_medium_editor.jpg` and `before_hard_editor.jpg`. Runtime evidence includes `after_difficulty_runtime.jpg`, `runtime_arabic.jpg`, `runtime_easy.jpg`, `runtime_medium.jpg`, `runtime_hard_legacy.jpg`, and the accompanying Pause and Results captures. `editor_difficulty.jpg`, `editor_hard_rock.jpg` and `editor_rock_reopened.jpg` show the editor work.

Phase 10 exercises the existing demo controls and supported screens. It does not settle the new acceptance requirement. True difficulty presets, a separate selection stage, the large legacy configuration map, combined timed multi-lap display and follow-on summary consistency require the existing GDScript data flow to be updated. See [Gameplay handover](GAMEPLAY_HANDOVER.md) for geometry and integration dependencies. No GDScript, paint resources, vehicle scenes or physics configuration were edited.

## Final component separation

The Windows Godot 4.7.2 editor was used in 2D with the game stopped. A disposable audit copy ran 66 scene checks. Sixty-five changes were saved, reopened, verified and restored. The remaining check opened an attached GDScript. All 18 paint combinations were assigned, saved, reopened, checked against the shader and captured. The working source remained separate from temporary editor changes. The actual GitHub-ready editor opened the corrected Main Menu with Garage selected.

Evidence directory in the working project is `qa_screens/component_verification/final_separation/`. It contains 85 JPEGs and the observations log. This directory is excluded from the Git-ready source.

| Target | Confirmed before F5 | Evidence file |
| --- | --- | --- |
| Main Menu | Direct Garage, StartRacing, Multiplayer, Settings and QuitGame Button nodes with individual inspector properties and pressed signals. Assistant remains under Footer. | `github_ready_Garage.jpg`, `menu_StartRacing.jpg`, `menu_Multiplayer.jpg`, `menu_Settings.jpg` |
| Garage | Three native buttons, independent Thumbnail and VehicleName children and ID-bound pressed signals. | `garage_VortexGT.jpg`, `garage_PhantomRX.jpg`, `garage_InfernoRS.jpg`, `garage_thumbnail.jpg`, `garage_vehicle_name.jpg` |
| Race Results | ReturnToMainMenu, RaceAgain and ChangeRaceSettings selection, button inspector and signal. | `results_ReturnToMainMenu.jpg`, `results_RaceAgain.jpg`, `results_ChangeRaceSettings.jpg` |
| Race Preview | Both authored vehicle instances individually selected. Temporary position and rotation changes survived save/reopen. | `race_preview_PlayerCar.jpg`, `race_preview_OpponentCar.jpg` |
| Vehicles | Each CharacterBody2D root and hitbox was selected. Three models and six Editor Paint assignments per model survived save/reopen. | `vortex_gt_root.jpg`, `phantom_rx_root.jpg`, `inferno_rs_root.jpg`, model collision and paint captures |
| Tracks | Representative spawn, gate, boundary and off-track polygons selected in each track; respawn transforms saved and restored in each source. | `<track>_spawn.jpg`, `<track>_checkpoint.jpg`, `<track>_boundary.jpg`, `<track>_offtrack.jpg`, `<track>_respawn.jpg` |
| Port obstacles | Selected, moved and rotated a placed container, verified its saved transform, and inspected the reusable Footprint separately. Circuit and Sprint have saved instances. | `port_obstacle.jpg`, `port_obstacle_collision.jpg` |
| Other interfaces | Reopened all ten main interfaces, the five Settings categories, supporting/routed views and selected reusable components. | Numbered captures, with source and exact node paths in `observations.jsonl` |
| TileSet | Native Road entry and atlas resource reopened. Phase 9 checked all four TileSets, their terrain operations and their six custom data fields. Manual brush/edit evidence below is from the prior pass on the same TileSets. | `22_tileset.jpg`, `23_terrains.jpg`, `24_custom_data.jpg` |

The Git-ready copy passed import, phase 4 through 9 suites, the final Phase 10 cross-screen tour and the independent second-process Garage persistence check. Actual graphical runs passed at 1280 × 720, 1440 × 810, 1024 × 768 and 1920 × 1080 fullscreen. Mock solo circuit, sprint and time trial, local 1v1, lobby readiness and rematch, HUD, pause, results, preferences, localization and coach flows were exercised.

The editor's automated scene reload emitted internal list errors and one crash after the first twelve paint round trips. A new editor session completed the six remaining Inferno combinations. All recorded changes were made to the disposable copy. Some automated captures show a selection outline offset from the rendered control; the selected node and Inspector are identified in the capture. The final Git-ready Garage capture uses direct selection from the Scene tree.

Track physics systems retain their opt-in state. The audit checked authored geometry and wiring, and sampled edits across the scene trees. It did not certify real collision response, off-track adjudication, checkpoint sequencing or final driving physics. Decorative city blocks and ridge foliage remain batched. Both provided team reference clips were reviewed through contact sheets. Public course outlines supplied the first five topics because full YouTube playback was unavailable. [Godot 4 Crash Course](https://netninja.dev/p/godot-4-crash-course)

## Earlier component audit

Validated with the Windows Godot 4.7.2 editor. The game was stopped for these checks. An isolated copy of the project was opened in the graphical editor so temporary edits did not propagate to the team source.

## Method and results

- Used the editor scene tree, native Inspector and GDScript workspace. For 34 cases, changed an authored node's `self_modulate` alpha, saved, reopened, verified the saved value, restored the original and saved again. Nested routed instances were opened and selected in the containing page. Their authored children were also checked in the standalone source scenes.
- In 35 cases the editor displayed the expected scene and exposed a selectable node. The script-only case opened the attached script and did not require saving an edit. The table identifies representative edit targets, with an owning scene root used for the save probe when indicated. Signal names are derived from the control type or attached script. Layout screenshots use the English editor preview.
- Captured 56 JPEGs from the actual editor window, including all 18 vehicle and finish combinations. The `observations.jsonl` log records the editor checks. Captures and the log live in the working project under `qa_screens/component_verification/`. The team repository excludes this QA evidence directory.
- Programmatic scene reload occasionally logged an internal Godot editor message. Save, reopen and restore values still matched. The Race Configuration editor capture predates a style correction to restore the yellow fill on Confirm. The code and regression runs include that correction.

## Editor verification

| Case | Godot scene | Local tree selection | Inspector probe | Attached script | Signal | Save/reopen/restore | Evidence | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Main Menu | `res://scenes/main/main_menu.tscn` | `Footer/Assistant` | Button | `components/secondary_button.gd` | pressed | Pass | `01_main_menu.jpg` | Pass |
| Garage | `res://scenes/main/garage.tscn` | `Showcase/VehicleArtwork` | TextureRect | — | — | Pass | `02_garage.jpg` | Pass |
| Routed Entry | `res://scenes/main/multiplayer.tscn` | `Entry/RoomAccess/Code` | Owning scene root | `components/input_field.gd` | text_submitted | Pass | `03_multiplayer_entry.jpg` | Pass |
| Routed 1v1 Lobby | `res://scenes/main/multiplayer.tscn` | `Lobby/RaceTray/Ready` | Owning scene root | `components/secondary_button.gd` | pressed | Pass | `04_multiplayer_lobby.jpg` | Pass |
| Race Configuration | `res://scenes/main/race_configuration.tscn` | `Content/RaceSummary/Confirm` | Button | `components/primary_button.gd` | pressed | Pass | `05_race_configuration.jpg` | Pass |
| Gameplay Hud | `res://scenes/ui/hud/gameplay_hud.tscn` | `Surface/SpeedAndNitro/Speedometer` | Control | `hud/speedometer.gd` | — | Pass | `06_gameplay_hud.jpg` | Pass |
| Pause | `res://scenes/ui/hud/pause_menu.tscn` | `PausePanel/Resume` | Button | `components/primary_button.gd` | pressed | Pass | `07_pause.jpg` | Pass |
| Race Results | `res://scenes/main/race_results.tscn` | `Actions/Solo/RaceAgain` | Button | `components/primary_button.gd` | pressed | Pass | `08_race_results.jpg` | Pass |
| Audio | `res://scenes/main/settings.tscn` | `Content/Preferences/Audio/MasterVolume/Field/Slider` | HSlider | — | value_changed | Pass | `09_audio.jpg` | Pass |
| Graphics | `res://scenes/main/settings.tscn` | `Content/Preferences/Graphics/EffectsQuality/Field/Dropdown` | OptionButton | — | pressed | Pass | `10_graphics.jpg` | Pass |
| Display | `res://scenes/main/settings.tscn` | `Content/Preferences/Display/WindowMode/Field/Dropdown` | OptionButton | — | pressed | Pass | `11_display.jpg` | Pass |
| Controls | `res://scenes/main/settings.tscn` | `Content/Preferences/Controls/Pause/Field/Binding` | Button | `components/secondary_button.gd` | pressed | Pass | `12_controls.jpg` | Pass |
| Language | `res://scenes/main/settings.tscn` | `Content/Preferences/Language/InterfaceLanguage/Field/Dropdown` | OptionButton | — | pressed | Pass | `13_language.jpg` | Pass |
| Fusion Ai | `res://scenes/main/fusion_ai.tscn` | `Conversation/Editor` | TextEdit | `components/coach_input.gd` | submitted | Pass | `14_fusion_ai.jpg` | Pass |
| Vortex Gt | `res://scenes/race/vehicles/vortex_gt.tscn` | `.` | CharacterBody2D | `race/preview_car.gd` | — | Pass | `15_vortex_gt.jpg` | Pass |
| Phantom Rx | `res://scenes/race/vehicles/phantom_rx.tscn` | `.` | CharacterBody2D | `race/preview_car.gd` | — | Pass | `16_phantom_rx.jpg` | Pass |
| Inferno Rs | `res://scenes/race/vehicles/inferno_rs.tscn` | `.` | CharacterBody2D | `race/preview_car.gd` | — | Pass | `17_inferno_rs.jpg` | Pass |
| Paint | `res://scenes/main/garage.tscn` | `PaintSelection/Swatches/Purple` | Button | `components/paint_swatch.gd` | pressed | Pass | `18_paint.jpg` | Pass |
| Neon District | `res://scenes/race/tracks/neon_district.tscn` | `Gates/Checkpoint1` | Area2D | `race/race_gate.gd` | vehicle_crossed | Pass | `19_neon_district.jpg` | Pass |
| Port After Dark | `res://scenes/race/tracks/port_after_dark.tscn` | `Gates/Checkpoint1` | Area2D | `race/race_gate.gd` | vehicle_crossed | Pass | `20_port_after_dark.jpg` | Pass |
| Midnight Ridge | `res://scenes/race/tracks/midnight_ridge.tscn` | `Gates/Checkpoint1` | Area2D | `race/race_gate.gd` | vehicle_crossed | Pass | `21_midnight_ridge.jpg` | Pass |
| TileSet brushes | `res://scenes/demos/neon_district_tileset_demo.tscn` | `Road` | TileMapLayer | — | — | Pass | `22_tileset.jpg` | Pass on shared Road; see native test below |
| Terrain sets | `res://scenes/demos/port_after_dark_tileset_demo.tscn` | `Road` | TileMapLayer | — | — | Pass | `23_terrains.jpg` | Pass on shared Road; see native test below |
| Custom Data layers | `res://scenes/demos/midnight_ridge_tileset_demo.tscn` | `Road` | TileMapLayer | — | — | Pass | `24_custom_data.jpg` | Pass on shared Road; see native test below |
| Button | `res://scenes/ui/components/primary_button.tscn` | `.` | Button | `components/primary_button.gd` | pressed | Pass | `25_button.jpg` | Pass |
| Player Card | `res://scenes/ui/components/lobby_player_card.tscn` | `Content/Vehicle/Invite` | Button | `components/secondary_button.gd` | pressed | Pass | `26_player_card.jpg` | Pass |
| Vehicle Card | `res://scenes/main/garage.tscn` | `VehicleSelection/Cards/PhantomRX` | Button | — | pressed | Pass | `27_vehicle_card.jpg` | Pass |
| Hud Widget | `res://scenes/ui/hud/speedometer.tscn` | `SpeedValue` | Label | — | — | Pass | `28_hud_widget.jpg` | Pass |
| Chat Template | `res://scenes/ui/components/coach_reply.tscn` | `Card/Content/Message` | Label | — | — | Pass | `29_chat_template.jpg` | Pass |
| Attached Script | `res://scenes/main/multiplayer_entry.tscn` | `.` | Control | `screens/multiplayer_entry.gd` | — | Script opened | `30_attached_script.jpg` | Pass |
| Popup | `res://scenes/ui/components/popup_dialog.tscn` | `Content/Actions/Confirm` | Button | `components/primary_button.gd` | pressed | Pass | `31_popup.jpg` | Pass |
| Asset Workbench | `res://scenes/demos/asset_workbench.tscn` | `Atlas` | TextureRect | — | — | Pass | `32_asset_workbench.jpg` | Pass |
| Standalone Entry | `res://scenes/main/multiplayer_entry.tscn` | `RoomAccess/Code` | LineEdit | `components/input_field.gd` | text_submitted | Pass | `33_multiplayer_entry_source.jpg` | Pass |
| Standalone Lobby | `res://scenes/main/multiplayer_lobby.tscn` | `RaceTray/Start` | Button | `components/primary_button.gd` | pressed | Pass | `34_multiplayer_lobby_source.jpg` | Pass |
| Main entry scene | `res://scenes/main/main.tscn` | `MainMenu/Footer/Assistant` | Owning scene root | `components/secondary_button.gd` | pressed | Pass | `35_main_final.jpg` | Pass |

### Vehicle paint verification

Each named car was opened using the Local scene tree. Each finish was assigned in the Inspector, the shader input changed to the expected finish and a screenshot was captured with the game stopped.

| Vehicle | Verified finishes |
| --- | --- |
| VORTEX GT | `cyan` · `yellow` · `red` · `purple` · `white` · `black` |
| PHANTOM RX | `cyan` · `yellow` · `red` · `purple` · `white` · `black` |
| INFERNO RS | `cyan` · `yellow` · `red` · `purple` · `white` · `black` |

## Native TileMap and TileSet editor

Used the actual Neon District demo window with the game stopped and edited the shared Road resource used by all three demos.

1. Selected the native Road TileMapLayer, opened its Terrains dock, selected Asphalt, drew a short section with the line tool, and saved the scene.
2. Erased the same cells and saved again. The saved scene's SHA-256 matched its original.
3. Opened `resources/tilesets/racing_road_tileset.tres` from the Inspector, expanded Terrain Sets, temporarily changed the Asphalt name, and verified the name in the saved resource.
4. Selected an individual atlas tile in the native TileSet editor and expanded its Terrain Peering Bits and Custom Data. Temporarily changed the cell's `speed_multiplier` from 0.88 to 1.0 and verified the serialized change.
5. Undid the temporary edits. The saved resource's SHA-256 matched its original.

Evidence in the working project's QA directory includes `36_tileset_native_data.jpg` and `37_tilemap_native_terrain.jpg`. The team repository opened in the actual Godot editor on `main.tscn` in 2D, with `MainMenu/Footer/Assistant` selected. See `38_team_repository_main_menu.jpg`.

## Runtime regression

| Run | Result |
| --- | --- |
| Clean import from the Git-ready folder | Pass |
| Phase 4 | Pass. Room entry, readiness and lobby flow |
| Phase 5 | Pass. Configurations, context restrictions and navigation |
| Phase 6 | Pass. Scripted race and HUD telemetry |
| Phase 7 | Pass. Pause, results and rematch |
| Phase 8 | Pass. Settings and local assistant |
| Phase 9 | Pass. Asset load, TileSet terrain and metadata APIs, audio and localization |
| Final suite | Pass. Authored scene nodes before _ready and end-to-end UI coverage |
| Graphical final suite | Pass at 1280 × 720, 1440 × 810, 1920 × 1080 fullscreen and 1024 × 768 |

## Coverage boundaries

- Manual TileMap and TileSet editing sampled the shared Road only. Phase 9 covers all four TileSet resources, tile sizes, metadata layers and terrain operations with engine APIs. Individual themed tiles were not all edited manually.
- The table samples changes across the scene inventory. It does not certify every Inspector property, every node in each instance or every signal under live gameplay conditions. See the [acceptance checklist](EDITOR_ACCEPTANCE_CHECKLIST.md) for exact steps to extend coverage.
- Environment art still groups individual buildings, trees and smaller scenery inside scripted drawing batches. Some display geometry is drawn by scripts, while its labels and value controls are separately editable. Live race timing, chat replies and opponent state require the running demo or an integration provider.
- Re-reviewed both team reference recordings for the scene tree, Sprite2D, CollisionShape2D, timers, animation frames and attached scripts. Mapped the first five Net Ninja lessons using the public course outline. Full video playback was unavailable. [Godot 4 Crash Course](https://netninja.dev/p/godot-4-crash-course)
- Editor screenshots capture the handover. No video recording was produced.

## Fixed solo difficulty and closed-circuit validation

The fixed solo path is Main Menu → Difficulty Selection → review and Start Race → Race Preview → Pause → Race Results. The three presets use the current mock provider and keep its elapsed telemetry separate from the approved time policy. The multiplayer host retains the legacy configuration screen and the guest retains the join flow.

| Level | Track | Visual policy |
| --- | --- | --- |
| Easy | Neon District, original route | 1 lap, no time limit |
| Medium | Port After Dark, closed circuit | 3 laps, fixed time limit |
| Hard | Midnight Ridge, closed circuit | 5 laps, shorter time limit than Medium, seven individually authored rocks |

The graphical Godot acceptance suite traverses selection, HUD, pause and results for each difficulty in English and Arabic. The asset checks cover 18 vehicle/paint combinations and the seven disabled rock footprints. Keep the current editor and runtime captures in the separate local fixed_difficulty evidence folder.

The Medium and Hard integration scenes contain authored lane boundaries, drivable corridor strips, spawn/gate and sector respawn transforms. The Hard obstacle instances each use a disabled native footprint. Runtime collision, checkpoint order validation, spawn clearances and respawn orientation still require a driving pass with the gameplay controller. The project does not specify numeric time limits.

The Godot 2D editor displayed the native difficulty scene. In the running game, all three levels were selected manually and each reached its pause screen and its results screen. The graphical Godot 4.7.2 acceptance suite passed at 1280 × 720, 1440 × 810, 1920 × 1080 and 1024 × 768. Headless Phase 4–10 suites also passed during the integration pass. Editor evidence includes the three track scenes and a disabled Hard rock footprint. In the Local Scene Tree, the Start Race button text and the LowerBendRock rotation were edited, saved, proven after closing and reopening the scene, and restored. The same round trip verified a White paint override on PlayerCar, a temporary 5 px translation of the Hard layout, and a temporary vertex edit on its RoadSection000 polygon. All trial values were restored. The Race Preview root switched between all three difficulties before F5. The Hard Results preview and disabled rock polygon were also inspected in the native editor.

Both centerlines return to exactly the first anchor. Medium has 260 segments per boundary and 87 drivable polygons. Hard has 333 left-edge segments, 322 right-edge segments and 114 drivable polygons. Three folded edge runs at the inside hairpins were clipped to their seam intersections. No boundary has a self-intersection or intersects its paired boundary. Both boundary chains close. Spawns sit about 23 px from the respective centerlines and the checkpoints and respawn markers are within 2 px. The Hard hairpins bring parts of the road close to neighboring sections. Some adjacent drivable polygons overlap at tight turns. Confirm clearance and gate sequencing and treat the drivable areas as a union when integrating off-track checks. The real controller is required to test those behaviors.
