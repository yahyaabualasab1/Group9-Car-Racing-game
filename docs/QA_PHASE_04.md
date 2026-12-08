# Phase 4 QA

Godot 4.7.2, Compatibility renderer. Run the normal project with F5, then choose **Multiplayer**. Phase 4 stops at the lobby for review.

## Reproduce

- **Create Room** opens a 1/2 room as host. Use **Demo Controls → Simulate Join**, **Ready Up**, and **Remote Ready** to unlock Start Race. The resulting dialog confirms the demo state.
- Join with `NEON01` to open a room as a guest. `FULL02` exercises the full-room message. Any other valid six-character code demonstrates room not found.
- **Invite Friend** opens the room-code sharing dialog. **Copy Room Code** copies the code directly.
- Run `scenes/qa/multiplayer_qa.tscn` in Godot for state assertions and, with a graphics driver, rendered captures. The QA scene uses the current saved loadout, checks Garage editing and discarding, and probes write/read access through a separate temporary file in `user://`.

## Verified behavior

- Main Menu navigation to Garage and Multiplayer, return to Main Menu, and return from a room to Entry.
- Room creation, missing/invalid/unknown/full-code feedback, case-insensitive guest join, clipboard sharing in graphical runs.
- Waiting and occupied slots, 1/2 and 2/2 counts, second player join/leave, rejection when at capacity, opponent disconnection and host disconnection.
- Local and remote readiness, host and guest permissions, validity and readiness checks for Start Race, the start signal, mock preset changes and readiness reset, and leave confirmation.
- Saved Garage vehicle and paint in the lobby, next vehicle and paint controls in the Garage, discard without overwriting the saved choice.
- The earlier `user://` issue did not recur. The current environment provides a writable Godot data directory in both headless and graphical runs. The game save path and save implementation were kept.

## Captures

Actual Godot renders are in [qa_screens/phase4](../qa_screens/phase4). Each resolution includes Main Menu, Garage, Multiplayer Entry, waiting host, two players with mixed readiness, both players ready, and the guest view. Fullscreen was used for the exact 1920 × 1080 capture.

| View | 1280 × 720 | 1440 × 810 | 1920 × 1080 |
| --- | --- | --- | --- |
| Main Menu | [PNG](../qa_screens/phase4/main_menu_1280x720.png) | [PNG](../qa_screens/phase4/main_menu_1440x810.png) | [PNG](../qa_screens/phase4/main_menu_1920x1080.png) |
| Garage | [PNG](../qa_screens/phase4/garage_1280x720.png) | [PNG](../qa_screens/phase4/garage_1440x810.png) | [PNG](../qa_screens/phase4/garage_1920x1080.png) |
| Multiplayer Entry | [PNG](../qa_screens/phase4/entry_1280x720.png) | [PNG](../qa_screens/phase4/entry_1440x810.png) | [PNG](../qa_screens/phase4/entry_1920x1080.png) |
| Waiting host | [PNG](../qa_screens/phase4/waiting_1280x720.png) | [PNG](../qa_screens/phase4/waiting_1440x810.png) | [PNG](../qa_screens/phase4/waiting_1920x1080.png) |
| Ready and Not Ready | [PNG](../qa_screens/phase4/mixed_ready_1280x720.png) | [PNG](../qa_screens/phase4/mixed_ready_1440x810.png) | [PNG](../qa_screens/phase4/mixed_ready_1920x1080.png) |
| Both ready as host | [PNG](../qa_screens/phase4/both_ready_1280x720.png) | [PNG](../qa_screens/phase4/both_ready_1440x810.png) | [PNG](../qa_screens/phase4/both_ready_1920x1080.png) |
| Guest | [PNG](../qa_screens/phase4/guest_1280x720.png) | [PNG](../qa_screens/phase4/guest_1440x810.png) | [PNG](../qa_screens/phase4/guest_1920x1080.png) |

The rooms, opponents, and tracks are local demo data. Race settings use two mock presets. The full Race Configuration screen and real networking belong to later milestones.

## Phase 4 files

- Entry and room presentation: `scenes/main/multiplayer.tscn`, `scripts/screens/multiplayer.gd`.
- Routing and Garage: `scripts/screens/main_menu.gd`, `scripts/screens/screen_router.gd`, `scripts/screens/garage_screen.gd`, `scripts/data/vehicle_catalog.gd`.
- Lobby adapter and rules: `scripts/lobby/mock_lobby_service.gd`, `scripts/lobby/lobby_rules.gd`.
- UI components: `scripts/components/lobby_player_card.gd`, `racing_avatar.gd`, `player_profile_card.gd`, `player_status_indicator.gd`, `car_stats_card.gd`, and `race_button.gd` in the same folder.
- QA: `scenes/qa/multiplayer_qa.tscn`, `scripts/qa/multiplayer_qa.gd`, and `qa_screens/phase4/`.
- Documentation: `README.md`, `docs/UI_GUIDE.md`, `docs/INTEGRATION_GUIDE.md`, and this report.

