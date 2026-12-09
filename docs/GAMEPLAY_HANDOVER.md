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


## Fixed solo contract and prepared geometry

The solo UI passes `difficulty_id` alongside the existing configuration keys. Easy is Neon District, 1 lap, no cap. Medium is Port After Dark Circuit, 3 laps, a fixed cap. Hard is Midnight Ridge, 5 laps, a shorter cap than Medium. A preview always has `time_limit_seconds = null`; the HUD shows the approved time policy separately from elapsed mock telemetry. `scripts/data/difficulty_presets.gd` contains the approved preset data, with no invented numeric caps. The existing provider still generates simulated lap and result values.

Medium Circuit and Hard Default have replacement LeftEdge/RightEdge chains sampled at the 57 px road half-width, authored convex corridor sections, and new editable spawn/gate/respawn transforms. Three inside offsets in Hard were trimmed where they folded back at tight hairpins. Both edge chains are continuous and have no self-intersections. The harbor retains the original container instances and shifted footprints near the new circuit. Port's legacy Sprint route and its separate integration layer remain in the project. Hard rocks use independently editable, disabled `CollisionPolygon2D` footprints inside seven StaticBody2D instances with zero layer/mask. Their roots are about 70 px from the centerline. Geometry was checked as authored data. Driving clearance, collision response, sensor thresholds and sequencing still require gameplay validation. Use one common start/finish seam for circuit crossings when that real logic is implemented.

Production responsibilities remain real driving, lap and checkpoint rules, timing, numerical caps, penalties, physical response, automatic respawn and actual race outcomes.
