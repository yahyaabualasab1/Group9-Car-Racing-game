# Phase 5 QA

Ran on Godot 4.7.2 with the Compatibility renderer. The test uses an isolated Windows `APPDATA` profile under `.godot/phase5_qa/` so screenshots and persistence assertions leave the player's saved Garage and race preferences alone.

## Results

- Phase 5 passed headless and in rendered game windows at **1280 × 720**, **1440 × 810**, and fullscreen **1920 × 1080**. Phase 4's lobby regression suite also passed headless with the new Configure Race flow.
- Checked all three tracks and their artwork, descriptions, difficulty, route maps, and supported modes. Checked track selection via keyboard and mouse, all four lap counts, all four time limits, the Port Sprint route, and incompatible configuration rejection.
- Verified navigation from Start Racing and the lobby, local persistence, the Garage loadout in the start payload, an unsaved Garage discard, and cancellation without overwriting confirmed settings.
- Verified that hosts can edit, guests have a read-only view, and an incoming room snapshot updates an open guest screen. Confirming changed settings updates the lobby summary and resets both racers. Cancellation and confirming the current settings preserve readiness. Returning preserves room code, identities, and connected players.
- Verified that 1v1 rejects Time Trial and invalid lap counts even when a payload declares itself valid. The host can start only after room settings and readiness qualify.
- Verified normal-mode hiding and explicit developer-mode access to remote simulation. Phase 4 regression also checks room codes, join and leave, capacity, and disconnection.
- Reviewed the game captures for layout and asset loading. Fixed the clipped first letter on the track cards during graphical review.

## Captures

| View | 1280 × 720 | 1440 × 810 | 1920 × 1080 |
| --- | --- | --- | --- |
| Neon District | [PNG](../qa_screens/phase5/neon_district_1280x720.png) | [PNG](../qa_screens/phase5/neon_district_1440x810.png) | [PNG](../qa_screens/phase5/neon_district_1920x1080.png) |
| Port After Dark | [PNG](../qa_screens/phase5/port_after_dark_1280x720.png) | [PNG](../qa_screens/phase5/port_after_dark_1440x810.png) | [PNG](../qa_screens/phase5/port_after_dark_1920x1080.png) |
| Midnight Ridge · Sprint | [PNG](../qa_screens/phase5/midnight_ridge_sprint_1280x720.png) | [PNG](../qa_screens/phase5/midnight_ridge_sprint_1440x810.png) | [PNG](../qa_screens/phase5/midnight_ridge_sprint_1920x1080.png) |
| Time Trial | [PNG](../qa_screens/phase5/time_trial_1280x720.png) | [PNG](../qa_screens/phase5/time_trial_1440x810.png) | [PNG](../qa_screens/phase5/time_trial_1920x1080.png) |
| Multiplayer host | [PNG](../qa_screens/phase5/multiplayer_host_1280x720.png) | [PNG](../qa_screens/phase5/multiplayer_host_1440x810.png) | [PNG](../qa_screens/phase5/multiplayer_host_1920x1080.png) |
| Multiplayer guest | [PNG](../qa_screens/phase5/multiplayer_guest_1280x720.png) | [PNG](../qa_screens/phase5/multiplayer_guest_1440x810.png) | [PNG](../qa_screens/phase5/multiplayer_guest_1920x1080.png) |
| Updated lobby summary | [PNG](../qa_screens/phase5/lobby_updated_1280x720.png) | [PNG](../qa_screens/phase5/lobby_updated_1440x810.png) | [PNG](../qa_screens/phase5/lobby_updated_1920x1080.png) |

## Reproduce the automated check

Run from the project directory in PowerShell with `$godot` set to the path to the Godot console executable.

```powershell
$env:APPDATA = Join-Path (Get-Location).Path '.godot/phase5_qa/manual'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
& $godot --headless --path . --scene res://scenes/qa/race_configuration_qa.tscn -- --developer-mode
```

Use a fresh console for the regular game. To produce PNG captures, replace `--headless` with `--resolution 1440x810`. For the 1920 × 1080 capture use fullscreen on a 1920 × 1080 display. The QA scene refuses to write to a profile path outside the named QA directory.

## Changed files

- Race screen and track cards: `scenes/main/race_configuration.tscn`, `scripts/screens/race_configuration.gd`, `scenes/ui/components/track_card.tscn`, `scripts/components/track_card.gd`, and `scripts/components/track_route_preview.gd`.
- Data and persistence: `scripts/data/track_catalog.gd`, `scripts/data/race_configuration.gd`, `scripts/state/ui_state.gd`, and `scripts/lobby/lobby_limits.gd`.
- Integration: `scripts/screens/screen_router.gd`, `scripts/screens/main_menu.gd`, `scripts/screens/multiplayer.gd`, `scripts/lobby/lobby_rules.gd`, and `scripts/lobby/mock_lobby_service.gd`.
- Lobby polish: `scripts/components/lobby_player_card.gd` and `scripts/components/player_status_indicator.gd`.
- Tests: `scenes/qa/race_configuration_qa.tscn`, `scripts/qa/race_configuration_qa.gd`, and the adjusted Phase 4 regression in `scripts/qa/multiplayer_qa.gd`.
- Delivery: the three PNG files under `assets/tracks/`, game captures under `qa_screens/phase5/`, README, UI Guide, and Integration Guide.

## Track artwork

The built-in ImageGen tool produced separate concept images for the three track previews. Each TrackCard displays a small crop of its own track image. Godot draws the route diagram separately. The illustrations and route points serve the UI prototype. The tracks have no playable geometry or validated driving layout at this stage.

**`assets/tracks/neon_district.png`**

> Use case: stylized-concept. Create original full-bleed cinematic 2D environment concept artwork for premium fictional street-racing game RACE FUSION as a track-selection hero, wide landscape 16:9 composition. Fictional Neon District, low wide street-level camera on a broad wet elevated avenue, long straight leading to a sweeping curve amid a dense midnight metropolis. Cyan blue and purple signage rendered as abstract light bars, yellow edge markers, violet reflections, sculptural elevated expressways. Match high-end stylized realistic game art with rainy atmospheric detail and restrained neon, clean readable roadway as the primary subject, strong composition and clear vanishing lines. No cars, people, legible text, logos, UI, borders, map overlays, watermarks or panels.

**`assets/tracks/port_after_dark.png`**

> Use case: stylized-concept. Create original full-bleed cinematic 2D environment concept artwork for premium fictional street-racing game RACE FUSION as a track-selection hero, wide landscape 16:9 composition. Fictional Port After Dark, industrial harbor container terminal at midnight, low sweeping viewpoint of a technical 90 degree corner, street asphalt with painted hazard chevrons, blue shipping containers, cranes, warm amber sodium lights, cyan metallic highlights, water and a distant cargo ship. Match high-end stylized realistic game art with rainy atmospheric detail and restrained neon, clean readable roadway as the primary subject, strong composition and clear vanishing lines. No cars, people, legible text, logos, UI, borders, map overlays, watermarks or panels.

**`assets/tracks/midnight_ridge.png`**

> Use case: stylized-concept. Create original full-bleed cinematic 2D environment concept artwork for premium fictional street-racing game RACE FUSION as a track-selection hero, wide landscape 16:9 composition. Fictional Midnight Ridge, nighttime mountain highway, dramatic aerial-oblique view of a sharp winding S hairpin carved through steep forested slopes, slate cliffs, red road reflectors and red flare light, deep violet-blue night and dark green trees, distant city far below and haze. Match high-end stylized realistic game art with rainy atmospheric detail and restrained neon, clean readable roadway as the primary subject, strong composition and clear vanishing lines. No cars, people, legible text, logos, UI, borders, map overlays, watermarks or panels.

