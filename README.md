# RACE FUSION

[![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF)](https://godotengine.org/download/archive/4.7.2-stable/)
![GDScript](https://img.shields.io/badge/Language-GDScript-355972)
![2D](https://img.shields.io/badge/Presentation-2D-00ADBF)
![1v1 UI](https://img.shields.io/badge/Match_UI-1v1-E8D900)

**Group 9 · Role 1 — UI/UX Design & Godot UI Implementation**

A stylized 2D street-racing project with underground garages, neon-lit streets and a competitive 1v1 interface.

![English Main Menu featuring Vortex GT and the vehicle performance panel](docs/images/main-menu-en.jpg)

*Main Menu captured in Godot with English selected.*

## About the game

RACE FUSION brings vehicle customization, race setup and a local 1v1 lobby into one neon street-racing experience. FUSION AI offers guidance on vehicles, tracks and race modes. *Asphalt Legends Unite* and *Need for Speed Unbound* served as visual inspiration.

The **Role 1 UI foundation** supports Role 2 driving and race telemetry. This checkout includes [Role 5's playable fourth circuit](#role-5-contribution). The lobby supports real-time ENet LAN races and FUSION AI answers from local catalog data.

## Getting started

### Requirements

- **Standard Godot 4.7.2**. Verified on Windows x86-64 with `4.7.2.stable.official.ed1daf0bf` and the Compatibility renderer. [Download Godot](https://godotengine.org/download/archive/4.7.2-stable/)
- **Git** for cloning and collaboration. [Download Git](https://git-scm.com/downloads)
- Assets are bundled. The local demo runs without plugins, API keys, backend servers or multiplayer servers.

### Download

~~~bash
git clone https://github.com/yahyaabualasab1/Group9-Car-Racing-game.git race-fusion
cd race-fusion
~~~

The repository is public. If visibility changes to private, accept the repository invitation before cloning. To download without Git, choose **Code → Download ZIP** on GitHub and extract it.

### Open and run

1. Launch Godot and select **Import** in Project Manager.
2. Select the root [project.godot](project.godot), open the project, and wait for imports to finish.
3. Press **F5** to run the [Main Menu](scenes/main/main.tscn) and **F8** to stop. **F6** runs the current editor scene.

### Try multiplayer and TileSets
For a local pair in Godot 4.7.2, leave run instances at **1**, open **TwoInstances.tscn** and press **F6** once. The launcher exits and two standalone windows connect automatically. Ready up in each window and start on the host. Close both windows manually when done. F5 still opens the normal menu.

Run two copies. Select **Multiplayer → Create Room** in one and join from the other using **127.0.0.1** on the same computer or the host LAN IP on UDP 7777. The host chooses the circuit. Both drivers click **Ready Up** and the host clicks **Start Race**. Use the arrow keys and Space for nitro. Return to the lobby to race again.

See [Role 3 setup, architecture and tests](docs/ROLE_3.md). Historical UI screenshots and reports below predate the networking changes.

Open a [TileSet demo scene](scenes/demos) and press **F6**, or open the [Asset Workbench](scenes/demos/asset_workbench.tscn) to inspect terrain and custom data. See the [beginner guide](docs/GETTING_STARTED.md) for more ways to test the project.

## UI showcase

These ten categories group the player experience. The repository also contains individual component, demo and QA scenes.

### 1. Main Menu

The opening screen showcases the active car, its performance and navigation to the major game areas. See the header screenshot above.

### 2. Garage & Car Customization

Browse three vehicles, compare their performance and preview six paint finishes before saving your loadout.

<details>
<summary>View screenshot</summary>

![Garage with Vortex GT and paint swatches](docs/images/garage.jpg)

</details>

### 3. Multiplayer Entry

Host a LAN room or join by IP alongside the saved Garage loadout.

<details>
<summary>View screenshot</summary>

![Multiplayer entry with Create Room and Join Room controls](docs/images/multiplayer-entry.jpg)

</details>

### 4. Multiplayer Lobby

Two driver cards show loadouts and readiness. Host and guest permissions determine configuration and start controls.

<details>
<summary>View screenshot</summary>

![Two-driver lobby with readiness indicators](docs/images/multiplayer-lobby.jpg)

</details>

### 5. Race Configuration

The lobby host chooses one of four fixed circuits. Neon Chaos uses the same authored route, obstacles and Extreme rules as Single Player.

<details>
<summary>View screenshot</summary>

![Race configuration with track previews and lap options](docs/images/race-configuration.jpg)

</details>

### 6. Gameplay HUD

Follow speed, nitro, time, position, laps or progress, and the minimap while the demo provider updates telemetry.

<details>
<summary>View screenshot</summary>

![Circuit HUD with speedometer and minimap](docs/images/gameplay-hud.jpg)

</details>

### 7. Pause Menu

Resume, restart or leave a solo demo and open Settings. The 1v1 demo continues while its overlay is open.

<details>
<summary>View screenshot</summary>

![Solo pause menu over the race preview](docs/images/pause-menu.jpg)

</details>

### 8. Race Results & Leaderboard

Compare session positions, finishing times and race statistics. The local 1v1 flow includes a rematch.

<details>
<summary>View screenshot</summary>

![Victory screen with the session leaderboard](docs/images/race-results.jpg)

</details>

### 9. Settings

Adjust audio, graphics, display, input and language. Saved preferences persist, and unconfirmed display changes revert.

<details>
<summary>View screenshot</summary>

![Settings audio panel with category navigation](docs/images/settings.jpg)

</details>

### 10. FUSION AI Racing Assistant

Ask about cars, tracks or race modes using suggested or typed questions. The local coach supports English and Arabic.

<details>
<summary>View screenshot</summary>

![FUSION AI with an Arabic conversation](docs/images/fusion-ai.jpg)

</details>

## Role 1 contribution

- Native Godot screen flow and reusable UI, with responsive layouts, keyboard focus, motion and interaction feedback.
- Three vehicles, six paint finishes, three track themes, an animated HUD and 1v1 lobby, results and rematch interfaces.
- Persistent settings, English and Arabic localization, and the FUSION AI conversation interface.
- Four editable 64 px TileSets with terrain sets and custom data, three music loops and 19 sound cues.

## Role 5 contribution

**Anas Assi — Advanced Level Design & Development**

Level 4, **Neon Chaos**, is a purple and red circuit with a mandatory roundabout, linked hairpins, narrow chicanes and a computer opponent. Win by finishing five valid laps first within 55 seconds. The track preview, minimap, checkpoint placement and collision boundaries use the same editable curve.

1. Open this Role 5 checkout's `project.godot` in Godot 4.7.2. Wait for asset imports and press **F5**.
2. Choose **Start Racing → Level 04 / Extreme → Start Race**. Wait for **GO**.
3. Follow the arrows left from the grid. Hold **↑** to accelerate and add **← / →** to steer or **Space** for nitro. Hold **↓** to brake through a stop and reverse. Steer with **↓ + ← / →** to back away from a wall or tire. Release **↓** to coast and press **↑** to drive forward again.
4. Press **Esc** to pause. Use **Restart Race** for a fresh countdown or **Leave Race** to return to selection. After the race, choose **Race Again** or **Change Difficulty** to inspect your records.

The leader sets the stage for both cars. Four tire barriers are always solid. Three cyan sliders join on lap 2 and three timed blast circles arm on lap 3. Leave a flashing circle before its countdown expires. Two striped ice patches reduce steering and braking on lap 4. Final Chaos increases slider speed, blast duration and ice effects on lap 5.

The **Stage 6** steering fix keeps the car moving forward during short turns at speed. Down takes priority over throttle and nitro, and a blocked car clears stored speed so it can reverse promptly. Follow the roundabout through Checkpoint 2 on every lap. Cutting across the island or crossing gates backward earns no lap.

**Stage 7 verification · 461/461 checks passed** in Godot 4.7.2. The 384 existing checks passed again, alongside 46 new multiplayer checks and 31 original lobby checks. Each vehicle passed 51 race checks, 63 control checks and 14 reverse checks. Solo five-lap wins took 47.05 s (Phantom RX), 47.80 s (Vortex GT) and 48.50 s (Inferno RS). The simulated lobby rival completed five laps in 50.15 s against a stationary host.

See the [Role 5 final report](docs/ROLE_5_FINAL_REPORT.md) for architecture, demonstration and repeatable tests, and the [requirements checklist](docs/ROLE_5_REQUIREMENTS_CHECKLIST.md) for evidence.

## Design system

| Element | Implementation |
| --- | --- |
| Primary and accent | Neon Yellow `#F5F500` and Electric Cyan `#00E5FF` |
| Background and panels | `#090B12` backdrop, `#141923` and `#1B2230` surfaces |
| Typography | Rajdhani and Noto Sans Arabic |
| Interaction | Reusable buttons, cards and dialogs with hover, pressed, focus and disabled states |
| Layout | A 1920 × 1080 logical canvas with aspect-preserving scaling |

See the [Design System](docs/DESIGN_SYSTEM.md) and [UI Guide](docs/UI_GUIDE.md) for tokens and component usage.

## Technologies

- **Interface:** Godot, GDScript, Control nodes, CanvasLayer, Theme resources, signals, Tween and AnimationPlayer.
- **Resources and services:** TileSet, TileMapLayer, ConfigFile, AudioServer, TranslationServer and Git.

## Project structure

~~~text
project.godot          Godot project entry
assets/                Art, audio, fonts, localization and atlases
scenes/
  main/                Player-facing screens
  ui/                  Shared controls and HUD
  demos/               TileSet scenes and workbench
  qa/                  Verification scenes
scripts/               UI, state, mocks and integration code
resources/             TileSets and animation resources
themes/                Shared UI styles
tools/                 Asset authoring scripts
docs/                  Guides, verification, notices and screenshots
~~~

## Team roles and collaboration

| Role | Responsibility | Branch | Status |
| --- | --- | --- | --- |
| Role 1 | UI/UX design and Godot UI | `Feature/UI-UX-Designer` | Foundation complete |
| Role 2 | Gameplay and GDScript | Create when work starts | Pending integration |
| Role 3 | [Multiplayer networking](docs/ROLE_3.md) | Role3-zaid | LAN 1v1 |
| Role 4 | LLM integration | Create when work starts | Pending integration |
| Role 5 | Advanced Level Design & Development · Anas Assi | Local Role 5 checkout | Neon Chaos implemented and tested |

Develop on your role branch and open a pull request into `main`. For example, to start gameplay work:

~~~bash
git switch main
git pull --ff-only
git switch -c feature/gameplay
~~~

## Documentation

| Topic | Reference |
| --- | --- |
| Run and test | [Getting Started](docs/GETTING_STARTED.md) · [Final QA](docs/QA_FINAL.md) |
| Team development | [Collaboration](docs/COLLABORATION.md) · [Integration](docs/INTEGRATION_GUIDE.md) |
| Interface | [Screen Flow](docs/SCREEN_FLOW.md) · [UI Guide](docs/UI_GUIDE.md) · [Design System](docs/DESIGN_SYSTEM.md) |
| Assets and services | [TileSets](docs/TILESET_GUIDE.md) · [Audio](docs/AUDIO_GUIDE.md) · [Localization](docs/LOCALIZATION_GUIDE.md) |

## Editor handover

Open the named scenes in Godot 2D with the game stopped. Select authored controls, vehicles, route markers and visual layers in Scene → Local. Open an instanced component's source scene to edit the shared layout or attach behavior.

[Editor guide](docs/EDITOR_COMPONENT_GUIDE.md) · [Gameplay handover](docs/GAMEPLAY_HANDOVER.md) · [Acceptance checklist](docs/EDITOR_ACCEPTANCE_CHECKLIST.md) · [Editor QA](docs/QA_EDITOR_COMPONENTS.md) · [Component inventory](docs/EDITOR_COMPONENT_INVENTORY.md)

### Fixed solo difficulty

From Start Racing choose Easy (1 lap, unlimited), Medium (3 laps, 60 seconds), Hard (3 laps, 60 seconds) or Extreme (5 laps, 55 seconds). See [Gameplay handover](docs/GAMEPLAY_HANDOVER.md) for the original editor workflow and the [Role 5 report](docs/ROLE_5_FINAL_REPORT.md) for Neon Chaos.

## Verification and limitations

Final QA used Godot `4.7.2.stable.official.ed1daf0bf` on Windows. Graphical checks covered 1280 × 720, 1440 × 810, 1920 × 1080 fullscreen and a compact 1024 × 768 window. Regression checks covered navigation, preferences, local race and lobby flows, localization and TileSet metadata. See [Final QA](docs/QA_FINAL.md) for limits including subjective audio quality and non-Windows behavior. Some names and technical labels remain in Latin script.

## Credits and licensing

**Group 9** — Role 1 UI/UX Design and Godot UI Implementation. See the [Asset Manifest](docs/ASSET_MANIFEST.md), [Asset Provenance](docs/ASSET_PROVENANCE.md) and [Third-Party Notices](docs/THIRD_PARTY_NOTICES.md) for artwork sources, font licenses and attribution.

## UI Redesign Showcase

Yahya Abualasab · Role 1 · `Feature/UI-Redesign`

These are live Godot captures from the first three circuits of [Anas Assi’s team project](https://github.com/AnasAsSi1/RaceFusion-Role5/tree/8646f71ceecfd128a15b768d17046ff61d3b9dd7). The visual pass covers circuit art and race instruments. The original team retains credit for the game, race logic and previous artwork. See the [redesign report](docs/UI_REDESIGN_REPORT.md) for the editor workflow, preservation checks and known test failures.

### Level 1 — Easy / Neon District

![Easy / Neon District during a race](docs/images/ui-redesign/01_easy_after.png)

| Original | Redesign |
| --- | --- |
| ![Original Easy / Neon District](docs/images/ui-redesign/01_easy_before.png) | ![Redesigned Easy / Neon District](docs/images/ui-redesign/01_easy_after.png) |

### Level 2 — Medium / Port After Dark

![Medium / Port After Dark during a race](docs/images/ui-redesign/02_medium_after.png)

| Original | Redesign |
| --- | --- |
| ![Original Medium / Port After Dark](docs/images/ui-redesign/02_medium_before.png) | ![Redesigned Medium / Port After Dark](docs/images/ui-redesign/02_medium_after.png) |

### Level 3 — Hard / Midnight Ridge

![Hard / Midnight Ridge during a race](docs/images/ui-redesign/03_hard_after.png)

| Original | Redesign |
| --- | --- |
| ![Original Hard / Midnight Ridge](docs/images/ui-redesign/03_hard_before.png) | ![Redesigned Hard / Midnight Ridge](docs/images/ui-redesign/03_hard_after.png) |
