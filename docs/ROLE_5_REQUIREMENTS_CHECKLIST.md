# Role 5 requirements checklist

**Anas Assi · Advanced Level Design & Development · Stage 7 · Neon Chaos · Godot 4.7.2**

**461/461 automated checks passed** including all 384 existing checks across Vortex GT, Phantom RX and Inferno RS. Each passed 128 checks across the [race](../scripts/qa/neon_chaos_qa.gd), [controls](../scripts/qa/controls_qa.gd) and [reverse](../scripts/qa/reverse_qa.gd) suites. See the [final report](ROLE_5_FINAL_REPORT.md) for setup, timings and reproduction commands.

## Stage 7 multiplayer simulation

- [x] [New integration suite](../scripts/qa/neon_multiplayer_qa.gd) passed 43 developer-mode checks and three normal-launch checks. The [original lobby suite](../scripts/qa/multiplayer_qa.gd) passed 31 checks.
- [x] Simulation controls remain hidden on normal launch. Developer mode supports joining, Ready changes and departure. Both racers must be ready for the host to start. Changing tracks resets readiness.
- [x] The fourth circuit card shows the authored Extreme route. Invalid lap counts, time limits, difficulties and modes are rejected.
- [x] The simulated opponent led all five stages and won in 50.15 s. All twelve devices shared the stage clock. Room results, rematch, blast defeat, timeout, reverse steering and return to lobby passed.
- [x] Levels 1–3 launched with their original rules and responded to acceleration through the lobby.
- [ ] Cross-device play requires the pending networking integration. These checks use one local process.

## Stage 6 features and Single Player regressions

- [x] The [README](../README.md) preserves the original team credits and identifies Anas Assi’s Role 5 contribution.
- [x] Extreme remains a solo five-lap, 55-second race. All four difficulty cards fit at the two tested logical widths.
- [x] Closed editable circuit with hairpins, chicanes, gates and roundabout. The card, review and minimap match the authored curve.
- [x] Inner rail, outer rail and island chord blocked swept motion. Reverse and incomplete gates earned no lap. All winning runs visited the roundabout on each lap.
- [x] Ten primary devices. Four tires and three sliders blocked swept car bodies. Three timed circles complete the set. Each slider moved during sampling.
- [x] Safe, warning, active and cooldown overlap checks passed. A stationary player in a live circle reached Game Over. English and Arabic results identify the cause.
- [x] The computer chose an avoidance lane during warning and completed five laps in 50.15 s against a stationary player.
- [x] Two ice surfaces are separate from Obstacles. Live player grip dropped and recovered. Steering and brake code use the same grip factor.
- [x] All five stages occurred during each driving run. Pausing froze stage and race clocks. Restart reset the stage, pulse clock and slider visibility.
- [x] The leader advances both cars through Hairpins, Moving Gates, Blast Zones, Ice Sectors and Final Chaos. The last stage increases slider travel and blast duration and reduces ice grip to 52%.
- [x] **Race · 153/153.** Five-lap wins took 47.05 s (Phantom RX), 47.80 s (Vortex GT) and 48.50 s (Inferno RS). Computer win, blast defeat, timeout, restart and record reload passed.
- [x] **Controls · 189/189.** Up with Left or Right maintained forward travel from four headings on normal and reduced grip. Nitro steering and steering away from contact passed.
- [x] **Reverse · 42/42.** Down takes priority during key overlap, brakes and then reverses. Each car backed away from walls and tires by over 14 units in 0.3 s and sustained over 140 units of backward travel in 1.5 s. Both reverse turns, release to coast and return to forward driving passed using injected keyboard events.
- [x] English and Arabic graphical captures cover selection, racing, escalation, countdowns, bursts, pause and both defeat screens.
- [x] Levels 1–3 passed launch, map, movement and navigation checks. Their track resources were untouched.
- [ ] Human playtesting, audible sound review, forced computer elimination, timed recovery and full-length original-level regression races remain outside the recorded checks.

The [track scene](../scenes/race/tracks/neon_chaos.tscn) references the new [device script](../scripts/race/chaos_device.gd) and existing barrier scene. Preserve the new script UID alongside it.
