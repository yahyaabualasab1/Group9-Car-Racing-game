# RACE FUSION UI Guide

The original Master Development Prompt remains the primary requirements source. The Main Menu, Garage, 1v1 Lobby, Race Configuration, and Gameplay HUD share Rajdhani typography, palette, and native Godot controls.

## Visual direction

- Premium stylized street racing, night garage, wet floor reflections, cyan and magenta ambient light.
- RACE FUSION identity: neon yellow, electric cyan, dark cinematic surfaces, restrained purple accents, compact motorsport metadata.
- Car and garage art are independent texture assets. Buttons, cards, labels, progress bars, dialogs, and navigation remain native editable Godot Controls.
- Do not copy third-party racing-game logos, branding, cars, or interface layouts.

## Design tokens and type

- Shared palette and button style states: `themes/race_fusion_design.gd`.
- Godot Theme default font: `themes/race_fusion_theme.tres`.
- Primary: `#F5F500`; cyan: `#00E5FF`; background: `#090B12`; surfaces: `#141923` / `#1B2230`.
- Main copy: `#F4F6FA`; supporting copy: `#9299A8`; status colors: success `#39E58C`, error `#FF4565`, warning `#FFB547`.
- Rajdhani Regular, SemiBold, and Bold live in `assets/fonts/` with the bundled OFL license.
- Use an 8 px spacing rhythm, rounded 6–10 px panels, and selective glow only on action and status accents.

## Reusable Controls and data

Script components are under `scripts/components/`; corresponding PackedScenes are under `scenes/ui/components/`.

- `PrimaryButton` / `SecondaryButton`: racing stripe accents, hover/pressed/focus/disabled styling, scalable feedback.
- `NavigationBar`: reusable menu data, item signal, selected marker.
- `PlayerProfileCard`: shared helmet avatar, username, level, rank, and animated XP. The full-size lobby player card also uses the helmet artwork.
- `PlayerStatusIndicator`: ready, not-ready, host, connected, disconnected.
- `CarStatsCard`: speed, acceleration, handling, and nitro with animated bars and numeric labels.
- `TrackCard`: a keyboard-focusable photo button with track difficulty, hover feedback, and a yellow selected frame.
- `TrackRoutePreview`: draws the catalog's conceptual route using normalized points. The white marker indicates start. The yellow finish appears on open routes.
- The `scenes/ui/hud/` components provide the speed gauge, nitro reserve, position, race timer, lap and progress readouts, countdown, notifications, minimap, player markers, and pause action. `GameplayHUD` assembles them on a CanvasLayer.
- `PopupDialog`: confirmation and informational messages, entrance/exit motion, keyboard focus, Escape cancel.
- `ToggleSwitch`, `ProgressBar`, `IconButton`, `InputField`, and `PlayerCard` for later settings and multiplayer screens.
- `scripts/data/vehicle_catalog.gd`: three vehicle records and six paint options, separate from UI construction.
- `scripts/state/ui_state.gd`: confirmed car and paint selection persisted through `ConfigFile` at `user://race_fusion.cfg`.
- `GarageScreen`: vehicle showcase, selection cards, paint choices, animated performance, confirmation, and unsaved-change handling.

Common widgets expose exported values or methods for changing displayed data. Use their packed scenes for new screens; keep navigation connected through signals.

## Motion

- Main Menu: fade and staggered slide entry; car moves a few pixels only; garage background has restrained pointer parallax; subtle particles and floor glints drift continuously.
- Buttons: short scale/settle on hover and compression on press; cyan focus outline is visible to keyboard users.
- Stats/profile bars: fill smoothly after entry and when vehicle data changes.
- Popup: dark scrim plus scale/fade entrance; confirmation receives keyboard focus and Escape cancels.
- Garage: brief car crossfade; low-amplitude car and backdrop motion; paint swatch and selected-card feedback.
- Race Configuration: short screen fade, track preview color transition, thumbnail zoom, and summary fade. The layout prioritizes track artwork on the left and keeps the loadout and contextual controls in a right-side rail.
- Gameplay HUD: anchored edge readouts and compact corner cards reserve the center for the track. The countdown occupies the center briefly. Race notices sit below the timer. Speed and nitro interpolate, and position and lap changes flash their new value. The yellow local marker and cyan opponent diamond use different shapes and visible names.
- The race preview pairs a wet neon city circuit with a container harbor and a wooded mountain road. Top-down car sprites use the selected Garage paint. The HUD runs separately from those illustrations.
- Keep motion low amplitude and avoid moving content under a pointer during interaction.

## Layout and integration

- Reference viewport is 1920 × 1080 with a 16:9 canvas; default window is 1440 × 810 and stretch mode is `canvas_items`.
- `car_selection` routes to the Garage and `multiplayer_lobby` routes to Multiplayer Entry through `ScreenRouter`.
- `race_configuration` opens the solo track selector. The lobby keeps its current room mounted while the host edits or the guest views its settings.
- Circuit shows lap options, Sprint shows its point-to-point format, and Time Trial shows duration options. Track difficulty describes the route.
- The lobby uses larger readiness text and a light behind vehicle art to improve silhouette contrast. The light does not change the paint shader parameters. Remote simulation controls require `-- --developer-mode`.
- The lobby organizes two equally weighted card slots around a VS graphic. A yellow edge identifies the local card, and role and readiness are also written on each card. The open slot pulses subtly and includes a share-code action.
- Compact lobby actions keep the existing button styling. The race settings panel groups Ready and Start Race with the reason the host is waiting.
- The race HUD shows laps for Circuit, percentage for Sprint, and a remaining-time clock when Time Trial has a cap. Solo uses a mode readout in the position area. The activation and availability states of nitro appear as text as well as color.
- Pause freezes the solo simulation. The 1v1 overlay says the simulation continues. Return actions lead to the main menu or the same lobby respectively.
- Phase 7 pause puts live race context on the left and keyboard-focusable actions on the right. The confirmation dialog leaves the paused context intact when canceled. Multiplayer disables restart.
- Results pair a track backdrop and repainted Garage illustration with supplied timing, leaderboard, and status. A yellow Victory headline and the winning card identify the confirmed winner. DNF rows carry no fictional time gap.
- Garage supports VORTEX GT, PHANTOM RX, and INFERNO RS with the requested stats and six selectable finishes.
- A CanvasItem shader recolors saturated pixels close to each image's source paint hue; dark glass and tires plus bright lamps are preserved. Strong colored body reflections can shift slightly with selected paint.
- Profile and performance values are presentation data. No race physics, networking, backend, or AI integration is present.


## Phase 8 · Settings and FUSION AI

- `settings.tscn` uses the existing design tokens and button variants through `phase8_ui.gd`. `settings_widgets.gd` supplies reusable native sliders, toggles, audio icons, and dropdowns. The settings view composes category buttons and key-binding rows, and uses the shared PopupDialog for destructive or time-limited confirmations.
- The Graphics page provides four bounds for effects quality and particle density. Neon intensity changes the animated accent and track light layers. Background Motion stops ambient motion in the menu, garage, lobby, track selection and track particles. UI Motion affects button, popup, profile, and Phase 8 avatar, entry and bubble animations. Race telemetry movement and established screen transitions still run.
- Arabic uses the host's Arabic-capable font with shaping, right-aligned Settings text, mirrored row controls and translated Settings dialogs. Main Menu navigation labels translate. Existing race, lobby, garage, profile data, and assistant replies use English. The composer and chat bubbles support displaying Arabic input.
- `fusion_ai.tscn` composes the original animated helmet avatar (`coach_avatar.gd`), suggested question buttons, scrollable aligned message bubbles, the reusable Enter-aware composer (`coach_input.gd`), status/typing treatment, and an inline retry operation. The view owns session history and rebuilds the context each time it is opened.
- Victory uses yellow, Defeat uses rose, and neutral outcomes retain their original titles. Results use brighter vehicle stage art, larger labels, and an expanded solo telemetry panel.


## Phase 9

English and Arabic are available across the player-facing routes. Preserve LTR for room codes, direction controls, and numeric HUD data when editing Arabic copy. See `LOCALIZATION_GUIDE.md` for formatted messages, `DESIGN_SYSTEM.md` for native controls and the editable avatar animation, and `QA_PHASE_09.md` for screenshots and verified cases. Phase 9 also adds context help to Settings and resolves overlaps in the lobby and Arabic game views.
