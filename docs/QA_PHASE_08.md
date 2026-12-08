# Phase 8 QA

## How to test in Godot

1. Open `project.godot` in Godot 4.7.2 and press F5.
2. Select **Settings** and try the five categories. Test Music and SFX on Audio. Choose a different display mode and let the confirmation expire. Bind Pause to P, apply, then start a solo race and use P to open the pause menu. Use Default Controls and Apply to restore Escape.
3. Choose **FUSION AI** from the Main Menu. Send a suggested question, type another question and use Enter, and use Shift + Enter for multiline input. Leave and reopen the assistant to see the same conversation. Clear it through the confirmation dialog.
4. For the automated suite, set APPDATA to a fresh folder whose path includes `phase8_qa` so that the suite never uses the player's save. Run `res://scenes/qa/phase8_qa.tscn` from the command line with `--headless` or `--resolution 1440x810`. Use `--fullscreen --resolution 1920x1080` for the fullscreen run. Run again with the same profile and `-- --verify-persistence` to check the preferences written by the first process. The suite temporarily shortens the 12-second display countdown.

## Recorded runs

| Run | Result |
| --- | --- |
| Headless, fresh profile | Passed |
| Headless, second process with the same profile | Passed |
| Native OpenGL window, 1280 × 720 | Passed |
| Native OpenGL window, 1440 × 810 | Passed |
| Native OpenGL fullscreen, 1920 × 1080 | Passed |
| Garage, Multiplayer, Race Configuration, HUD, and Phase 7 regression suites | Passed |

## Coverage

| Area | Checks |
| --- | --- |
| Settings | Native slider and mute state, Master bus volume, Music and SFX test clips, runtime quality and animation settings, frame limit and VSync, native fullscreen and window sizing, confirmation and timed reversion, key conflicts and Escape cancellation, key restore and InputMap, Arabic setting, Apply, Cancel, factory defaults and unsaved Back |
| Persistence | Clean ConfigFile round trip and second-process reload of volume, language and remapped Pause. Existing Garage and race preferences verified independently. |
| Race integration | Opening Settings with the remapped Pause hotkey, solo frozen in Settings, 1v1 time advancing, in-race navigation restored, finished 1v1 dropping Settings and restoring the saved audio before Results |
| Assistant | Main Menu entry, keyboard focus, suggested questions, Enter handling, empty and over-limit validation, max-length wrapping, scrolling, asynchronous typing, catalog answers, deterministic error and timeout, retry without duplicate user entry, cancellation, returning to retained history and confirmed clear |
| Regression | Garage preview and paint selection, persistent Garage data via the race configuration suite, room entry, host and guest permissions, track/mode rules, HUD, pause, results, rematch and room state |

## Captures

Actual Godot frames are in `qa_screens/phase8/`. Each run captures Audio, Graphics, Display, Controls, active rebinding, Language, Arabic, the display confirmation, FUSION AI welcome, chat, suggested questions, typing, error/retry, Main Menu, and race pause Settings. A screenshot suffix indicates its starting test run. Display confirmation captures taken after switching to fullscreen render at 1920 × 1080.

Godot uses a 1920 × 1080 logical UI canvas with canvas-items stretching. Fullscreen follows the desktop display. A requested windowed size is reduced when its decorations would otherwise exceed the usable desktop area.

## Change inventory

- Scenes and QA: `scenes/main/settings.tscn`, `scenes/main/fusion_ai.tscn`, `scenes/qa/phase8_qa.tscn`, `scripts/qa/phase8_qa.gd`, `scripts/qa/gameplay_hud_qa.gd`, `scripts/qa/phase7_qa.gd`, and `qa_screens/phase8/`.
- Settings: `project.godot`, `scripts/state/game_settings.gd`, `scripts/screens/settings_screen.gd`, `scripts/components/settings_widgets.gd`.
- Assistant: `scripts/screens/assistant_screen.gd`, `scripts/assistant/mock_coach.gd`, `scripts/assistant/racing_context.gd`, `scripts/components/coach_avatar.gd`, `scripts/components/coach_input.gd`.
- Shared UI: `scripts/components/phase8_ui.gd`, `navigation_bar.gd`, `race_button.gd`, `popup_dialog.gd`, `race_modal.gd`, `player_profile_card.gd`, `ambient_fx.gd`, `lobby_player_card.gd`, and `race_result_widgets.gd` under the same components directory.
- Screen and runtime integration: `scripts/screens/screen_router.gd`, `main_menu.gd`, `garage_screen.gd`, `multiplayer.gd`, `race_configuration.gd`, and `race_results.gd` under the same screens directory. Also `scripts/hud/gameplay_hud.gd`, `scripts/race/preview_atmosphere.gd`, and `scripts/race/preview_environment.gd`.
- Documentation: `README.md`, `docs/UI_GUIDE.md`, `docs/INTEGRATION_GUIDE.md`, and this report.

## Boundaries

The race demo consumes Pause. The other six actions are registered and persisted for the future gameplay controller. Arabic covers Settings and Main Menu navigation. FUSION AI gives English catalog-based replies locally and retains history until application exit. Error and timeout fixtures are controlled by the QA scene. Voice and network integrations are outside this phase.

