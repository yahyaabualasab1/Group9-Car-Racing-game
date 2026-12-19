# Role 5 final report — Neon Chaos

**Anas Assi · Group 9 · Advanced Level Design & Development**
RaceFusion · Godot 4.7.2 · GDScript · Windows x86-64

## Contribution

Anas Assi designed and integrated the fourth solo circuit, Neon Chaos. Stage 6 extends baseline `71d1792`. Its linked hairpins, mandatory roundabout, alternating barriers and short race clock reward clean exits and careful use of nitro. The car starts on the lower straight facing left. Purple and red rails distinguish the two edges of the road.

The level uses the Role 1 interface, theme and navigation and the Role 2 driving, AI movement, collision, timing and record systems. Level-specific work includes the curve, artwork, editable barriers, generated rails and gates, Extreme configuration, opponent tuning, HUD adjustments, localization and tests. Stage 7 connects the same circuit to the existing local multiplayer simulation.

| Fixed solo race | Laps | Clock |
| --- | ---: | ---: |
| Easy · Neon District | 1 | Unlimited |
| Medium · Port After Dark | 3 | 60 s |
| Hard · Midnight Ridge | 3 | 60 s |
| Extreme · Neon Chaos | 5 | 55 s |

## Launch and demonstrate

1. In Godot 4.7.2 Project Manager choose **Import** and select the Role 5 folder's [project.godot](../project.godot). Open the project and let imports finish. Press **F5** to run the main scene. F6 runs only the open scene.
2. Select **Start Racing → Level 04 / Extreme**. Show the card, review map, five laps, 55-second limit and personal records. Select **Start Race**.
3. Wait for the three-second countdown. Hold **Up** to accelerate and follow the arrows left from the checkered line. Use **Left** and **Right** to steer. Release acceleration and hold **Down** to brake or reverse. Hold **Space** with acceleration for nitro on the straight. Release Space to recharge.
4. Point out the timer, position, lap count, speed, nitro and two minimap markers. Approach a barrier to demonstrate blocking. Follow the full circuit in order. Crossing the line alone earns no lap.
5. Press **Esc** to pause. Show the frozen clock, then **Resume Race**. Choose **Restart Race** and confirm to reset both cars, laps, nitro and the countdown. **Leave Race** returns to the selected difficulty.
6. Finish five valid laps before the computer and before time expires for **You Win**. A stationary player normally sees **You Lose** when the computer completes lap five. If neither finishes by 55 seconds the result is **Time Expired**. Use the automated test below for a repeatable timeout.
7. Use **Race Again** to replay or **Change Difficulty** to review the saved result. For Arabic, return to the main menu, open **Settings**, select Arabic and apply the change. Repeat the selection and race. Press **F8** to stop an editor run.

## Stage 6 circuit and editor workflow

Open `scenes/race/tracks/neon_chaos.tscn`. Edit Route in the 2D view to change the 25-point Curve2D in `neon_chaos_route.tres`. Keep the first and last points coincident with matching tangents. The baked lap measures 4,443.75 world units. The bottom grid leads left through an uphill hairpin, a return bend and a pinched entry to the central island. Follow the arrows clockwise past 04 and take the right chicane back to the lower straight.

`scripts/race/neon_chaos.gd` rebuilds continuous collision segments and the two neon rails. The road narrows from 134 to 112 units beside the island. The gates sit at the start and quarter distances. Checkpoint 2 sits on the far side of the roundabout. The player needs three ordered forward crossings and the finish. Solid rails block a direct crossing through the island. The card, review map and minimap all consume the same curve.

Move the ten children under Obstacles independently. The four tires and three sliders share `neon_barrier.tscn`, an AnimatableBody2D with a 17-unit collision radius. A slider's position selects a route station and side. Phase sets the timing. Pulse positions set circle centers. Ice1 and Ice2 under Surfaces are separate from the ten. Their detection rectangles follow the nearest road frame. Recheck clearance after edits.

The new files are `scripts/race/chaos_device.gd` and its Godot identifier `chaos_device.gd.uid`. This tool script draws tread, cyan sliders, countdown rings, radial bursts and ice stripes. It also computes movement and overlap. The existing GameAudio notification and error cues provide stage and activation sounds.

## Shared race clock

The leading car's lap sets the stage for both racers. Each change starts a new stage clock. Pausing freezes the clock and restarting recreates the scene.

| Lap | HUD announcement | Change |
| --- | --- | --- |
| 1 | Hairpins | Four tires block the driving line |
| 2 | Moving Gates | Three solid sliders sweep sinusoidally with 14 units of amplitude |
| 3 | Blast Zones | Three staggered circles cycle every 4.60 s, active for 0.36 s |
| 4 | Ice Sectors | Grip and braking drop to 68%. Pulses repeat every 4.05 s and last 0.47 s |
| 5 | Final Chaos | 52% grip and braking, 23-unit slider amplitude, 3.50 s pulse cycle with 0.58 s active |

Each pulse begins disarmed. Once armed, a dim safe ring switches to a flashing red and amber countdown for 1.65 s, then a bright burst, then cyan cooldown before returning to safe. The vehicle center must be outside the 34-unit radius while active. A player hit ends the run with Game Over and Blast Hit. A computer hit eliminates it from the road and ranking contention. The player still needs five valid laps. Steering and braking recover when the car leaves ice.

`scripts/race/race_preview.gd` tunes Extreme car size and pacing, advances the stage, handles elimination and directs the opponent. The computer looks ahead for bends and hazards, shifts lanes before an obstruction and tests each movement against physics. It uses the existing lateral retry and reverse recovery. Ice limits its steering shifts and pace. Only successful route travel counts, with reverse travel subtracted. `scripts/race/preview_car.gd` scales player steering and braking by the current grip, defaulting to 1.0. The Extreme banner in `scripts/hud/gameplay_hud.gd` sits below the road. `scripts/screens/race_results.gd` supplies the Game Over heading. English keys and Arabic text live in `assets/localization/ui.csv` and its generated `ui.ar.translation`.

## Stage 6 steering and reverse fixes

For the local Neon Chaos car, the steering adjustment adds 1.5 radians per second to each model's turn rate. A 0.3 s turn stays below 90° while accelerating, preserving forward travel and each model's handling. Ice still reduces the turn rate. In reverse, steering changes sign so **Down + Left** backs left and **Down + Right** backs right.

Baseline `71d1792` already allowed negative speed. Its throttle branch took priority when Up and Down overlapped, and a collision could stop the body while forward speed accumulated. With collision speed clearing disabled, the Vortex GT retained 512 units/s against a wall and made no backward progress in 0.3 s.

In Neon Chaos, Down interrupts throttle and nitro. After a slide collision, the controller clears stored speed when actual motion falls below 5 units/s. Faster glancing slides retain momentum. Hold Down to brake through zero and accelerate backward, release it to coast to a stop, then press Up to drive forward again.

## Stage 7 local multiplayer

From the project root, launch Godot with `godot --path . -- --developer-mode`. The separator passes the flag to the game. The lobby exposes **DEV MODE · SIMULATION** only when the flag is present and the service supports simulated joins. The bar starts collapsed.

1. Choose **Multiplayer → Create Room → DEV MODE · SIMULATION → Simulate Join**.
2. Open **Configure Race**, select the fourth card **Neon Chaos**, verify **Level 04 / Extreme**, then choose **Confirm Settings**. Changing settings clears both Ready states.
3. Choose **Ready Up → Remote Ready → Start Race**. Only a host with two connected, ready racers and valid settings can launch. A guest can inspect the settings.
4. Watch **SIMULATED 1V1** and the countdown. Drive normally or stay on the grid to see the simulated rival trigger Moving Gates, Blast Zones, Ice Sectors and Final Chaos. The race menu leaves the clock running.

The fourth card draws the authored loop and uses the Extreme preset for five laps, 55 seconds and opponent pacing. The existing router forwards the room code, loadouts and generated racer IDs. The local driver earns laps through ordered forward crossings. The mock rival earns laps through collision-checked route travel. The race now finds the leader across racer IDs, including the generated opponent ID. All ten obstacles and both ice surfaces use one stage start time and one elapsed race clock.

The checkout uses `mock_lobby_service.gd`, `mock_race_provider.gd` and `mock_rematch.gd`. Role 3 networking remains pending. No remote room service, peer transport or cross-device synchronization is connected to this flow. All results below describe local execution.

## Godot 4.7.2 verification

**Stage 7 · 461/461 checks passed** across 12 headless runs on Windows build `4.7.2.stable.official.ed1daf0bf` at 60 FPS. All 384 existing race, controls and reverse checks passed again. The original lobby suite passed 31 checks. The new [multiplayer suite](../scripts/qa/neon_multiplayer_qa.gd) passed 43 checks with developer mode and three on normal launch.

The simulated opponent won in 50.15 s while the host stayed on lap one. All five stages appeared in order and all twelve devices tracked the same stage clock. Separate tests checked both Ready orders, invalid settings, room results, rematch acceptance, blast defeat, reverse steering displacement and timeout. The blast fixture positioned the host on an armed circle. The timeout fixture advanced the clock. Levels 1–3 each launched and moved under keyboard input from the lobby.

### Single Player and driving regressions

| Vehicle | Race | Controls | Reverse | Passed | Five-lap win | Time left |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Vortex GT | 51 | 63 | 14 | 128 | 47.80 s | 7.20 s |
| Inferno RS | 51 | 63 | 14 | 128 | 48.50 s | 6.50 s |
| Phantom RX | 51 | 63 | 14 | 128 | 47.05 s | 7.95 s |
| **Total** | **153** | **189** | **42** | **384** | — | — |

The five-lap trials use the solo flow. The automated driver reads the curve and device positions and sends acceleration, steering and nitro actions. It never repositions the car, injects laps or overrides collisions during those trials.

The control and reverse suites inject Godot `InputEventKey` presses and releases. Steering checks cover both directions from four headings at stages 1, 4 and 5, including nitro and reduced grip. The reverse suite sets up wall and tire contacts on the live track, then isolates free movement away from the rails. Each car backed up 14.32 world units from a head-on wall or tire contact and 14.31 from an angled wall contact in 0.3 s. Each traveled over 140 units backward in a 1.5 s sustained interval after braking. Checks also covered overlapping keys, both steering directions, coasting and forward recovery.

The computer won the separate stationary-player race in 50.15 s. Other checks covered seven swept collisions, all three slider excursions, pulse states, warning avoidance, grip changes, roundabout passage each lap, both rails, skipped and reversed gates, stage progression, pause, restart, results and records. The timeout fixture advances the clock. The blast defeat fixture places a stationary player on Pulse3 with lap 3 armed and waits for activation. Each profile gained one win and three losses. Levels 1–3 passed map, launch, acceleration and return checks.

Rendered tests use the OpenGL compatibility renderer at 1280 × 720. Each language has selection, HUD, Final Chaos, warning, active burst, pause, timeout and Game Over captures. The capture fixture selects a late lap for inspection. The banner sits clear of the island and tires draw above the ice. Look for white-orange bursts, red countdowns and the translated blast reason. PNGs and run logs remain local under `.godot/`.

### Repeat the tests on Windows

Run these commands in PowerShell from the project root after importing the project. Adjust only the executable location on another PC. Use a dedicated shell so the temporary profile paths apply only to this test session.

~~~powershell
$godot = "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$PWD\.godot\qa\role5"
$env:LOCALAPPDATA = $env:APPDATA
& $godot --headless --path . --import
if ($LASTEXITCODE -ne 0) { throw "Godot import failed" }
foreach ($car in 'vortex_gt', 'phantom_rx', 'inferno_rs') {
    foreach ($suite in 'neon_chaos_qa', 'controls_qa', 'reverse_qa') {
        $env:APPDATA = "$PWD\.godot\qa\drive_$car-$suite"
        $env:LOCALAPPDATA = $env:APPDATA
        & $godot --headless --path . --fixed-fps 60 "scenes/qa/$suite.tscn" -- $car
        if ($LASTEXITCODE -ne 0) { throw "$suite failed for $car" }
    }
}
foreach ($run in 'normal', 'developer', 'legacy') {
    $env:APPDATA = "$PWD\.godot\qa\stage7_$run"
    $env:LOCALAPPDATA = $env:APPDATA
    $scene = if ($run -eq 'legacy') { 'multiplayer_qa' } else { 'neon_multiplayer_qa' }
    $flags = @()
    if ($run -ne 'normal') { $flags = @('--', '--developer-mode') }
    & $godot --headless --path . --fixed-fps 60 "scenes/qa/$scene.tscn" @flags
    if ($LASTEXITCODE -ne 0) { throw "Lobby QA failed for $run" }
}
# Optional graphical captures
$env:APPDATA = "$PWD\.godot\qa\role5_capture"
$env:LOCALAPPDATA = $env:APPDATA
& $godot --path . --rendering-method gl_compatibility --resolution 1280x720 --audio-driver Dummy --fixed-fps 60 scenes/qa/neon_chaos_qa.tscn -- --capture
~~~

Expect exit code 0 from all 12 runs, with 51, 63 and 14 PASS lines per vehicle and 3, 43 and 31 for the lobby runs. The race suite also prints `QA failures 0`. The optional graphical run saves `en_*` and `ar_*` PNGs under `.godot/`. Keep these local profiles, logs and captures out of Git.

### Scope and limitations

The engine reported a Windows root certificate store error during startup. Offline runs completed. The tests used dummy audio. Human difficulty, audible mixing, other platforms and full races for Levels 1–3 remain unverified. The timed controller has precise knowledge of the curve. Its results establish feasibility under game physics. The AI avoidance check exercises its lane choice. No separate forced AI elimination or recovery timing test was performed.

See the [requirements checklist](ROLE_5_REQUIREMENTS_CHECKLIST.md).
