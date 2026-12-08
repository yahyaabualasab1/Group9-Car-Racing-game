# RACE FUSION · Role 1 final report

**Group:** Group 9  
**Assigned role:** Role 1 — UI/UX Designer (Part 1: Design)  
**Student name:** [Enter student name]  
**Student ID:** [Enter student ID]  
**Engine and language:** Godot 4.7.2, GDScript

## Project overview and design objectives

RACE FUSION is a stylized 2D street-racing project with a local 1v1 presentation. The Role 1 submission provides editable game screens, readable race feedback, reusable visual resources, and a demonstration of the intended flow. The design assists keyboard navigation and supports English and Arabic without reversing directional driving cues or room codes.

## Art direction

The presentation draws on nighttime arcade motorsport, neon street lighting and an underground garage. Neon Yellow indicates primary actions, Electric Cyan signals accents and focus, and dark navy or purple surfaces support contrast. Rajdhani provides the Latin typography and Noto Sans Arabic supplies Arabic shaping and fallback. The visual design uses three fictional vehicles and three fictional locations. Cinematic and overhead artwork is AI-assisted and disclosed by file in [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md). The procedural tiles, sound and UI drawing work remain editable in the project.

## Design system and implementation

`themes/race_fusion_theme.tres` and `themes/race_fusion_design.gd` centralize typography, colors and common styles. Native Control nodes and Containers implement buttons, player cards, stats, status indicators, inputs and dialogs. The shared presets define hover, press, focus, disabled and selection states. A 1920 × 1080 logical canvas scales to the verified desktop resolutions, with a preserved aspect ratio for smaller windows. Brand names, identifiers and times retain stable direction across both languages.

The entrance, selection, progress, notifications and overlay transitions use Tween or native animation. The FUSION AI avatar uses an AnimationPlayer and editable AnimationLibrary. Music and UI cues provide feedback when navigating, interacting and finishing the preview. The audio bus and motion controls allow the player to adjust presentation settings.

## Implemented screens

| Screen | Role 1 deliverable |
| --- | --- |
| Main Menu | Wordmark, profile, saved vehicle, performance, navigation and exit confirmation |
| Garage | Three cars, six finishes, live stats, previews and persisted selection |
| Multiplayer Entry and 1v1 Lobby | Create/join demo, code feedback, ready state, host/guest permissions, room configuration and start gate |
| Race Configuration | Track and route preview, applicable race modes, laps/time limit and saved local setup |
| Gameplay HUD | Counting down, speed and nitro, race timer, progress, rank, player markers, minimap and events driven by a separate scripted provider |
| Pause | Solo pause/resume, confirmed restart/leave, and an overlay that keeps the 1v1 demo running |
| Results | Mode-aware summary, explicit ranking and winner data, DNF, return actions and local rematch |
| Settings | Audio, graphics, display confirmation/rollback, key remapping, language and settings persistence |
| FUSION AI | Suggested questions, localized local replies, scrollable session history, loading, error, retry and cancellation |

See [SCREEN_FLOW.md](SCREEN_FLOW.md) for the routing diagram.

## TileSet, terrain and data

Four editable AtlasSource TileSets use 64 × 64 cells. The shared road set provides Asphalt and Shoulder. Separate Neon District, Port After Dark and Midnight Ridge sets provide terrain and decoration. Terrain set 0 uses Match Sides peering. Demonstration scenes store the ground, road, markings, environment, lighting and boundaries in TileMapLayer nodes. Proposed integration data includes surface name, drivable flag, traction and speed multipliers, hazard flag and boundary flag. Values are metadata for discussion with Role 2. [TILESET_GUIDE.md](TILESET_GUIDE.md) documents terrain IDs and lookups.

## Sound, localization and QA

The original soundtrack comprises three loops and 19 cues, with playback routed through independent Music and SFX buses and a Master control. English and Arabic cover key release screens and the catalog-based mock coach. Copyright notices, the font licenses and the provenance record accompany the build.

QA combines isolated headless suites, actual graphics runs, screenshot inspection, resource and audio-signal checks, and second-process persistence tests. See [QA_FINAL.md](QA_FINAL.md) for run results and limitations. See [SUBMISSION_CHECKLIST.md](SUBMISSION_CHECKLIST.md) for traceability from each instructor requirement to the scene, script and check.

## Team integration and conclusion

Role 2 supplies the physics, authoritative gameplay state and playable tracks. Role 3 supplies the transport, host/guest permissions and synchronization. Role 4 replaces the local asynchronous coach with a backend-backed provider. [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) records the existing contracts for these roles. The presentation, controls, feedback, resource pipeline and local demonstrations are available for academic review and later group integration.

