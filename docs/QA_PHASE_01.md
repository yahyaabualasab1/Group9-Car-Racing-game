# Phase 03 Garage QA

## Environment

- Godot 4.7.2 stable.
- Main scene: `scenes/main/main.tscn`; Garage scene: `scenes/main/garage.tscn`.
- Tested at 1280 × 720, 1440 × 810, and 1920 × 1080.

## Results

- Main Menu and Garage load in Godot without GDScript errors.
- Actual rendered Garage screenshots captured and reviewed at all three target sizes. Car, title, profile, vehicle cards, paint panel, and stats fit without clipping or overlap.
- Interactive Main Menu → Garage navigation and selecting PHANTOM RX were visually checked in the Godot game window.
- QA capture scene verified all three vehicle illustrations, names, and statistics update together.
- All six paint options update the vehicle shader parameters. Arctic White was rendered and visually reviewed; the smoked windows stay dark.
- Back with unsaved edits opens the confirmation dialog; discard restores the saved selection.
- Confirm commits the pending vehicle and paint and emits the return-to-menu signal.
- ConfigFile round-trip verified for vehicle and color IDs. Main Menu refresh verified for selected art, name, paint, and stats.
- QA output: `scripts/qa/garage_qa_capture.gd`; it restores the prior saved loadout after running.

## Screenshots

- [Garage — 1280 × 720](../qa_screens/garage_phantom_white_1280x720.png)
- [Garage — 1440 × 810](../qa_screens/garage_phantom_white_1440x810.png)
- [Garage — 1920 × 1080](../qa_screens/garage_phantom_white_1920x1080.png)
- Existing Main Menu captures remain in `qa_screens/main_menu_*.png`.

## Scope and known boundaries

- Stop here for Garage review; Multiplayer Lobby, racing mechanics, and AI calls are not implemented.
- Profile data and vehicle specs are presentation data.
- The paint shader targets saturated pixels near each vehicle's source body hue. It preserves dark glass and bright lamps; strong colored body reflections can shift slightly with paint.
- Vehicle illustrations are original raster art, not animated 3D or layered vehicle parts. Interface and interaction remain native editable Godot nodes.
