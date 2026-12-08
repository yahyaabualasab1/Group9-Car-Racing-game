# Final QA · RACE FUSION · Group 9

Test date: 7 December 2026. Engine: **Godot 4.7.2.stable.official.ed1daf0bf**. Platform: Windows x86-64, Compatibility/OpenGL renderer. Each automated run used an isolated Godot user data directory. F5 in the delivered source starts the normal Main Menu.

## Regression and persistence

| Suite | Checked behavior | Result |
| --- | --- | --- |
| Garage capture | Three vehicles, six paints, art and stats updates, discarding edits and Main Menu sync | PASS |
| Multiplayer | Create/join, malformed/missing/full codes, room preservation, two-player gate, host/guest permissions, disconnect and ready state | PASS |
| Race Configuration | All tracks and modes, mode compatibility, laps and time, cancellation, unchanged/changed room settings and local save | PASS |
| Gameplay HUD | Three environments, solo and 1v1 UI, countdown, speed/nitro/timer, progress, markers and disconnect | PASS |
| Phase 7 | Pause/resume, restart/leave, results payload, Circuit/Sprint/Time Trial, Victory/Defeat/DNF and rematch | PASS |
| Phase 8 | Settings routing, remapping and conflicts, audio state, display rollback, local chat error/timeout/retry/history | PASS |
| Phase 9 | Runtime TileSets, English/Arabic layouts, catalog answers, audio routing and crossfade | PASS |
| Final cross-screen tour | Scene loads, artwork dimensions and alpha, repeated Exit cancel, Garage, local room, all HUD modes, results, Arabic settings and coach | PASS |
| Separate restart | Garage paint and vehicle, keyboard remap, volume and locale restored from disk | PASS |

The headless regression processes completed with no GDScript or engine warnings. Tests use the real scene router, fixture data and an isolated save. None require a third-party service.

## Graphical, accessibility and audio results

| Window | Observed run |
| --- | --- |
| 1280 × 720, windowed | Final screenshots captured |
| 1440 × 810, windowed | Final screenshots captured; English and Arabic route tour |
| 1920 × 1080, fullscreen | Final screenshots captured |
| 1024 × 768, windowed | Final screenshots captured; 1024 × 576 content area in the 4:3 window |

The 22 numbered screenshots correspond to the requested screens. The submission includes a reference set from 1440 × 810, and the working project retains the other sizes. Small layout fixes separated the entry/results headings from their subtitles. The vehicle-paint shader now replaces bright saturated body colors while protecting dark wheel and glass details. Exit confirmation uses single signal connections, and focus callbacks ignore buttons removed during a quick reopen. The default control layout keeps identifiers, directions and lap/time displays stable in Arabic.

English and Arabic reviews cover the main routes, including Settings and localized local coach replies. The paired captions and title sizes preserve the controls at the target sizes. Branded names, occasional technical labels, some motorsport abbreviations and diagnostics remain in Latin script. These are documented in [LOCALIZATION_GUIDE.md](LOCALIZATION_GUIDE.md). Keyboard-focus and pause paths were exercised using native signals and input injection. Screen-reader, controller and exhaustive manual clicking were outside the test matrix.

Godot's mixed output was sampled with AudioEffectCapture in the native graphics test. Bus gain, zero mute, independent Music/SFX, transition routing and single-deck playback after crossfade were checked. Cue files were included, and countdown, result and mock chat interactions were exercised. Subjective playback quality was not assessed by listening.

## Tiles, packaging and scope

The Phase 9 and final scenes load four editable 64 px TileSets, verify atlas size and terrain peering, exercise road paint and erase, and read metadata from an actual TileMapLayer. The three themed demos and the resource workbench are included in the source. Terrain data and traction/speed values are proposed handoff metadata for the Gameplay Developer.

The source scan found no hardcoded user directories, authentication secrets or external-network client calls in the runtime scripts. Developer-only tools default to hidden. Godot's local import cache, early captures, templates, legacy car art and an unused `node_2d.tscn` scratch scene are excluded from delivery. The working files were preserved. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the verified artwork lineage, conservative exclusions, font licenses and Godot runtime notices.

## Windows export and archive validation

The `Windows UI Demo` preset uses the official Godot 4.7.2 Windows x86-64 release template. The distributed EXE boots with its adjacent PCK using the production Main Menu. A separate, instrumented Windows export used the same runtime content and template to exercise the full screen tour and verify Garage selection and paint after a second launch. That test build is excluded from delivery. The shipping executable and PCK remain paired and include the official Godot notices.

A sandboxed Godot editor/import invocation emitted a safe-save warning at startup. Resource imports completed, the export returned success, and the resulting project and runtime were validated separately. The archive validation checks CRC integrity, verifies all required files, excludes project caches and reference-dependent assets, and opens its extracted copy from an isolated location.

The ZIP is intended for academic UI demonstration and integration. Playable racing physics, a networked lobby, online rankings and real AI belong to other roles. AI-assisted asset approval remains subject to the academic submission's rules. Non-Windows exports and other OS behavior were not tested.

