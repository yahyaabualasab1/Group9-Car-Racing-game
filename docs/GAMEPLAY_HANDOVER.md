# Gameplay handover for Iman

Use Godot 4.7.2, open the named source with the game stopped, and select the node in **2D → Scene → Local**. Open attached scripts from the script icon. Inspect native events from **Signals**. If an instance has internal children, use its scene icon to open the source, or use **Editable Children** for a local override.

## Scenes and configuration

| Element | Scene | Local node | Type and editable fields | Script / signal | Status and future work | Editor evidence |
| --- | --- | --- | --- | --- | --- | --- |
| Race owner | `scenes/main/race_preview.tscn` | `.` | Node2D. World, Vehicles, GameplayHUD | `scripts/race/race_preview.gd`, `race_finished(result)`, `return_requested` | Hosts mock provider. Connect real race state and completion here. | `race_preview_PlayerCar.jpg` |
| Player | `scenes/main/race_preview.tscn` | `Vehicles/PlayerCar` | CharacterBody2D. Transform, Editor Paint, Driving Profile, collision | `scripts/race/preview_car.gd` | Vortex instance. Attach a controller or extend the presentation script. | `race_preview_PlayerCar.jpg` |
| Opponent | Same as above | `Vehicles/OpponentCar` | Independent CharacterBody2D, same fields | `scripts/race/preview_car.gd` | Phantom instance. Attach opponent input or network authority as appropriate. | `race_preview_OpponentCar.jpg` |
| Model roots | `scenes/race/vehicles/vortex_gt.tscn`, `phantom_rx.tscn`, `inferno_rs.tscn` in the same folder | `.` | CharacterBody2D. Vehicle ID, Showroom Spec, Editor Paint, optional Driving Profile, Transform | `scripts/race/preview_car.gd` | Three reusable PackedScenes. Keep the scale, collision and script ownership per instance. | `vortex_gt_root.jpg`, `phantom_rx_root.jpg`, `inferno_rs_root.jpg` |
| Sprite and hitbox | Same model scenes | `Body`, `CollisionShape2D` | Sprite2D (Texture, Region, Scale); local RectangleShape2D (Size) | Preview car root script | Top-down sprites and independently owned hitbox resources. | `phantom_rx_collision.jpg` |
| Vehicle effects and anchors | Same model scenes | `Shadow`, `Effects/Underglow`, `Effects/FrontLighting`, `Effects/RearLighting`, `Effects/Nitro`, `Nose`, `Tail` | Node2D visual layers and Marker2D transforms | Preview car root draw handlers | Editable visibility and transforms. Link nitro and lighting to real gameplay events as needed. | Vehicle root and collision captures |
| Spawn and route | Three `scenes/race/tracks/<track>.tscn` scenes listed below | `PlayerSpawn`, `OpponentSpawn`, `Route`; Port also has `SprintRoute` | Marker2D transforms and Path2D Curve2D | `scripts/race/preview_environment.gd` | Use markers for a real grid and paths for progress. The mock reads its own path model. | `<track>_spawn.jpg` |
| Start, finish and gates | Same track scenes | `Road/StartLine`, `Road/FinishLine`, `Gates/Checkpoint1`–`Checkpoint3`; Neon `Gates/StartFinish`, Port `Start`, `CircuitFinish`, `SprintFinish`, Ridge `Start`, `Finish` | Node2D art; Area2D, editable Crossing shape and Gate ID/Role | `scripts/race/race_gate.gd`, `vehicle_crossed(gate_id, gate_role, vehicle)` | The closed-loop Neon start doubles as the finish. For Port choose the current mode's finish. Enable and use only the intended gates. Iman implements ordered crossing, lap counts and finish rules. | `<track>_checkpoint.jpg` |
| Boundaries | Track → GameplayLayout source | `<variant>/TrackBoundaries/LeftEdge`, `RightEdge`; Port `QuayWall` | StaticBody2D with local segment-chain resources and a harbor wall shape | Attach or connect in the gameplay layer as needed | Authored along the visible road width at 114 px. Geometry is saved and can be edited in the Inspector. | `<track>_boundary.jpg` |
| Off-track interface | Track → GameplayLayout source | `<variant>/DrivableSurface/RoadSection000` and neighboring sections | Area2D with editable convex CollisionPolygon2D sections, monitoring initially off | `body_entered`, `body_exited` | Covered area is the drivable corridor. Interpret departure after spawn, filter the two racers and coordinate adjoining sections when implementing detection. | `<track>_offtrack.jpg` |
| Respawn | Track → GameplayLayout source | `<variant>/Respawns/StartRespawn`, `Sector1Respawn` through `Sector3Respawn` | Marker2D positions and rotations | Gameplay controller owns selection | Ready as editable placement points. | `<track>_respawn.jpg` |
| Harbor obstacles | `scenes/race/tracks/port_after_dark_integration.tscn` | `Circuit/Obstacles` or `Sprint/Obstacles` → a named Container instance | StaticBody2D, paint/transform, Artwork and local Footprint | `scripts/race/shipping_container.gd` draws the approved container art | Existing containers have individual art, transforms and shapes. Configure collisions and any gameplay response later. | `port_obstacle.jpg`, `port_obstacle_collision.jpg` |
| Tile surfaces | `scenes/demos/<track>_tileset_demo.tscn` | Ground, Road, Markings, Environment, Lighting and Boundaries | TileMapLayer, TileSet terrain and Custom Data | Inspector; engine TileData API | Four 64 × 64 TileSets in `resources/tilesets/`. The road TileMap is a separate demo/authoring option. | `22_tileset.jpg`, `24_custom_data.jpg` |
| HUD and results | `scenes/ui/hud/gameplay_hud.tscn`, `scenes/main/race_results.tscn` | GameplayHUD root and Results root | CanvasLayer and Control | `gameplay_hud.gd`, `race_results.gd` and `race_hud_state.gd` | Feed live telemetry and final result data through the existing interfaces. | `06_gameplay_hud.jpg`, `results_ReturnToMainMenu.jpg` |

The track IDs are `neon_district`, `port_after_dark` and `midnight_ridge`. The authored track files are `scenes/race/tracks/<track>.tscn`. Their editable collision, respawn and obstacle source scenes are `scenes/race/tracks/<track>_integration.tscn`, instanced under **GameplayLayout**. The variant is **Default** in Neon District and Midnight Ridge. Port has **Circuit** and **Sprint**, with the active layout exposed by `world.active_layout`. Set the Port root's **Editor Mode** to preview a variant. Standalone track previews have two editor-only Car instances under PreviewVehicles; the race owns the actual slots under Vehicles.

The road and paint still use the approved art. Ship and crane groups, the city streets, rooftop/plaza details, city background light dots and distant ridge contour/foliage remain decorative rendering. There are no additional gameplay cones, rocks or tree blockers. Race-boundary shapes sample the authored route. If you change the road width, a curve or the transform of the Road art, realign both boundary edges and the saved surface polygons. A separate TileMap baseline is available in the demo scenes.

## Paint and real vehicle tuning

Assign a finished resource from `resources/paints/` to a car root's **Editor Paint**. Preview changes apply to a material created for that instance. A shared paint resource intentionally propagates its edits. To change one car only, use the assigned resource menu **Make Unique**, or duplicate it in FileSystem and assign the duplicate to that car. Test by saving and reopening the car or parent scene. The top-down shader masks the matching colored body tones, retaining its existing selective treatment of trim, windows, rubber and lights. The Garage and Main Menu keep their cinematic assets and separate paint shader.

**Showroom Spec** points to `resources/vehicles/<model>.tres`. Its 0–100 values are UI ratings. **Driving Profile** is an optional resource of type `vehicle_driving_profile.gd`. Zero fields mean unset; no tuning values are approved. Do not feed these placeholders into an actual controller before choosing and calibrating them.

## Proposed collision layers

| Layer | Purpose | Gameplay configuration |
| --- | --- | --- |
| 1 | Player vehicle | Enable on player, mask opponent, boundaries and obstacles as required |
| 2 | Opponent vehicle | Enable on opponent, mask player, boundaries and obstacles |
| 3 | Road boundaries | Enable on active layout TrackBoundaries |
| 4 | Obstacles | Enable on active harbor containers |
| 5 | Gate sensors | Gates need monitor masks for layers 1 and 2. A sensor layer is optional for body detection. |
| 6 | Drivable surface sensor | Set mask 1 and 2 and enable monitoring on the active layout only |

The shipped car bodies, boundary bodies and obstacle bodies use zero collision layer/mask. The drivable surface Area2D is non-monitoring and uses mask zero. Gates have mask 1 and monitoring off. Selecting a visual variant is independent from physics activation. For real driving, enable only the active track and route variant before attaching signal handlers.

## Where to start

1. Connect the real controller at the existing launch boundary in `scripts/screens/screen_router.gd`, which emits `race_start_requested(settings, loadout)`. Inspect the race preview's World, Vehicles and UI wiring. Use the existing InputMap actions created in `scripts/state/game_settings.gd` for accelerate, brake, left/right steering, handbrake, nitro and pause.
2. Add an inheriting or composed driving controller to each CharacterBody2D. Start it at the selected track's spawn Marker2D. Decide the units and values before implementing movement, acceleration, braking, steering, drifting and nitro. The demo model switch changes the slot's sprite art, keeping its authored body and shape.
3. Activate the intended boundaries, obstacles and sensors. For a TileMap-based course check `surface_type`, `is_drivable`, `traction_multiplier`, `speed_multiplier`, `is_hazard` and `is_track_boundary` from the Road or relevant layer's TileData. The path-based demo uses the saved corridor as the future native off-track detection interface.
4. Connect the gate and area signals, then implement checkpoint order, laps, timing, position, respawn policy, finish rules and final result in the real race logic. The mock provider in `scripts/race/mock_race_provider.gd` still supplies demo telemetry in the shipped run.
5. Wire real telemetry to the HUD and the completion payload to Results using the existing contracts in [Integration Guide](INTEGRATION_GUIDE.md). Test both the solo and lobby routes with their existing UI.

See the [Editor checklist](EDITOR_ACCEPTANCE_CHECKLIST.md) and [verification report](QA_EDITOR_COMPONENTS.md). The editor images are stored locally under `qa_screens/component_verification/final_separation/`.

## Difficulty visuals and gameplay integration still required

| Difficulty | Approved display | Authored track |
| --- | --- | --- |
| Level 1 – Easy | 1 lap, no time limit | `scenes/race/tracks/neon_district.tscn`, original curve |
| Level 2 – Medium | 3 laps, fixed time limit | `scenes/race/tracks/port_after_dark.tscn`, updated Circuit `Route` |
| Level 3 – Hard | 5 laps, shorter time limit than Medium | `scenes/race/tracks/midnight_ridge.tscn`, closed `Route` with seven rock instances |

The approved design does not specify numeric cap values. Get those values from the design owner before implementing caps. The existing demo takes separately selected lap and time-trial settings. The approved values on the cards are informational. No timer, lap logic, collision response, race-results logic or networking logic was edited.

- `scripts/screens/screen_router.gd` routes Start Racing directly to Race Configuration. Integrate a difficulty step or typed preset into the route and carry the selected difficulty into the race setup payload.
- `scripts/data/track_catalog.gd` currently permits only Sprint and Time Trial on Midnight Ridge, and retains illustrative route arrays for the large Race Configuration map. A later implementation needs a proper Hard circuit option, the new geometry as its common map source and a clear policy for the original Port Sprint alternative.
- `scripts/screens/race_configuration.gd` keeps lap and timer selections independent. `scripts/data/race_configuration.gd` permits laps only when Circuit has no time cap and permits a cap only when Time Trial has no laps. The approved Medium and Hard combinations need a revised UI/state contract. `scripts/race/mock_race_provider.gd` and `scripts/race/race_hud_state.gd` own the current demo values.
- `scripts/hud/gameplay_hud.gd` renders the lap counter, elapsed/remaining timer and pause summary from the race state. `scripts/screens/race_results.gd` renders completed laps for Circuit and elapsed/finish data from the result payload. Pass the selected difficulty and approved rules into these views when they are supported. The gameplay minimap already reads the sampled Curve2D via the existing provider.
- The shared Medium and Hard Curve2D resources now change the route sampled for mock motion and the minimap. Closing Hard also means its old Sprint demo finishes at the same point where it started, and the existing closed-path Time Trial sampler wraps. The original Port Sprint curve and its mode remain available.

### Geometry realignment before enabling collisions

- **Easy**. The Neon District scene and route resource were not changed.
- **Medium**. In `port_after_dark_integration.tscn`, `Circuit/TrackBoundaries`, `Circuit/DrivableSurface` and `Circuit/Respawns` still follow the old circuit. The existing `PlayerSpawn` is about 59 px from the new centerline, slightly past the nominal 57 px road half-width. `Gates/Start` and `Gates/CircuitFinish` are about 42 px from the centerline and no longer at the new visual seam at (340, 789). `Checkpoint2` is about 51 px off the centerline. Realign all gates, both player spawns, respawns and any container footprints near the road. The editor-only preview car poses were updated separately.
- **Hard**. In `midnight_ridge_integration.tscn`, `Default/TrackBoundaries` and `Default/DrivableSurface` lack the new north/west return leg. Rebuild the closed corridor, validate all `Default/Respawns`, orient the existing checkpoints to current tangents and add coverage for the return leg. The former finish at (1632.4, 225) is now an intermediate point. The visual start/finish seam is (271.2, 737). The seven `RockObstacles` children have visual polygons only. Use their authored positions to place dedicated collision shapes when gameplay calls for them.
