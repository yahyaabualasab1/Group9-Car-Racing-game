# RACE FUSION team handover

## Editing the 2D scenes in Godot

Open the scene in **FileSystem**, expand its tree in **Scene → Local**, and select a node to edit it in the Inspector. Use the [editor walkthrough](EDITOR_COMPONENT_GUIDE.md) and the [acceptance checklist](EDITOR_ACCEPTANCE_CHECKLIST.md) to verify the handover. **Shift+F** frames the selected node. The script icon beside a node opens its GDScript. For a shared scene instance, use its scene icon to open the original, or enable **Editable Children** to change an individual instance.

| Page or component | Scene to open |
| --- | --- |
| Main Menu, navigation, artwork and profile | `scenes/main/main_menu.tscn` or the MainMenu instance inside `main.tscn` |
| Garage, three vehicle cards, paint swatches and performance | `scenes/main/garage.tscn` |
| Multiplayer entry, room-code field and loadout | `scenes/main/multiplayer_entry.tscn` |
| 1v1 lobby, two player cards, Ready and Start | `scenes/main/multiplayer_lobby.tscn`. The shared controller and confirmation are in `multiplayer.tscn`. |
| Race Configuration, track cards, race modes, laps and duration | `scenes/main/race_configuration.tscn` |
| Race world with all three tracks, effects and both racers | `scenes/main/race_preview.tscn` |
| Gameplay HUD, minimap, timer, speedometer and nitro | `scenes/ui/hud/gameplay_hud.tscn`. Open the individual HUD scenes to edit markers and announcements. |
| Pause menu, resume, restart, settings and leave buttons | `scenes/ui/hud/pause_menu.tscn` |
| Results, telemetry, leaderboard and rematch | `scenes/main/race_results.tscn` and `scenes/ui/components/leaderboard.tscn` |
| Settings, Audio, Graphics, Display, Controls and Language | `scenes/main/settings.tscn`, under `Content/Preferences` |
| FUSION AI, avatar animation, suggestions, composer and chat | `scenes/main/fusion_ai.tscn`. The reusable bubbles are `coach_reply.tscn` and `driver_message.tscn` in `scenes/ui/components/`. |
| TileSets, atlas and data inspector | `scenes/demos/asset_workbench.tscn` and the three TileSet demo scenes in that folder |

Use the eye icons to preview alternative panels. For example, hide `Audio` and show `Controls` to edit its visible layout, then restore the default visibility before saving. Live content such as lap times, chat replies and player names comes from the current session.

The track scenes in `scenes/race/tracks/` separate `Ground`, `Scenery`, `Road`, `Route`, driver spawn markers and `Gates`. Open `Road` for markings, lights and the start/finish art. Use `PreviewVehicles` for editor placement reference. Select `Route` to edit its Path2D points and save the external Curve2D resource. Port After Dark also has `SprintRoute` and an `editor_mode` property to preview it. Road rendering and scripted telemetry use these curves. The selection screen uses separate simplified diagrams from the track catalog.

Open `vortex_gt.tscn`, `phantom_rx.tscn` and `inferno_rs.tscn` under `scenes/race/vehicles/`. Each inherits a CharacterBody2D with a `Body` Sprite2D, collision shape, nose marker, shadow and separate lighting and nitro effects. Set **Editor Paint** on the root to preview a finish. The six shared finishes are in `resources/paints/`, and model art and ratings are in `resources/vehicles/`.

For Role 2, the shipped race uses scripted telemetry. In a playable controller, enable the vehicle's collision layers and the chosen gates' monitoring, and place vehicles using the track's spawn markers. The gate scene emits `vehicle_crossed(gate_id, gate_role, vehicle)`. Connect these to the gameplay controller and use the HUD, pause and finish contracts below.

[Gameplay Handover](GAMEPLAY_HANDOVER.md) maps the independent race slots, editable boundaries, off-track surface, checkpoints, respawns and harbor obstacles to Iman’s gameplay integration tasks.

## Navigation and shared state

The entry scene is `scenes/main/main.tscn` and hosts `ScreenRouter`. The router sends `car_selection` to the Garage and `multiplayer_lobby` to Multiplayer Entry. Both destinations emit `back_to_menu`. `UIState` provides the confirmed vehicle and paint from `user://race_fusion.cfg`.

Vehicle presentation data lives in `scripts/data/vehicle_catalog.gd`. `CarStatsCard.set_stats(Dictionary)` updates numeric values and animates bars. Garage changes remain pending until Confirm; Back or Escape asks to discard if the pending car or paint differs from saved state. After confirmation, the Main Menu refreshes its artwork, label, paint shader, and stats.

## Multiplayer (Role 3)

Assign an adapter to `multiplayer.service` before adding the screen to the tree. The default `mock_lobby_service.gd` uses local room snapshots. Its methods are `create_room(loadout)`, `join_room(code, loadout)`, `set_ready(ready)`, `configure(settings) -> bool`, and `leave_room()`. The mock `configure` return value indicates acceptance. For network integration, replace this synchronous acknowledgment with an authoritative response and close the editor upon successful acknowledgment. The view consumes updated settings through `lobby_state_updated`.

| Signal | Source | Payload |
| --- | --- | --- |
| `create_room_requested` | Screen | Local loadout dictionary |
| `join_room_requested` | Screen | Room code and local loadout |
| `ready_state_changed` | Screen | Requested readiness boolean |
| `invite_requested` | Screen | Code for sharing |
| `leave_room_requested` | Screen | None |
| `race_configuration_requested` | Screen | Current settings dictionary |
| `start_race_requested` | Screen | Room snapshot |
| `lobby_state_updated` | Adapter | Room snapshot, or an empty dictionary when the room closes |
| `lobby_settings_updated` | Adapter | Validated settings, emitted only after an accepted change |
| `player_joined`, `player_left` | Adapter | Player snapshot |
| `connection_error` | Adapter | Player-facing message |

A room snapshot contains `name`, `code`, `local_id`, `host_id`, `capacity`, `settings`, `notice`, and an ordered `players` array. A player holds an opaque `id`, `username`, `level`, `rank`, `vehicle_id`, `paint_id`, `connected`, and `ready`. An empty `host_id` represents host disconnection. Disconnected players are excluded from capacity. The `settings` payload is the validated configuration below.

The mock adapter gives `NEON01` a remote host and one open slot. `FULL02` simulates a full room. Other correctly formatted codes report room not found. New rooms start with Neon District, Circuit, and three laps. A changed, valid configuration clears readiness. Confirmation of identical settings and cancellation preserve it. The editor reuses the same lobby node and accepts updated configuration snapshots while open. Share Code uses the clipboard. Developer Mode is enabled by passing `-- --developer-mode` when launching the project.

### Expanding capacity

1. Change `MAX_PLAYERS` and `MIN_PLAYERS` in `scripts/lobby/lobby_limits.gd`. Adjust `REQUIRE_ALL_READY` in `scripts/lobby/lobby_rules.gd` if required. Apply matching limits on the authoritative server.
2. Return the new capacity and player collection from the adapter. Keep opaque IDs, explicit connection state, and host ID. The screen builds and populates cards from the configured slot count and player collection.
3. Replace the two-slot VS row with an appropriate grid and update the 1v1 labels, room presets, demo copy, and QA scenarios. Reuse the same player card and readiness gate.

The server must independently enforce room capacity, host permissions, connected-player count, readiness, and valid race settings before starting a race.

## AI (Role 4)

The Main Menu routes `ai_assistant` to `scenes/main/fusion_ai.tscn`. The existing coach runs locally through `scripts/assistant/mock_coach.gd`; Role 4 owns the production provider.

## Race configuration and Gameplay HUD

Subscribe to `ScreenRouter.race_start_requested(settings, loadout)` from the gameplay integration layer. In solo the signal follows a successful save. In 1v1 it follows the host's Start Race action after validation and readiness checks. `loadout` contains `vehicle_id` and `paint_id`. The router launches the temporary `race_preview.tscn` in both cases.

| Configuration field | Contract |
| --- | --- |
| `track_id` | `neon_district`, `port_after_dark`, or `midnight_ridge` |
| `mode_id` | `circuit`, `sprint`, or `time_trial` |
| `laps` | Circuit uses 1, 2, 3, or 5. Other modes use `null`. |
| `time_limit_seconds` | Time Trial uses 0 (unlimited), 180, 300, or 600. Other modes use `null`. |
| `entry_context` | `solo` or `multiplayer` |
| `min_players`, `max_players` | 1/1 for solo. 1v1 uses the central lobby limits. |
| `valid` | Derived indicator. Recompute using `race_configuration.gd.is_valid(settings, context)` at each trust boundary. |

The editor emits `track_selected(track_id)`, `race_mode_changed(mode_id)`, `race_settings_changed(settings)`, `race_configuration_confirmed(settings)`, and `race_configuration_cancelled()`. Changed-draft events do not write to disk or to the room. `UIState.solo_race()` reads the confirmed local preference from `[solo_race]` in `user://race_fusion.cfg`, alongside the existing `[garage]` selection. The multiplayer copy lives in the room snapshot.

Track art and route points are concepts for presentation. Gameplay will need its own validated track geometry and physics data.

## HUD telemetry

Instantiate `scenes/ui/hud/gameplay_hud.tscn` under the actual gameplay scene. After the HUD enters the tree, call `setup(state, route_points)`. `state` is a `RaceHUDState` from `scripts/race/race_hud_state.gd`, initialized with validated configuration, the racer roster, and local ID. Each roster entry has the existing room keys `id`, `username`, `vehicle_id`, `paint_id`, and `connected`. Optional room code and session ID belong to the running session. For connected sessions the authoritative side supplies the session ID, roster, connection state, timing, and allowed transitions.

| Integration event | HUD or producer interface |
| --- | --- |
| `countdown_started`, `countdown_updated` | Provider signals. Call `hud.countdown_updated(3…0)` for the presentation. Zero is GO. |
| `race_started` | Provider signal with live state after countdown. Set the model status to `RUNNING`. |
| `speed_updated`, `nitro_updated` | Set `speed` and `max_speed` in km/h, `nitro` as 0–1, and `nitro_active`. Call `hud.apply_state(state)`. |
| `position_updated`, `lap_updated` | Set `position`, `total_racers`, `lap`, and `total_laps`, then call `apply_state`. |
| `timer_updated`, `race_progress_updated` | Set elapsed and remaining seconds, and progress as 0–1. Remaining below zero means there is no time cap. Set status to `PAUSED` or `FINISHED` for those clock labels. |
| `player_position_updated` | Update the model's `map_positions` dictionary, then call `apply_state`. Separately call `apply_player_positions(projected)` with viewport-space positions after the gameplay camera transform. |
| `race_notification_requested` | Provider signal. Call `hud.notify(message, detail)`. |
| `pause_requested` | HUD signal with overlay open/closed as a boolean. Freeze solo simulation in the scene controller. Multiplayer simulation and network processing keep running. |
| `opponent_disconnected` | Provider signal with player ID. Update connected state and omit that ID from both position dictionaries. |
| `race_finished` | Provider and router signals with the result dictionary. Call `hud.show_finish(result)` for the temporary panel. Listen to `return_requested` to handle scene navigation. |

The current adapter is `scripts/race/mock_race_provider.gd`, wired by `scripts/race/race_preview.gd`. A replacement owns the model, updates it from gameplay or authoritative network snapshots, and sends the same frame and event inputs. The HUD has no dependency on the demo environment or provider. Replace the preview scene on the router with a game scene when integration is ready.

### Track coordinates and result payload

Supply `setup` or `set_map_layout` with an ordered `PackedVector2Array` and explicitly repeat its first point at the end for loops. Use the same normalized bounds transform for map markers and route points. `projected` uses logical viewport pixels and the same rider IDs. For example, a Godot 2D position can be projected through its canvas transform before passing it to the HUD. The Phase 6 road comes from the conceptual track catalog and contains no collision or checkpoint data.

`ScreenRouter.last_race_result` holds the latest result in memory until a new race. The payload carries `session_id`, `track_id`, `mode_id`, `entry_context`, `room_code`, `local_id`, explicit `winner_id`, `status`, and ordered `rankings`. Mode statistics use `elapsed`, `remaining`, `completed_laps`, `total_laps`, and `progress`. Optional `peak_speed` is in km/h. Each row has `player_id`, `username`, `avatar_id`, `vehicle_id`, `paint_id`, `rank`, `finish_time_seconds`, `gap_seconds`, `best_lap_seconds`, `finish_status`, and `disconnected`. Disconnected rows use DNF with null finishing metrics. The router presents a deep copy once per session. The UI uses the supplied winner. The demo uses the project's shared helmet artwork.

## Pause, results, and rematch

- Call HUD `toggle_pause()` to open or close. Connect `pause_requested(open)` and `race_resumed` to gameplay. Handle confirmed `restart_requested`, `leave_race_requested`, and `return_to_main_menu_requested` in the controller. `settings_requested` opens the shared Settings scene. The router hides the HUD layer, preserves the current session, and leaves the provider's pause policy in charge. A finished multiplayer race closes Settings and restores temporary previews before presenting Results.
- The gameplay controller emits `race_finished(result)`. The router opens `race_results.tscn` using `setup(payload)` and emits `results_presented`. A provider can send `incomplete`, `cancelled`, `left`, `host_disconnected`, `disconnected`, `finished`, or `time_expired` as appropriate. The view recognizes explicitly supplied `draw`. An empty winner ID does not imply a draw.
- The results view emits `race_again_requested`, `change_settings_requested`, `return_to_lobby_requested` and `return_to_main_menu_requested`. The router preserves the existing room on Back to Lobby and calls the room adapter's `reset_readiness()`.
- `mock_rematch.gd` holds local and opponent acceptance. It emits `rematch_requested`, `rematch_cancelled`, `rematch_accepted`, and `rematch_declined`, relayed by the results view. The router consumes acceptance once, checks the same room, host, settings and connected roster, then creates a new race session. Replace this local adapter with authoritative room acceptance and session-start snapshots for networking.


## Persistent settings and native runtime controls

`GameSettings` is the autoload for `user://settings.cfg`. `saved` holds the last committed values and `live` holds the preferences used by runtime consumers. The Settings scene owns a deep-copy draft. Audio bus meters preview the draft immediately. Apply validates and saves the draft before publishing it to consumers. Cancel, confirmed Back, and automatic Settings closure restore audio from the committed settings. Display previews snapshot the native window, wait 12 seconds, and either commit or restore it. A window size is capped to fit the current work area. Fullscreen uses the current display's native desktop mode.

The three Godot audio buses are `Master`, `Music`, and `SFX`. Route music players to `Music` and effects players to `SFX`. Settings generates local test tones. Zero volume mutes its bus and the explicit mute preference controls Master.

The autoload installs physical key events into these InputMap action names:

| Action | Default |
| --- | --- |
| `race_accelerate` | W |
| `race_brake` | S |
| `race_steer_left` | A |
| `race_steer_right` | D |
| `race_nitro` | Shift |
| `race_handbrake` | Space |
| `race_pause` | Escape |

The demo consumes `race_pause`. A future game controller can consume the six remaining actions using Godot's Input API. Duplicate bindings are rejected. Escape cancels rebinding, and Default Controls stages restoration of the Escape pause binding. Garage and race setup continue to use their own `user://race_fusion.cfg` state.

## FUSION AI adapter

The router retains `assistant_screen.gd` during normal navigation. The screen emits `message_submitted(message)`, `retry_requested(message)`, `conversation_cleared`, and `context_updated(context)`. It builds an allowlisted catalog snapshot via `racing_context.gd` from vehicle, paint, solo track and race mode, language, and feature descriptions.

A replacement Node can be assigned to `provider` before adding the assistant scene to the tree. Implement `request(message, context) -> int`, returning a unique request ID immediately, and `cancel()`. The provider emits deferred `request_started(id)`, `response_received(id, response)`, `request_failed(id, reason)`, `request_timed_out(id)`, or `request_cancelled(id)`. Use request IDs to discard stale responses. The screen already renders loading, error, and retry states without duplicating the user message. The mock offers a deterministic `next_fault` switch for QA.

For a future service, route Godot `HTTPRequest` through a backend, store service credentials there, and submit only the approved context. Map timeout, unavailable, and rate limit responses to the provider signals. Cancel pending transport requests on navigation or clear. Chat history currently lives in the running session and resets on exit. The current adapter runs in GDScript with no network or microphone access.


## Phase 9 handover

- **Gameplay** — Open `TILESET_GUIDE.md` for the four resource paths, 64 px atlas and terrain layout, TileMapLayer lookup, and custom metadata. Top-down RGBA sprites live in `assets/race_cars/` and use a fitted 93 px preview height. Agree on world mapping, surface values, sprite orientation, and the handoff from conceptual routes before using the art in a playable track. Use the InputMap and HUD contracts above.
- **Multiplayer** — The local room adapter owns the player snapshot, including stable ID, username, avatar ID, level/rank, vehicle/paint, connected and ready. `scripts/lobby/lobby_limits.gd` defines the current 2-racer capacity. Room snapshots carry code, host/local IDs, roster, validated race configuration and notice. A real adapter should own authorization and emit those same validated snapshots, start signals, disconnect outcomes, and rematch state. Increasing capacity requires redesigning the versus layout and testing readiness/start rules and HUD/leaderboard scale.
- **AI** — `scenes/main/fusion_ai.tscn` and the async provider contract above remain the integration seam. The request snapshot carries `language` and the local provider responds in English or Arabic accordingly. Pass selected language to any future backend provider and continue applying request IDs to cancellation, retry, timeout and late-response handling.
- **Audio** — Read `AUDIO_GUIDE.md` for the score groups, event cues, and reusable audio APIs. These continue to use the Phase 8 persisted buses.

## Role 2 practical wiring

In the replacement preview scene, use the same Godot scene API. The active app router calls the preview controller's `setup(settings, roster, local_id, code)`, listens for `return_requested` and `race_finished`, and gets pause actions from its `hud` reference. Its preview cleanup, result and room sync paths also touch the temporary provider. Replace those direct provider references when integrating actual gameplay. Route confirmed restart to a new session ID while keeping the selected local vehicle and the validated configuration.

```gdscript
const HUD_SCENE := preload("res://scenes/ui/hud/gameplay_hud.tscn")
const HUD_STATE := preload("res://scripts/race/race_hud_state.gd")

func attach_hud(settings: Dictionary, roster: Array[Dictionary], player_id: String,
		route_points: PackedVector2Array) -> CanvasLayer:
	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	var state := HUD_STATE.new(settings, roster, player_id)
	hud.setup(state, route_points)
	hud.apply_state(state)
	return hud
```

Use `assets/race_cars/<vehicle_id>.png` for the existing overhead art and the vehicle catalog for gameplay's mapping. Align sprite facing, player map ID and track grid scale before attaching mechanics. In a `TileMapLayer`, query `layer.get_cell_tile_data(layer.local_to_map(layer.to_local(world_position)))`, then read `data.get_custom_data("surface_type")` and the other fields described in [TILESET_GUIDE.md](TILESET_GUIDE.md). The conversion starts from world position. Discuss traction values and hazards with gameplay before treating them as authoritative.

## Role 3 practical wiring

The entry and room grid are two subviews of the same `scenes/main/multiplayer.tscn`. A transport adapter compatible with the current `service: RefCounted` can be set immediately after instantiation, before the node is added to the scene tree. Keep the snapshot signal and explicitly revise the synchronous `configure()` acknowledgment and automatic `reset_readiness()` hooks to use authoritative acknowledgments. Server-approved starts must supply a new race session ID, and leaving or reconnecting must recompute readiness and invalidate stale rematch offers. The room and host/guest UI rules merely present server decisions once networking exists.

## Role 4 practical wiring

The main UI is `scenes/main/fusion_ai.tscn` with `scripts/components/coach_input.gd`, `coach_avatar.gd`, and the authored message scenes. Set a replacement `provider: Node` before adding the scene to the tree. The view connects the provider's signals in `_ready()`. Defer completion signals until after `request()` returns the ID, use the request's `context.language`, and close or ignore stale work when the user leaves or clears the chat. Preserve local loading, error, timeout, retry and accessibility behavior. Place API keys only in the backend environment. Keep the client contract on the allowlisted racing context.

## Fixed solo presentation path

The Main Menu solo button launches `scenes/main/difficulty_selection.tscn`. Its `level_confirmed` signal feeds `RACE.fixed_preview` and the original `race_start_requested(settings, loadout)` interface. The optional `difficulty_id` key is for the solo path. It remains in the session config for the preview, restart, settings review and presentation-only result payload. Multiplayer, mock packet formats and manual host configuration keep their existing paths.

### GDScript changes in the fixed difficulty pass

- `scripts/data/difficulty_presets.gd` holds the approved preset labels and values. `scripts/data/race_configuration.gd` adapts those values to the existing preview configuration.
- `scripts/screens/difficulty_selection.gd` drives card selection, confirmation and the editor preview. `scripts/screens/screen_router.gd` routes standalone solo play and carries the chosen preset back from Pause and Results.
- `scripts/components/track_route_preview.gd` reads the authored circuit curve for the fixed cards. `scripts/race/race_preview.gd` previews tracks, HUD and independent cars in the editor.
- `scripts/hud/gameplay_hud.gd` and `scripts/screens/race_results.gd` display difficulty and time-policy labels alongside existing simulated telemetry.
- `scripts/qa/final_qa.gd` exercises the fixed solo path. `scripts/qa/gameplay_hud_qa.gd`, `scripts/qa/phase7_qa.gd`, `scripts/qa/phase8_qa.gd`, `scripts/qa/phase9_qa.gd` and `scripts/qa/race_configuration_qa.gd` enter the existing legacy test fixture directly.
