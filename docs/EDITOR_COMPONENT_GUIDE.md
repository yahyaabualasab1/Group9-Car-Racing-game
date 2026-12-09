# RACE FUSION · Godot Editor Component Guide

## Open the project

1. Use **Godot 4.7.2 Standard** with the Compatibility renderer. On Yahya's PC, the working project is `C:\Users\lenovo\Documents\ChatGPT\Car Racing game\project.godot`.
2. Open Godot Project Manager, choose **Import**, select that `project.godot`, and choose **Import & Edit**. A teammate opens the `project.godot` at the root of their Git checkout.
3. Wait for assets to import. Press **F8** if a game is open, then click **2D**. Use **FileSystem** for files, **Scene → Local** for authored nodes, and **Inspector** for the selected node.
4. Double-click a `.tscn` file. If it opens outside the view, select its root and choose **View → Frame Selection** or **Shift+F**. In container layouts, edit minimum size, size flags or separation to keep responsive placement.
5. The icon beside a scene instance opens the reusable original. The script icon opens its attached GDScript. For a native node, select its **Signals** tab, or use **Attach Script** if it needs new behavior. An ordinary Label or Sprite2D can use its parent controller.

## Open and edit each screen before running

Paths below start at the project's `res://`. Find the file by name in the FileSystem filter, then double-click it. Select the indicated node in the Local tree.

| Screen | Scene | Select and try | Controller |
| --- | --- | --- | --- |
| Main Menu | `scenes/main/main_menu.tscn` | Expand `Menu/Navigation` and select StartRacing, Garage, Multiplayer, Settings or QuitGame directly. Assistant is in `Footer/Assistant`. | `scripts/screens/main_menu.gd` and `screen_router.gd` |
| Garage | `scenes/main/garage.tscn` | Select `Showcase/VehicleArtwork`, VortexGT, PhantomRX or InfernoRS under `VehicleSelection/Cards`. Expand a card for Thumbnail and VehicleName, a swatch under `PaintSelection/Swatches`, or show `DiscardOverlay` using its eye icon. | `scripts/screens/garage_screen.gd` |
| Multiplayer Entry | `scenes/main/multiplayer_entry.tscn` | Edit `RoomAccess/Code.placeholder_text`. Inspect Create, Join, Notice, and ConnectionProgress. | `scripts/screens/multiplayer_entry.gd`, `multiplayer.gd` |
| 1v1 Lobby | `scenes/main/multiplayer_lobby.tscn` | Edit `RaceTray/Ready`. Open `Matchup/DriverOne` or `DriverTwo` as a scene. The shared controller and room dialog are in `scenes/main/multiplayer.tscn`. | `scripts/screens/multiplayer_lobby.gd`, `multiplayer.gd` |
| Race Configuration | `scenes/main/race_configuration.tscn` | Select `Content/TrackSelect/TrackNavigation`, the track cards, or `Content/RaceOptions/Modes`. Show `Duration` and hide `Laps` to inspect Time Trial layout. | `scripts/screens/race_configuration.gd` |
| Race World | `scenes/main/race_preview.tscn` | Expand `World`, `Vehicles` and `GameplayHUD`. Toggle the World children to view a different track. | `scripts/race/race_preview.gd` |
| Gameplay HUD | `scenes/ui/hud/gameplay_hud.tscn` | Expand `Surface/SpeedAndNitro` and open the Speedometer or NitroBar scene to select the labels. Show Countdown or Notifications using the eye icon. | `scripts/hud/gameplay_hud.gd` and each widget's script |
| Pause | `scenes/ui/hud/pause_menu.tscn` | Select `PausePanel/Resume` or `PausePanel/Detail`. Open `Confirmation` separately to see its controls. | `scripts/hud/pause_menu.gd` |
| Results | `scenes/main/race_results.tscn` | Select the root and change **Editor Result** to Solo, Victory, Defeat, DNF, Disconnection, or Rematch waiting. Select `Actions/ReturnToMainMenu`, `Actions/Solo/RaceAgain` or `Actions/Solo/ChangeRaceSettings` directly. | `scripts/screens/race_results.gd` |
| Settings | `scenes/main/settings.tscn` | Expand `Content/Preferences`. Only Audio starts visible. Use the eye icons to show one category at a time, then restore Audio. | `scripts/screens/settings_screen.gd` |
| FUSION AI | `scenes/main/fusion_ai.tscn` | Select `Conversation/Editor`, `Send`, `Retry`, `Notice`, `Coach/Suggestions`, or open `Coach/Avatar` for its animation. | `scripts/screens/assistant_screen.gd`, `scripts/components/coach_input.gd` |
| Main entry and router | `scenes/main/main.tscn` | Open `MainMenu` from its scene icon or select `MainMenu/Footer/Assistant`. F5 always uses this router. | `scripts/screens/screen_router.gd` |
| Tile workbench | `scenes/demos/asset_workbench.tscn` | Select `Atlas`, `Atlas/Selection` or `Details`. The workbench runs standalone with F6. | `scripts/demos/asset_workbench.gd` |
| Audio players | `scenes/services/game_audio.tscn` | Expand `Music` and `Effects`, select an AudioStreamPlayer and inspect its bus. The autoload plays these at runtime. | `scripts/state/game_audio.gd` |

### Settings paths

In `scenes/main/settings.tscn`, every category is under `Content/Preferences`. Toggle the previous category off and the new one on for inspection.

| Category | Select | What to edit |
| --- | --- | --- |
| Audio | `Audio/MasterVolume/Field/Slider` | Range, step or default preview. MusicVolume, SoundEffects and Mute are sibling rows. |
| Graphics | `Graphics/EffectsQuality/Field/Dropdown` | Items and caption. Motion, lighting, particles, VSync and Frame Limit have their own rows. |
| Display | `Display/Resolution/Field/Dropdown` | Window resolution labels. WindowMode controls fullscreen. Confirmation is a separate overlay. |
| Controls | `Controls/Pause/Field/Binding` | Button appearance, then inspect the other action rows. Conflict feedback uses `Content/SaveStatus`. |
| Language | `Language/InterfaceLanguage/Field/Dropdown` | English and Arabic entries. Translation messages come from `assets/localization/ui.csv`. |

## Edit a button and inspect its signal

1. Open `scenes/main/main_menu.tscn` and select `Footer/Assistant`.
2. Change **Text** to a temporary label. In the Inspector's **Signals** tab expand **pressed**. Its scene connection leads to `_open_assistant`.
3. Click the script icon on Assistant to open the secondary button style script. Click the MainMenu root's script icon to inspect the handler and the `screen_requested` signal.
4. Press **Ctrl+S**, close its scene tab and open that file again. The label should persist. Use **F5**, click the button to test, then **F8**. Restore the original text and save.
5. A button may use an existing shared script. Add a script via **Attach Script** to a suitable unscripted node or controller, and use the Signals panel to connect its event.

### Repeat for the corrected components

- Main Menu: select `Menu/Navigation/Garage`. Change Text or Layout → Transform → Position and confirm that the other four buttons keep their offsets. Repeat with StartRacing, Multiplayer, Settings and QuitGame. The direct `pressed` connection goes to `Navigation` and retains the corresponding route ID.
- Garage: select each card, then edit its Thumbnail → Texture or VehicleName → Text. Select the card root to edit Focus, Theme Overrides or access its `pressed` signal. The controller maps the signal to the authored vehicle ID. Preview by choosing each card in F5.
- Results: set the root's Editor Result to Solo and expand Actions. Select ReturnToMainMenu, then open Solo to find RaceAgain and ChangeRaceSettings. Inspect each direct pressed connection and make a temporary text or position edit.
- Race Preview: expand Vehicles and select PlayerCar and OpponentCar one at a time. Adjust rotation in the Inspector and check that the second car keeps its transform. The script on each root can be extended for gameplay. Restore temporary edits after saving and reopening.

## Vehicles and colors

Open `scenes/race/vehicles/vortex_gt.tscn`, `scenes/race/vehicles/phantom_rx.tscn`, or `scenes/race/vehicles/inferno_rs.tscn`. All inherit `race_car.tscn`.

- The root is a **CharacterBody2D**. Use Transform for position, rotation and scale. Use the root script `scripts/race/preview_car.gd` to inspect demo presentation.
- **Body** is a Sprite2D. Its Texture is top-down art from `assets/race_cars/`. Adjust Texture, Region, and Scale there. Garage and Main Menu use separate illustrations under `assets/cars/final/`. Their catalog resources are in `resources/vehicles/`.
- **CollisionShape2D** holds the rectangle shape. **Nose** and **Tail** are Marker2D attachment points. **Shadow**, **Effects/Underglow**, **Effects/FrontLighting**, **Effects/RearLighting**, and **Effects/Nitro** are selectable visual nodes.
- Select the car root. Drop a paint `.tres` from FileSystem into **Editor Paint** in the Inspector. The top-down shader updates immediately. On the paint resource, edit **Swatch** for the top-down view, or **Hue**, **Saturation**, and **Brightness** for cinematic art. Save the resource to change its shared value. Restore the original selected reference when doing a test only.
- To add another finish, duplicate a paint resource, set its unique ID and display values, register it in `scripts/data/vehicle_catalog.gd`, and add a Garage swatch instance carrying that reference. Add its translation labels in `assets/localization/ui.csv`.

| Finish | Resource |
| --- | --- |
| Electric Cyan | `resources/paints/cyan.tres` |
| Neon Yellow | `resources/paints/yellow.tres` |
| Crimson Red | `resources/paints/red.tres` |
| Midnight Purple | `resources/paints/purple.tres` |
| Arctic White | `resources/paints/white.tres` |
| Matte Black | `resources/paints/black.tres` |

## Tracks and the native TileSet editor

| Track | Editable track scene | TileMap demo |
| --- | --- | --- |
| Neon District | `scenes/race/tracks/neon_district.tscn` | `scenes/demos/neon_district_tileset_demo.tscn` |
| Port After Dark | `scenes/race/tracks/port_after_dark.tscn` | `scenes/demos/port_after_dark_tileset_demo.tscn` |
| Midnight Ridge | `scenes/race/tracks/midnight_ridge.tscn` | `scenes/demos/midnight_ridge_tileset_demo.tscn` |

- In a track, select Ground, Road, Markings, Lights, StartLine, FinishLine, and Scenery. Port also has CargoShip, Cranes, and separately selectable shipping containers. City background buildings and ridge foliage are grouped decoration. Menu and configuration artwork are single illustration textures.
- Expand `GameplayLayout` and open its source scene to work directly on boundaries, drivable surface, respawn markers and Port obstacles. [Gameplay handover](GAMEPLAY_HANDOVER.md) has the exact paths. Move `PlayerSpawn` and `OpponentSpawn`; select a car under `PreviewVehicles` to move the editor preview separately. `Gates` contains Area2D instances with an editable collision shape and `vehicle_crossed(gate_id, gate_role, vehicle)` in `scripts/race/race_gate.gd`.
- Select `Route` and edit the points using Path2D's toolbar. Save its external Curve2D. Port has a separate `SprintRoute` and the root's **Editor Mode** switches what the editor draws. Review spawn and gate positions after moving a route.
- Open a TileMap demo. Select Ground, Road or its matching boundary/decor layer in the scene tree. At the bottom use **TileMap** to paint or erase tiles and the **Terrains** tab to try a terrain connection. In the Inspector click its Tile Set resource, then use the **TileSet** bottom panel. Select an atlas tile and switch to **Paint** to inspect or change terrain bits and custom metadata. Save the `.tres` with the resource menu, and save the scene separately for painted cells.
- TileSet paths are `resources/tilesets/racing_road_tileset.tres`, `neon_district_tileset.tres`, `port_after_dark_tileset.tres`, and `midnight_ridge_tileset.tres` in that folder. Tiles are 64×64. The six custom fields are `surface_type`, `is_drivable`, `traction_multiplier`, `speed_multiplier`, `is_hazard`, and `is_track_boundary`. The live race demo uses Path2D and drawing layers. The editable TileMap demos can be instanced or used as a starting point for a gameplay level.

## Shared components and dialogs

Open any original file under `scenes/ui/components/` or `scenes/ui/hud/`. For independent editing, select the named child in the original file. To reuse it, drag its `.tscn` into the current scene tree. Set its instance properties in the Inspector. Right-click an instance and use **Editable Children** only for changes that belong to that instance. Use the same style resources and signal connections when reusing components.

- `primary_button.tscn`, `secondary_button.tscn`, `icon_button.tscn`, `input_field.tscn`, `toggle_switch.tscn`, `progress_bar.tscn`: native button signals, text input, toggle, range, and shared style.
- `popup_dialog.tscn` and `race_modal.tscn`: edit Title, Body, Confirm and Cancel. The popup exposes `confirmed` and `cancelled`. Show the parent overlay using its eye icon to see it before execution.
- `player_profile_card.tscn`, `lobby_player_card.tscn`, `player_card.tscn`, `player_status_indicator.tscn`, `track_card.tscn`, `car_stats_card.tscn`: inspect child Art, Caption, Bar or Card nodes. Lobby state enters through `render(player, local_id, host_id)`; statistics through `set_stats()`; selection through `set_selected()`.
- `coach_reply.tscn` and `driver_message.tscn`: edit Speaker and Message labels. Runtime instantiates these scenes as messages arrive. `coach_avatar.tscn` owns the `ScanAnimation` player.
- `leaderboard.tscn` and `leaderboard_row.tscn`: edit Driver, Vehicle, Status and Timing. Results supplies authoritative rows when available.
- `speedometer.tscn`, `nitro_bar.tscn`, `race_timer.tscn`, `lap_counter.tscn`, `race_position_indicator.tscn`, `race_progress_indicator.tscn`, `mini_map.tscn`, `race_countdown.tscn`, and `race_notification.tscn`: open from `scenes/ui/hud/`. Their scripts expose `set_speed`, `set_nitro`, `present`, `set_layout`, `set_markers` or `announce` as appropriate.

## Iman's programming starting points

- Start from `scenes/main/race_preview.tscn`, `scripts/race/race_preview.gd` and the three car scenes. Attach a gameplay controller to the vehicle root or instance the authored car under the team's game controller. Configure the collision layer and mask for race interactions. Enable the required gate monitoring in the future gameplay scene and consume its signal there. Primarily use authored spawn markers and the track's Curve2D or TileMap data.
- InputMap bindings are installed by `scripts/state/game_settings.gd`. Use `race_accelerate`, `race_brake`, `race_steer_left`, `race_steer_right`, `race_nitro`, `race_handbrake`, and `race_pause`, and take remapping from Settings.
- The demo uses `scripts/race/mock_race_provider.gd` and a `RaceHudState` model in `scripts/race/race_hud_state.gd`. Feed real values into HUD `setup(state, route, false)`, `apply_state(state)`, `apply_player_positions()`, `countdown_updated()` and `notify()`. Keep the emitted `race_finished(result)` payload and connect real gameplay to pause/resume requests.
- The mock lobby adapter lives in `scripts/lobby/mock_lobby_service.gd`. The future networking role can assign a `service` before adding Multiplayer to the tree. The AI role can assign a `provider` before adding FUSION AI; the mock is `scripts/assistant/mock_coach.gd`. See [Integration Guide](INTEGRATION_GUIDE.md) for payloads.
- The current executable remains a Role 1 UI demo. Vehicle motion, lap outcomes, networking and coach answers use scripted fixtures.

## Run and test

- **F5** runs the full router and is the normal way to test navigation, saving, roles and results. **F8** stops. **F6** runs the open scene where it supports standalone operation. TileSet demos, workbench and Race Preview can be run directly. An isolated button, dialog, track layout or Multiplayer Entry scene is a layout to inspect; use its parent screen and F5 to exercise session behavior.
- In PowerShell from the project root on Yahya's machine, Developer Mode is:

```powershell
& 'D:\مجلد جديد\Godot_v4.7.2-stable_win64_console.exe' --path . -- --developer-mode
```

- Open Garage, cycle all three cars and all six paints, confirm, then reopen Garage to check persistence. Choose each track from Start Racing, note unsupported modes, confirm, pause, resume and finish.
- In Multiplayer use `NEON01` for a guest preview and `FULL02` to see the room-full error. In a created room with Developer Mode, use **Simulate Join**, **Remote Ready**, and **Ready Up**, then **Start Race**. Finish a race to test Rematch.
- Test application preferences in each Settings category. Try English and Arabic. Open FUSION AI and send a suggested and typed question. Use its Clear confirmation. Run the three TileSet demo scenes from FileSystem with **F6**.

See [Acceptance Checklist](EDITOR_ACCEPTANCE_CHECKLIST.md), [Component Inventory](EDITOR_COMPONENT_INVENTORY.md) and [Editor QA](QA_EDITOR_COMPONENTS.md).


## Fixed solo difficulty

Open `scenes/main/difficulty_selection.tscn`. Select its root and change **Editor Difficulty** to Easy, Medium or Hard. Expand `Cards/{Easy,Medium,Hard}` to select each Button, its artwork, route, difficulty, laps, time policy, `DifficultyIcon` bars and selected outline independently. Edit the review under `Review`, or select `Review/StartRace` and inspect its pressed connection.

Open `scenes/main/race_preview.tscn` and set the root's **Editor Difficulty** for the track, HUD and minimap. With **Editor Show Track Vehicles** enabled, the scene shows the selected track’s authored `PreviewVehicles/PlayerCar` and `PreviewVehicles/OpponentCar`. Open the track source to edit those placements. Turn this option off to see and edit the two race-wide `Vehicles` instances without overwriting their saved transforms. Toggle the eye beside `GameplayHUD/Surface/PauseOverlay` for the pause preview. In `scenes/main/race_results.tscn` set **Editor Result** to Solo and **Editor Difficulty** to the desired level. For boundary editing, open each track and follow the GameplayLayout scene instance to its source.
