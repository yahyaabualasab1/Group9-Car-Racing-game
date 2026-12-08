# Phase 6 QA

Validated with Godot 4.7.2 using the OpenGL Compatibility renderer. Graphical captures come from the running Godot game viewport. The normal project still launches the Main Menu at the existing window size. QA uses separate Windows `APPDATA` profiles under `.godot/phase6_qa/`.

## Verification

- Phase 6 passed headless and rendered at 1280 × 720, 1440 × 810, and fullscreen 1920 × 1080. The Phase 4 and Phase 5 suites passed headless with the updated race start navigation.
- Solo starts from **Start Racing → Confirm Settings**. Host start requires valid room settings and two connected ready racers. A ready guest cannot start. Both roster entries, vehicle and paint IDs, room code, and connection state reach the race preview.
- Checked all three environments against the selected track. The local test uses Cyan Vortex, Yellow Inferno, and Matte Black Phantom to exercise all three original top-down sprites and paint mappings.
- Confirmed countdown event order, automatic progression without Developer Mode, speed interpolation, nitro depletion/recharge, position and lap changes, final lap warning, Sprint progress, Time Trial limit, moving map markers and player names.
- Escape opens the solo overlay and freezes the simulated clock and vehicle. The 1v1 pause overlay keeps telemetry running. The rendered run uses a mouse click on the Pause button. After disconnection, both opponent markers disappear and the finish payload records DNF. Resume and Return work. Returning from multiplayer retains the original room and its identities.
- Verified that finish emits once, records track and session IDs, and supplies best lap for Circuit only. Validated final time, rankings, and absence of finishing metrics for the disconnected racer.
- Reviewed the game viewport for clipping, visibility of the track, and timer/lap readability. Fixed the right-to-left rendering of lap numbers and a stale GO panel during telemetry jumps.
- Verification covered Main Menu routing, Garage paint/customization and its saved data, Multiplayer Entry and room behavior, host and guest rules, Race Configuration validity and save, and preserved room state. Checked normal and explicitly enabled Developer Mode.

## Game captures

| View | 1280 × 720 | 1440 × 810 | 1920 × 1080 |
| --- | --- | --- | --- |
| Circuit HUD | [PNG](../qa_screens/phase6/circuit_neon_1280x720.png) | [PNG](../qa_screens/phase6/circuit_neon_1440x810.png) | [PNG](../qa_screens/phase6/circuit_neon_1920x1080.png) |
| Sprint HUD | [PNG](../qa_screens/phase6/sprint_port_1280x720.png) | [PNG](../qa_screens/phase6/sprint_port_1440x810.png) | [PNG](../qa_screens/phase6/sprint_port_1920x1080.png) |
| Time Trial HUD | [PNG](../qa_screens/phase6/time_trial_ridge_1280x720.png) | [PNG](../qa_screens/phase6/time_trial_ridge_1440x810.png) | [PNG](../qa_screens/phase6/time_trial_ridge_1920x1080.png) |
| 1v1 HUD | [PNG](../qa_screens/phase6/multiplayer_1v1_1280x720.png) | [PNG](../qa_screens/phase6/multiplayer_1v1_1440x810.png) | [PNG](../qa_screens/phase6/multiplayer_1v1_1920x1080.png) |
| Countdown | [PNG](../qa_screens/phase6/countdown_1280x720.png) | [PNG](../qa_screens/phase6/countdown_1440x810.png) | [PNG](../qa_screens/phase6/countdown_1920x1080.png) |
| Nitro active | [PNG](../qa_screens/phase6/nitro_active_1280x720.png) | [PNG](../qa_screens/phase6/nitro_active_1440x810.png) | [PNG](../qa_screens/phase6/nitro_active_1920x1080.png) |
| Final lap | [PNG](../qa_screens/phase6/final_lap_1280x720.png) | [PNG](../qa_screens/phase6/final_lap_1440x810.png) | [PNG](../qa_screens/phase6/final_lap_1920x1080.png) |
| Finish | [PNG](../qa_screens/phase6/finish_1280x720.png) | [PNG](../qa_screens/phase6/finish_1440x810.png) | [PNG](../qa_screens/phase6/finish_1920x1080.png) |
| Neon District | [PNG](../qa_screens/phase6/neon_district_1280x720.png) | [PNG](../qa_screens/phase6/neon_district_1440x810.png) | [PNG](../qa_screens/phase6/neon_district_1920x1080.png) |
| Port After Dark | [PNG](../qa_screens/phase6/port_after_dark_1280x720.png) | [PNG](../qa_screens/phase6/port_after_dark_1440x810.png) | [PNG](../qa_screens/phase6/port_after_dark_1920x1080.png) |
| Midnight Ridge | [PNG](../qa_screens/phase6/midnight_ridge_1280x720.png) | [PNG](../qa_screens/phase6/midnight_ridge_1440x810.png) | [PNG](../qa_screens/phase6/midnight_ridge_1920x1080.png) |
| 1v1 pause | [PNG](../qa_screens/phase6/multiplayer_pause_1280x720.png) | [PNG](../qa_screens/phase6/multiplayer_pause_1440x810.png) | [PNG](../qa_screens/phase6/multiplayer_pause_1920x1080.png) |
| Opponent disconnected | [PNG](../qa_screens/phase6/opponent_disconnected_1280x720.png) | [PNG](../qa_screens/phase6/opponent_disconnected_1440x810.png) | [PNG](../qa_screens/phase6/opponent_disconnected_1920x1080.png) |

## Reproduce

Use F5 to launch the normal project and choose **Start Racing**. Select the track and mode, then press **Confirm Settings**. Use Escape or the Pause button to check the overlay. For 1v1, run the Godot executable with `--path . -- --developer-mode`. In a new room use **Dev Mode · Simulation → Simulate Join**, **Ready Up**, **Remote Ready**, and **Start Race**. The race's developer panel can advance time, jump to the final lap, simulate a disconnection, or end the race.

For the automated suite, set `APPDATA` to an isolated directory under `.godot/phase6_qa/` in a temporary PowerShell session and run Godot with `--headless --path . --scene res://scenes/qa/gameplay_hud_qa.tscn`. Append `-- --developer-mode` for the development-control check. Replace `--headless` with `--resolution 1440x810` to produce graphical captures. Use fullscreen on a 1920 × 1080 display for the full-size captures.

## Changed files

- HUD: `scenes/ui/hud/` and `scripts/hud/` contain the reusable components and CanvasLayer.
- Race demo: `scenes/main/race_preview.tscn` and `scripts/race/` contain the preview environment, sprites, paint shader, conceptual path adapter, telemetry model, provider, and scene wiring.
- Routing and shared player data: `scripts/screens/screen_router.gd`, `race_configuration.gd`, `multiplayer.gd`, `garage_screen.gd` in the same folder, `scripts/state/ui_state.gd`, and `scripts/components/player_profile_card.gd`.
- Configuration legibility: `scripts/components/track_route_preview.gd` and `lobby_player_card.gd` in the same folder.
- Tests: `scenes/qa/gameplay_hud_qa.tscn`, `scripts/qa/gameplay_hud_qa.gd`, and the updated Phase 4 and Phase 5 scripts in `scripts/qa/`.
- Delivery: `assets/race_cars/`, `qa_screens/phase6/`, README, UI Guide, and Integration Guide.

## Scope and artwork

This phase demonstrates UI using scripted motion and conceptual tracks. Circuit uses a 14-second mock lap. Sprint runs for 31 seconds. Time Trial honors a configured cap. The Unlimited preview showcases a finish after 39 seconds with no displayed time limit. There is no vehicle physics or real networking. The pause and finish overlays are temporary, and the latest mock result is held in memory for the next phase.

The three original top-down sprites use the built-in ImageGen tool. Body color is adapted by the preview paint shader. Godot draws the track surfaces, layouts, buildings, trees, lights, and effects as separate scene content.

**`assets/race_cars/vortex_gt.png`**

> Use case: stylized-concept. Original 2D top-down street racing game vehicle sprite for RACE FUSION, coherent game art, exotic rounded cyan supercar, wide vented hood, angular white headlamps. TRUE orthographic 90 degree overhead looking straight down: FRONT points exactly upwards, rear points straight down, zero perspective, only the roof, hood, four wheels edges, windows and upper surfaces visible. Entire single car centered vertically on square genuine transparent canvas, generous equal clear margin, body fills approximately 78% of height, normal real-world length-to-width ratio. Original fictional vehicle, no logos, no text, no checkerboard, no floor, no cast shadow, no trail. Photoreal-stylized arcade look with clean vivid body panels and black neutral body trim. Crisp separations, visible window/windshield, wheels, headlights and red tail lamps. Neutral silver studio reflections; keep all glass gray-black so only painted body can recolor.

**`assets/race_cars/phantom_rx.png`**

> Use case: stylized-concept. Original 2D top-down street racing game vehicle sprite for RACE FUSION, coherent game art, retro squared-off Japanese drift coupe midnight vivid purple, rectangular old-school white headlamps, wide fenders and broad black wing. TRUE orthographic 90 degree overhead looking straight down: FRONT points exactly upwards, rear points straight down, zero perspective, only the roof, hood, four wheels edges, windows and upper surfaces visible. Entire single car centered vertically on square genuine transparent canvas, generous equal clear margin, body fills approximately 78% of height, normal real-world length-to-width ratio. Original fictional vehicle, no logos, no text, no checkerboard, no floor, no cast shadow, no trail. Photoreal-stylized arcade look with clean vivid body panels and black neutral body trim. Crisp separations, visible window/windshield, wheels, headlights and red tail lamps. Neutral silver studio reflections; keep all glass gray-black so only painted body can recolor.

**`assets/race_cars/inferno_rs.png`**

> Use case: stylized-concept. Original 2D top-down street racing game vehicle sprite for RACE FUSION, coherent game art, red track-focused angular wedge coupe, black rear wing, black front splitter, triangular white headlamps. TRUE orthographic 90 degree overhead looking straight down: FRONT points exactly upwards, rear points straight down, zero perspective, only the roof, hood, four wheels edges, windows and upper surfaces visible. Entire single car centered vertically on square genuine transparent canvas, generous equal clear margin, body fills approximately 78% of height, normal real-world length-to-width ratio. Original fictional vehicle, no logos, no text, no checkerboard, no floor, no cast shadow, no trail. Photoreal-stylized arcade look with clean vivid body panels and black neutral body trim. Crisp separations, visible window/windshield, wheels, headlights and red tail lamps. Neutral silver studio reflections; keep all glass gray-black so only painted body can recolor.

