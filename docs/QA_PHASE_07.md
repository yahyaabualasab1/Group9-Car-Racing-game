# Phase 7 QA

Godot 4.7.2 Compatibility renderer. The QA scene runs against isolated APPDATA profiles. The project continues to launch into Main Menu by default.

## Run it

- F5 → Start Racing → Confirm Settings. Press Escape or click Pause. Restart and navigation require confirmation. Settings opens a placeholder inside the existing pause menu.
- With `-- --developer-mode`, create a 1v1 room, open Dev Mode · Simulation, simulate a join, ready both players, and start. Under Dev Mode · HUD, use Victory, Defeat, Incomplete, Disconnect Opponent, Finish, or Expire Clock as applicable.
- In multiplayer results press Request Rematch. In Developer Mode use the Accept or Decline controls to simulate a response. Start Rematch appears only after both accept. Normal mode uses a delayed, simulated response.
- For automated coverage use `scenes/qa/phase7_qa.tscn` with APPDATA pointed into `.godot/phase7_qa/`. The same tests produce game captures in graphical mode.

## Coverage

The Phase 7 suite exercises Escape, time freeze and resume, confirmation cancellation, restart, settings, solo leave, finish over a live multiplayer pause, all three solo result presentations, supplied winner and loser results, DNF with no fabricated gap, rematch request and accept/decline, duplicate start prevention, new session IDs, and returning to the same room with readiness reset. The previous Garage, lobby, race configuration, and HUD suites exercise earlier flows. The paused race and result screens use original track and car art from existing phases.

Headless checks passed for the Garage and the Phase 4, 5, 6, and 7 suites. The graphical Phase 7 runs produced 12 game captures at each of the three target sizes.

## Godot screenshots

| State | 1280 × 720 | 1440 × 810 | 1920 × 1080 |
| --- | --- | --- | --- |
| solo pause | [PNG](../qa_screens/phase7/solo_pause_1280x720.png) | [PNG](../qa_screens/phase7/solo_pause_1440x810.png) | [PNG](../qa_screens/phase7/solo_pause_1920x1080.png) |
| multiplayer pause | [PNG](../qa_screens/phase7/multiplayer_pause_1280x720.png) | [PNG](../qa_screens/phase7/multiplayer_pause_1440x810.png) | [PNG](../qa_screens/phase7/multiplayer_pause_1920x1080.png) |
| restart confirmation | [PNG](../qa_screens/phase7/restart_confirmation_1280x720.png) | [PNG](../qa_screens/phase7/restart_confirmation_1440x810.png) | [PNG](../qa_screens/phase7/restart_confirmation_1920x1080.png) |
| leave confirmation | [PNG](../qa_screens/phase7/leave_confirmation_1280x720.png) | [PNG](../qa_screens/phase7/leave_confirmation_1440x810.png) | [PNG](../qa_screens/phase7/leave_confirmation_1920x1080.png) |
| circuit results | [PNG](../qa_screens/phase7/circuit_results_1280x720.png) | [PNG](../qa_screens/phase7/circuit_results_1440x810.png) | [PNG](../qa_screens/phase7/circuit_results_1920x1080.png) |
| sprint results | [PNG](../qa_screens/phase7/sprint_results_1280x720.png) | [PNG](../qa_screens/phase7/sprint_results_1440x810.png) | [PNG](../qa_screens/phase7/sprint_results_1920x1080.png) |
| time trial results | [PNG](../qa_screens/phase7/time_trial_results_1280x720.png) | [PNG](../qa_screens/phase7/time_trial_results_1440x810.png) | [PNG](../qa_screens/phase7/time_trial_results_1920x1080.png) |
| victory | [PNG](../qa_screens/phase7/victory_1280x720.png) | [PNG](../qa_screens/phase7/victory_1440x810.png) | [PNG](../qa_screens/phase7/victory_1920x1080.png) |
| defeat | [PNG](../qa_screens/phase7/defeat_1280x720.png) | [PNG](../qa_screens/phase7/defeat_1440x810.png) | [PNG](../qa_screens/phase7/defeat_1920x1080.png) |
| disconnected | [PNG](../qa_screens/phase7/disconnected_1280x720.png) | [PNG](../qa_screens/phase7/disconnected_1440x810.png) | [PNG](../qa_screens/phase7/disconnected_1920x1080.png) |
| rematch waiting | [PNG](../qa_screens/phase7/rematch_waiting_1280x720.png) | [PNG](../qa_screens/phase7/rematch_waiting_1440x810.png) | [PNG](../qa_screens/phase7/rematch_waiting_1920x1080.png) |
| rematch accepted | [PNG](../qa_screens/phase7/rematch_accepted_1280x720.png) | [PNG](../qa_screens/phase7/rematch_accepted_1440x810.png) | [PNG](../qa_screens/phase7/rematch_accepted_1920x1080.png) |

## Changed files

- `scenes/main/race_results.tscn`, `scripts/screens/race_results.gd`, `scripts/components/race_result_widgets.gd`, and `scripts/race/mock_rematch.gd`.
- `scripts/hud/gameplay_hud.gd`, `scripts/components/race_modal.gd`, `popup_dialog.gd`, `race_button.gd`, and `scripts/hud/player_name_indicator.gd`.
- `scripts/race/race_preview.gd`, `mock_race_provider.gd`, and `preview_car.gd`.
- `scripts/screens/screen_router.gd`, `scripts/lobby/mock_lobby_service.gd`.
- `scenes/qa/phase7_qa.tscn`, `scripts/qa/phase7_qa.gd`, the revised Phase 6 QA, and `qa_screens/phase7/`.
- README, UI Guide, and Integration Guide.

## Scope

Pause settings are a placeholder. Results, timing, and rematch behavior are local simulations. The results view consumes the supplied winner and metrics. A race result with no confirmed winner can show an incomplete result without declaring victory or defeat.

