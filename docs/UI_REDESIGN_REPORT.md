# RACE FUSION · Race UI redesign

**Yahya Abualasab · Group 9 · Role 1**
Local review branch `Feature/UI-Redesign` · Godot `4.7.2.stable.official.ed1daf0bf`, Windows x64, Compatibility renderer.

The source is [Anas Assi’s main branch at 8646f71ceecfd128a15b768d17046ff61d3b9dd7](https://github.com/AnasAsSi1/RaceFusion-Role5/tree/8646f71ceecfd128a15b768d17046ff61d3b9dd7). The complete clone had 433 tracked files and 12 commits. The working tree was clean before import. Git integrity and a full-history backup bundle were verified. The feature branch starts directly at that revision. The destination is [Yahya’s repository](https://github.com/yahyaabualasab1/Group9-Car-Racing-game). This review does not authorize publication.

The team’s original contributions, licenses, credits and instructions remain in [README](../README.md). The design follows the written brief and the in-game fourth level. The three concept image files were unavailable.

## Gameplay comparisons

These are lossless 1920 × 1080 viewport captures. A local QA driver opened the real main scene, selected each difficulty, started the race, waited for the countdown and held the existing accelerate action for 57 physics frames. The captures use the same 60 Hz simulation step, camera, default cars and English locale. The speedometer retains the original smoothing. No telemetry or pixels were substituted.

### Level 1 — Easy / Neon District

Cyan rails, yellow reflectors, illuminated façades, rooftop equipment and landing pads frame the original loop. Easy has no obstacle set to add to the screenshot.

| Before | After |
| --- | --- |
| ![Original Easy / Neon District](images/ui-redesign/01_easy_before.png) | ![Redesigned Easy / Neon District](images/ui-redesign/01_easy_after.png) |

### Level 2 — Medium / Port After Dark

Amber dock lighting and cyan reflectors separate the asphalt from the freight yard. The existing containers have locking bars, side shading and freight tags. Water, cranes and storage tanks remain decorative.

| Before | After |
| --- | --- |
| ![Original Medium / Port After Dark](images/ui-redesign/02_medium_before.png) | ![Redesigned Medium / Port After Dark](images/ui-redesign/02_medium_after.png) |

### Level 3 — Hard / Midnight Ridge

Violet terrain, faceted peaks and magenta edge lights surround the hairpins. Cyan quartz rims distinguish the original rocks from decorative debris.

| Before | After |
| --- | --- |
| ![Original Hard / Midnight Ridge](images/ui-redesign/03_hard_before.png) | ![Redesigned Hard / Midnight Ridge](images/ui-redesign/03_hard_after.png) |

## Editor workflow and file inventory

Open [project.godot](../project.godot). With the game stopped, open any of the three track scenes in **2D** and select **Scenery**. Rail, Reflector and Asphalt are Inspector properties. Expand Scenery to select individual decorative objects, then edit their position, size, tint or lettering. Road, Markings, Lights, StartLine, FinishLine, Route, GameplayLayout, Gates and PreviewVehicles remain separate. Use the original nested scenes for vehicles and obstacles. Avoid editing collision or route data when tuning artwork.

| Changed or new files | Responsibility |
| --- | --- |
| [neon_district](../scenes/race/tracks/neon_district.tscn), [port_after_dark](../scenes/race/tracks/port_after_dark.tscn), [midnight_ridge](../scenes/race/tracks/midnight_ridge.tscn) | Material assignments, decoration nodes, four visual draw connections per scene |
| [shipping_container](../scenes/race/tracks/shipping_container.tscn) and [ridge_rock](../scenes/race/tracks/ridge_rock.tscn) | Art children and rock colors only. These resources belong to the port and ridge. |
| [circuit_art.gd](../scenes/race/art/circuit_art.gd) | Paints the existing baked curve. Only the active redesigned track applies its HUD layout after the race is ready. A transparent SubViewport caches only static scenery during play. Road, markings, cars, obstacles and HUD stay independent. |
| [landmark.gd](../scenes/race/art/landmark.gd) and [container_trim.gd](../scenes/race/art/container_trim.gd) | Inspector-editable props and local container artwork |
| [asphalt.gdshader](../scenes/race/art/asphalt.gdshader) and [night_surface.gdshader](../scenes/race/art/night_surface.gdshader) | Road grain, terrain shading and harbor reflections |
| [race_instruments.tscn](../scenes/race/art/race_instruments.tscn) and [instrument_style.gd](../scenes/race/art/instrument_style.gd) | Inherited layout, panel styles, typography, map border, name tags, countdown, announcements and pause button |
| README.md, this report and images/ui-redesign | Six gameplay PNGs and two editor screenshots. Godot resource UID sidecars accompany the new scripts and shaders. |

Open **race_instruments.tscn** to edit the top-level anchors and offsets under Surface. Its inherited children include the timer, lap and position panels, minimap, speedometer, nitro, messages and pause button. InstrumentStyle previews the accent. Existing player label scenes remain editable in [player_name_indicator](../scenes/ui/hud/player_name_indicator.tscn) and [opponent_indicator](../scenes/ui/hud/opponent_indicator.tscn). The running game creates labels from the roster. Their styles are applied to the live instances. Editor values are sample content from the inherited controls. The screenshots below document editability during development. The final pass also tightened the preview text, countdown and time-policy spacing.

| Track Inspector | HUD Inspector |
| --- | --- |
| ![Editable scenery in the 2D editor](images/ui-redesign/editor_track.jpg) | ![Independent timer and HUD controls](images/ui-redesign/editor_hud.jpg) |

## Locked baseline and preservation audit

The serialized [routes and integration scenes](../scenes/race/tracks), [difficulty presets](../scripts/data/difficulty_presets.gd), [race scene](../scenes/main/race_preview.tscn), [provider](../scripts/race/mock_race_provider.gd), [vehicle code](../scripts/race/preview_car.gd), [race controller](../scripts/race/race_preview.gd) and [original HUD](../scripts/hud/gameplay_hud.gd) were retained. Exact curve handles, route coordinates, boundary segments, drivable polygons, spawns, obstacles and footprints are preserved in Git. All positions below are Godot world coordinates rounded for readability.

| Circuit | Laps and policy | Length / width (px) | Player / opponent at launch | Start or finish |
| --- | --- | --- | --- | --- |
| Neon District | 1, elapsed, no limit | 2985.69 / 114 | (358.05,707.75) / (321.76,732.64) | (336.8,721) |
| Port After Dark | 3, 60 s | 3622.37 / 114 | (345.00,764.50) / (335.97,807.57) | (340,789) |
| Midnight Ridge | 3, 60 s | 5284.84 / 114 | (272.73,761.95) / (270.04,718.04) | (271.2,737) |
| Neon Chaos | 5, 55 s | 4409.87 / 134 | (959.88,810.00) / (959.87,854.00) | (960,835) |

| Circuit | Checkpoint 1 | Checkpoint 2 | Checkpoint 3 |
| --- | --- | --- | --- |
| District | (800.875,281.783) | (1537.675,360.733) | (996.448,601.216) |
| Port | (692.267,311.424) | (1363.371,241.751) | (1243.113,813.652) |
| Ridge | (1359.743,459.922) | (1079.086,303.986) | (964.739,113.227) |
| Chaos | (439.952,282.459) | (960,198) | (1480.048,282.459) |

- The first three use the original width and baked points. Hard retains its reverse checkpoint sequence. The port sprint uses its own curve and finish (1583.2,689). No independent respawn table was found in the race scripts. Existing placement and recovery code is unchanged.
- The port integration scene retains 111 circuit and 138 sprint container instances with 32 × 93 local rectangles. The original container body uses layer/mask 0/0. Artwork changes grant no collision capability.
- Hard retains seven authored rocks and the nine scene tiles supplied by [grid.gd](../scripts/race/grid.gd). The original eight-vertex footprint and body layer/mask 4/1 remain. Grid cells are (9,4), (17,8), (3,6), (17,10), (23,8), (6,9), (17,2), (21,5) and (9,8).
- Runtime snapshots compared every marker, collision body, area, shape, polygon and tile layer in the race tree, including transforms, geometry, masks, occupied cells and enabled flags. All 3,838 entries matched (955, 955, 973 and 955 across the four launches). The only difference in the raw dumps was the engine-assigned numeric suffix on eight anonymous Hard tile bodies and their footprint paths. Normalizing only those suffixes gave identical dumps. All authored names and paths were retained. The original race controller still disables inactive layouts.
- Local and opponent cars keep the original models, steering, acceleration, brake, reverse, nitro, AI, scale and collision handling. The HUD still receives speed, reserve, race state and map positions from the existing provider and the normalized curve from the original route. The game still chooses when to display position, difficulty, time policy and preview text.
- The original menus, pause overlay, navigation, networking contracts, localized strings, AI assistant, records, saves and result calculations have no source changes. All test profiles were isolated. The team lobby and coach retain their local simulation behavior.

### Extreme verification

No changes to the fourth scene, scripts, resources, hazards, HUD, stage progression or controls. Its own renderer remains the default. The three new scene observers check the selected world before applying styling. The private 1920 × 1080 comparison frames produced identical SHA-256 digests `d895ab538f63ee3576c2db1e41bce7893fb2f37b632ac812a130107f92ee4112`. This establishes frame equality for the sampled race state. The team tests below also exercise later stages and multiplayer. No Extreme screenshot is included in the showcase.

## Test evidence

The [Role 5 procedure](ROLE_5_FINAL_REPORT.md) ran on isolated profiles with the original assertions, fixed 60 Hz steps and the three vehicle models. The original and redesigned builds gave the same results.

| Suite | Baseline | Redesign |
| --- | ---: | ---: |
| Neon Chaos, 51 per vehicle | 153/153 | 153/153 |
| Controls, 63 per vehicle | 189/189 | 189/189 |
| Reverse, 14 per vehicle | 42/42 | 42/42 |
| Simulated multiplayer, normal and developer | 3 + 43 | 3 + 43 |
| Original lobby | 31/31 | 31/31 |
| **Role 5 total** | **461/461** | **461/461** |
| Phase 8, settings, Arabic, coach and session flow | 40 passes | 40 passes |
| Phase 9, audio, content and localized mock responses | 91 passes | 91 passes |

A separate paired input replay sampled 94 physics steps per circuit, 376 in total, with acceleration, steering in both directions, nitro input, braking and release. The trace includes the player pose, speed, nitro, opponent position, elapsed and remaining time, lap and place. Pause froze the solo clock and restart restored the countdown. An out-of-order gate sequence failed to earn a lap. Injecting the correct gate events finished the first three circuits at 1/3/3 laps. These are controller tests. Full Extreme wins and reverse tests come from the original suites.

**Existing failures reproduced and left intact**

| Legacy suite | Same observation in both builds |
| --- | --- |
| Race configuration | 30 pass lines, seven failed assertions concerning host editing, unsupported modes, multiplayer time trial, ready reset, invalid laps and confirmed lobby configuration. |
| Gameplay HUD | Seven pass lines. The combined circuit timer, positive speed and three-lap assertion fails. |
| Phase 7 | Eleven pass lines including pause, resume, restart and leave. A null heading access at line 53 interrupts the tour. An eventual zero exit does not count as a pass. |
| Final QA | The supplied scene has no attached runner. A separate launcher loaded the unchanged script directly. Its fixed-asset checks encounter missing racer IDs, paint failures and a null shader material. No full acceptance pass is claimed. |

### Display and performance

Both English and Arabic were rendered on all four levels at 1280 × 720, 1440 × 810, 1920 × 1080 and 1024 × 768. The last window retains a 1024 × 576 content area with letterboxing. The icon and telemetry positions were checked in running frames. Existing Latin names, ordinal suffixes and some time-policy strings remain in Arabic mode. Driver tags can still be close when cars share a grid position. The presentation retains the existing projection and collision rules.

The graphical timing probe used 45 frames per track after 12 warm-up frames at 1440 × 810 on a GeForce MX450. It sampled the median interval between rendered frames with VSync disabled. Machine load varied during testing. These short measurements do not guarantee frame rates on other systems.

| Level | Median ms before → after | Draw calls before → after |
| --- | ---: | ---: |
| Easy | 50.67 → 37.89 | 1049 → 233 |
| Medium | 42.07 → 48.71 | 694 → 653 |
| Hard | 67.97 → 61.05 | 2447 → 572 |
| Extreme | 45.75 → 46.44 | 448 → 448 |

A second, consecutive baseline and redesign run measured 58.88 → 37.32 ms (Easy), 76.60 → 49.57 ms (Medium), 96.02 → 88.64 ms (Hard) and 55.23 → 55.00 ms (Extreme). Medium was slower in the first sample and faster in the second. The draw counts were repeatable. Absolute frame times were high and variable, so a stable 60 FPS is unverified. No gameplay timing, quality defaults or simulation steps were adjusted. Testing covers local Windows play and the supplied lobby simulation. A live network service, every vehicle paint permutation and every possible race state remain outside the verified results.
