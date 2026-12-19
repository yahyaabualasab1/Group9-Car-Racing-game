# Personal editor acceptance checklist

Open each path through FileSystem. Use 2D, Scene → Local and Inspector with the game stopped. Use Shift+F if the selected scene is outside the viewport. The eye icon changes preview visibility. Save temporary changes, reopen to verify them, restore the original and save again.

## Ten main interfaces

- [ ] **Main Menu** — `res://scenes/main/main_menu.tscn` → `Footer/Assistant`. The named control and its layout should be visible. Change Text on Assistant. Expand Navigation and inspect separate buttons, profile and stats. Save, reopen, check the saved edit, and restore it.
- [ ] **Garage** — `res://scenes/main/garage.tscn` → `Showcase/VehicleArtwork`. The named control and its layout should be visible. Change artwork Scale or filter. Select all cards and swatches. Confirm a loadout after pressing F5. Save, reopen, check the saved edit, and restore it.
- [ ] **Multiplayer Entry** — `res://scenes/main/multiplayer_entry.tscn` → `RoomAccess/Code`. The named control and its layout should be visible. Change Placeholder Text on Code. Use the routed page to test invalid and valid room codes. Save, reopen, check the saved edit, and restore it.
- [ ] **1v1 Lobby** — `res://scenes/main/multiplayer_lobby.tscn` → `RaceTray/Start`. The named control and its layout should be visible. Change Start button Text. Open a Driver card and inspect Avatar, Artwork and Status. Save, reopen, check the saved edit, and restore it.
- [ ] **Race Configuration** — `res://scenes/main/race_configuration.tscn` → `Content/RaceSummary/Confirm`. The named control and its layout should be visible. Change Confirm text. Check TrackNavigation, the three cards, mode buttons and the Laps/Duration panels. Save, reopen, check the saved edit, and restore it.
- [ ] **Gameplay HUD** — `res://scenes/ui/hud/gameplay_hud.tscn` → `Surface/SpeedAndNitro/Speedometer`. The named control and its layout should be visible. Set Speedometer Editor Speed; open its scene and select SpeedValue and SpeedUnit separately. Save, reopen, check the saved edit, and restore it.
- [ ] **Pause Menu** — `res://scenes/ui/hud/pause_menu.tscn` → `PausePanel/Resume`. The named control and its layout should be visible. Change Resume text. Show Confirmation to inspect it, then restore its visibility. Save, reopen, check the saved edit, and restore it.
- [ ] **Race Results** — `res://scenes/main/race_results.tscn` → `Actions/Solo/RaceAgain`. The named control and its layout should be visible. Select the root and cycle Editor Result through six states. Inspect the result heading, leaderboard and Rematch. Save, reopen, check the saved edit, and restore it.
- [ ] **Settings** — `res://scenes/main/settings.tscn` → `Content/Preferences/Audio/MasterVolume/Field/Slider`. The named control and its layout should be visible. Change MasterVolume slider Step. Inspect each category below. Save, reopen, check the saved edit, and restore it.
- [ ] **FUSION AI** — `res://scenes/main/fusion_ai.tscn` → `Conversation/Editor`. The named control and its layout should be visible. Change the editor Placeholder Text. Open the input script and find submitted. Save, reopen, check the saved edit, and restore it.

## Settings categories

- [ ] **Audio** — `res://scenes/main/settings.tscn` → `Content/Preferences/Audio/MasterVolume/Field/Slider`. The named control and its layout should be visible. Change slider Step and verify its range remains 0–100. Save, reopen, check the saved edit, and restore it.
- [ ] **Graphics** — `res://scenes/main/settings.tscn` → `Content/Preferences/Graphics/EffectsQuality/Field/Dropdown`. The named control and its layout should be visible. Change an Effects Quality option label and inspect the other graphics controls. Save, reopen, check the saved edit, and restore it.
- [ ] **Display** — `res://scenes/main/settings.tscn` → `Content/Preferences/Display/WindowMode/Field/Dropdown`. The named control and its layout should be visible. Change one resolution label and inspect WindowMode separately. Save, reopen, check the saved edit, and restore it.
- [ ] **Controls** — `res://scenes/main/settings.tscn` → `Content/Preferences/Controls/Pause/Field/Binding`. The named control and its layout should be visible. Change the Pause button text and inspect the other six binding rows. Save, reopen, check the saved edit, and restore it.
- [ ] **Language** — `res://scenes/main/settings.tscn` → `Content/Preferences/Language/InterfaceLanguage/Field/Dropdown`. The named control and its layout should be visible. Edit a language option label and confirm both entries remain visible. Save, reopen, check the saved edit, and restore it.

## Other scenes, dialogs and overlays

- [ ] **Race assembly** — `res://scenes/main/race_preview.tscn` → `Vehicles/PlayerCar`. Expand World and toggle a different track. Select PlayerCar and change Rotation. Save and reopen a representative authored edit, then restore it.
- [ ] **Router entry** — `res://scenes/main/main.tscn` → `MainMenu/Footer/Assistant`. Inspect the Assistant button and open its original menu scene for shared edits. Save and reopen a representative authored edit, then restore it.
- [ ] **Lobby confirmation** — `res://scenes/main/multiplayer.tscn` → `DialogOverlay/Center/Dialog`. Show DialogOverlay and change the popup Body text in its original scene. Save and reopen a representative authored edit, then restore it.
- [ ] **Garage discard** — `res://scenes/main/garage.tscn` → `DiscardOverlay/Dialog/Body/Actions/Discard`. Show DiscardOverlay and change the button text. Save and reopen a representative authored edit, then restore it.
- [ ] **Exit confirmation** — `res://scenes/main/main_menu.tscn` → `ExitOverlay/Dialog`. Show ExitOverlay and inspect Confirm and Cancel in the reusable dialogue. Save and reopen a representative authored edit, then restore it.
- [ ] **Settings confirmation** — `res://scenes/main/settings.tscn` → `Confirmation/Center/Dialog`. Show Confirmation and inspect DisplayCountdown separately. Test Apply in Display via F5. Save and reopen a representative authored edit, then restore it.
- [ ] **Pause confirmation** — `res://scenes/ui/hud/pause_menu.tscn` → `Confirmation`. Show it and confirm both dialog actions can be opened. Save and reopen a representative authored edit, then restore it.
- [ ] **Results confirmation** — `res://scenes/main/race_results.tscn` → `Confirmation`. Preview the dialog and return to the Results root. Save and reopen a representative authored edit, then restore it.
- [ ] **Assistant clear confirmation** — `res://scenes/main/fusion_ai.tscn` → `Confirmation`. Show the dialog and verify the native title and both action buttons. Save and reopen a representative authored edit, then restore it.
- [ ] **Asset workbench** — `res://scenes/demos/asset_workbench.tscn` → `Atlas`. Inspect Selection geometry, press F6 and click a cell to see its metadata. Save and reopen a representative authored edit, then restore it.
- [ ] **Audio service** — `res://scenes/services/game_audio.tscn` → `Music/Deck1`. Change Volume dB temporarily and verify Bus is Music. Use F5 for audible behavior. Save and reopen a representative authored edit, then restore it.

## Reusable controls

- [ ] `res://scenes/ui/components/primary_button.tscn` → `.`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/secondary_button.tscn` → `.`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/icon_button.tscn` → `.`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/input_field.tscn` → `.`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/toggle_switch.tscn` → `Toggle`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/progress_bar.tscn` → `.`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/popup_dialog.tscn` → `Content/Actions/Confirm`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/race_modal.tscn` → `Center/Dialog`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/screen_chrome.tscn` → `Back`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/multiplayer_chrome.tscn` → `Back`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/player_profile_card.tscn` → `Row/Details/Username`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/player_card.tscn` → `Row/Details/Name`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/lobby_player_card.tscn` → `Content/Vehicle/Invite`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/player_status_indicator.tscn` → `Text`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/navigation_bar.tscn` → `race_configuration`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/car_stats_card.tscn` → `Content/Stats/Nitro/Bar`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/track_card.tscn` → `Artwork`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/leaderboard.tscn` → `FirstPlace`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/leaderboard_row.tscn` → `Driver`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/coach_reply.tscn` → `Card/Content/Message`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/driver_message.tscn` → `Card/Content/Message`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/components/coach_avatar.tscn` → `ScanAnimation`. Expect a selectable native control or reusable scene with its authored properties. Change one appropriate property, save, reopen, verify and restore it. For scripted controls inspect the associated signal or root script.
- [ ] `res://scenes/ui/hud/speedometer.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/nitro_bar.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/race_timer.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/lap_counter.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/race_position_indicator.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/race_progress_indicator.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/mini_map.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/race_countdown.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/race_notification.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/player_name_indicator.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/opponent_indicator.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/pause_button.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.
- [ ] `res://scenes/ui/hud/developer_race_controls.tscn` → select its root and a child when present. Change a text, size, style or preview value, save and reopen, then restore. Confirm the HUD displays the widget in an appropriate race state.

## Three vehicles and all 18 Editor Paint combinations

- [ ] `res://scenes/race/vehicles/vortex_gt.tscn` → select `Body`, `CollisionShape2D` and root. Edit Scale, inspect the Shape resource, open the root script, then save/reopen and restore the edit.
- [ ] `vortex_gt.tscn` → root → Editor Paint. Assign `res://resources/paints/cyan.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `vortex_gt.tscn` → root → Editor Paint. Assign `res://resources/paints/yellow.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `vortex_gt.tscn` → root → Editor Paint. Assign `res://resources/paints/red.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `vortex_gt.tscn` → root → Editor Paint. Assign `res://resources/paints/purple.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `vortex_gt.tscn` → root → Editor Paint. Assign `res://resources/paints/white.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `vortex_gt.tscn` → root → Editor Paint. Assign `res://resources/paints/black.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `res://scenes/race/vehicles/phantom_rx.tscn` → select `Body`, `CollisionShape2D` and root. Edit Scale, inspect the Shape resource, open the root script, then save/reopen and restore the edit.
- [ ] `phantom_rx.tscn` → root → Editor Paint. Assign `res://resources/paints/cyan.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `phantom_rx.tscn` → root → Editor Paint. Assign `res://resources/paints/yellow.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `phantom_rx.tscn` → root → Editor Paint. Assign `res://resources/paints/red.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `phantom_rx.tscn` → root → Editor Paint. Assign `res://resources/paints/purple.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `phantom_rx.tscn` → root → Editor Paint. Assign `res://resources/paints/white.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `phantom_rx.tscn` → root → Editor Paint. Assign `res://resources/paints/black.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `res://scenes/race/vehicles/inferno_rs.tscn` → select `Body`, `CollisionShape2D` and root. Edit Scale, inspect the Shape resource, open the root script, then save/reopen and restore the edit.
- [ ] `inferno_rs.tscn` → root → Editor Paint. Assign `res://resources/paints/cyan.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `inferno_rs.tscn` → root → Editor Paint. Assign `res://resources/paints/yellow.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `inferno_rs.tscn` → root → Editor Paint. Assign `res://resources/paints/red.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `inferno_rs.tscn` → root → Editor Paint. Assign `res://resources/paints/purple.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `inferno_rs.tscn` → root → Editor Paint. Assign `res://resources/paints/white.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.
- [ ] `inferno_rs.tscn` → root → Editor Paint. Assign `res://resources/paints/black.tres`; check the body changes without F5. Verify this resource's Swatch in Inspector, save/reopen the selected reference on a disposable test, and restore the default.

## Environments and tile authoring

- [ ] `res://scenes/race/tracks/neon_district.tscn` → `Road/Markings`, `Route`, `PlayerSpawn`, `PreviewVehicles/PlayerCar` and `Gates/Checkpoint1`. Move the checkpoint, save/reopen to verify, and restore. Inspect its script and shape. Port After Dark also has SprintRoute and Editor Mode.
- [ ] `res://scenes/demos/neon_district_tileset_demo.tscn` → Road and Ground. Use native TileMap to paint and erase a scratch cell, save and reopen, then restore. Inspect its themed atlas and the shared road atlas.
- [ ] `res://scenes/race/tracks/port_after_dark.tscn` → `Road/Markings`, `Route`, `PlayerSpawn`, `PreviewVehicles/PlayerCar` and `Gates/Checkpoint1`. Move the checkpoint, save/reopen to verify, and restore. Inspect its script and shape. Port After Dark also has SprintRoute and Editor Mode.
- [ ] `res://scenes/demos/port_after_dark_tileset_demo.tscn` → Road and Ground. Use native TileMap to paint and erase a scratch cell, save and reopen, then restore. Inspect its themed atlas and the shared road atlas.
- [ ] `res://scenes/race/tracks/midnight_ridge.tscn` → `Road/Markings`, `Route`, `PlayerSpawn`, `PreviewVehicles/PlayerCar` and `Gates/Checkpoint1`. Move the checkpoint, save/reopen to verify, and restore. Inspect its script and shape. Port After Dark also has SprintRoute and Editor Mode.
- [ ] `res://scenes/demos/midnight_ridge_tileset_demo.tscn` → Road and Ground. Use native TileMap to paint and erase a scratch cell, save and reopen, then restore. Inspect its themed atlas and the shared road atlas.
- [ ] `res://resources/tilesets/racing_road_tileset.tres` → Tile Size, Terrains, and Custom Data Layers. Confirm 64×64 and all six metadata layers. On a disposable resource, change a terrain or metadata value in the TileSet editor, save/reopen, then restore.
- [ ] `res://resources/tilesets/neon_district_tileset.tres` → Tile Size, Terrains, and Custom Data Layers. Confirm 64×64 and all six metadata layers. On a disposable resource, change a terrain or metadata value in the TileSet editor, save/reopen, then restore.
- [ ] `res://resources/tilesets/port_after_dark_tileset.tres` → Tile Size, Terrains, and Custom Data Layers. Confirm 64×64 and all six metadata layers. On a disposable resource, change a terrain or metadata value in the TileSet editor, save/reopen, then restore.
- [ ] `res://resources/tilesets/midnight_ridge_tileset.tres` → Tile Size, Terrains, and Custom Data Layers. Confirm 64×64 and all six metadata layers. On a disposable resource, change a terrain or metadata value in the TileSet editor, save/reopen, then restore.

## Scripts, signals, properties and runtime

- [ ] Open `res://scenes/main/main_menu.tscn` → Footer/Assistant. Click the root's script icon, inspect `screen_requested`, and inspect the button's native `pressed` signal and saved connection.
- [ ] Open `res://scenes/main/settings.tscn` → Content/Preferences/Audio/MasterVolume/Field/Slider. Verify `value_changed` is available and that the runtime handler updates master volume.
- [ ] Open `res://scenes/race/tracks/race_gate.tscn` → root. Inspect `gate_id`, `gate_role`, and `vehicle_crossed`. Add a test connection in a scratch scene and remove it afterwards.
- [ ] Open `res://scenes/main/fusion_ai.tscn` → Conversation/Editor. Inspect `submitted`, test a message and verify one response. Test Clear and Retry.
- [ ] Press F5 from `res://scenes/main/main.tscn`. Exercise Start, Garage persistence, mock lobby, all race modes/tracks, HUD, Pause, back, Results, Rematch, FUSION AI, audio, language and window preferences. Use F8 before inspecting again.
- [ ] Run the Developer Mode command from the [guide](EDITOR_COMPONENT_GUIDE.md#run-and-test). In a hosted room simulate an opponent joining and readying, then confirm the HUD developer actions and Rematch are available.
- [ ] Reopen the working project and the GitHub-ready copy in Godot independently. Import each copy's own `project.godot`. Verify both enter the same Main Menu.


## Final separation and gameplay handover

- [ ] In Main Menu, select StartRacing, Garage, Multiplayer, Settings and QuitGame under Menu/Navigation. Open each pressed signal. Change one button's text, layout position and normal style, save and reopen, then restore.
- [ ] In Garage, select VortexGT, PhantomRX and InfernoRS under VehicleSelection/Cards. Select each Thumbnail and VehicleName. Try one image or label change. In F5 click all three cards and check the right car is selected.
- [ ] In Results, select Actions/ReturnToMainMenu and both buttons in Actions/Solo. Inspect each pressed signal. Toggle Editor Result from Solo to Victory to verify the return button stays available.
- [ ] In Race Preview, select Vehicles/PlayerCar and Vehicles/OpponentCar. Change the first car's transform and paint; confirm the second is independent. Save and reopen, then restore.
- [ ] Open each vehicle scene and inspect Body, CollisionShape2D, Nose, Tail, Shadow and all four Effects nodes. For each of the six paints assign Editor Paint to each model, save and reopen, and restore the original finish.
- [ ] Open each track and select PlayerSpawn, OpponentSpawn, Road/StartLine, Gates/Checkpoint1 and Route. Test transforms and confirm Crossing and vehicle_crossed are accessible.
- [ ] Open GameplayLayout's source. Select TrackBoundaries/LeftEdge, DrivableSurface/RoadSection000 and Respawns/Sector1Respawn in all layouts. Inspect both harbor variants, then move one harbor obstacle, inspect its Footprint and return it to its original transform.
- [ ] In a TileMap demo, open the TileSet from Road, select an atlas cell and verify all six Custom Data layers. See [Gameplay Handover](GAMEPLAY_HANDOVER.md) for the physics layer proposal.


## Fixed solo verification

- [ ] Open the difficulty scene with the game stopped. Change the root's Editor Difficulty and verify each card, route, review, Start Race and Back.
- [ ] Open Race Preview and switch Editor Difficulty to inspect all three loops, both cars, the HUD and minimap. Show PauseOverlay from its eye icon. In Race Results set Editor Result to Solo and switch Editor Difficulty.
- [ ] In Port and Midnight Ridge open GameplayLayout and inspect both edge chains, drivable sections and respawns. Confirm separate checkpoint shapes and spawn markers. In Midnight Ridge inspect all seven RockObstacles/…/Footprint polygons and check Disabled.
- [ ] From F5 run every fixed difficulty through Pause and Results. Verify the simulated lap values and the separate time policy. Repeat with Arabic enabled.
