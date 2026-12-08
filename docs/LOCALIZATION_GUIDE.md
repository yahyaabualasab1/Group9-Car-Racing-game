# English and Arabic UI

`assets/localization/ui.csv` is the Arabic source catalog. English text is also the default translation key. Godot imports `ui.ar.translation` and `project.godot` registers it. Edit the CSV, allow the editor to reimport it, then select Language in Settings and Apply. `GameSettings` sets the locale from `user://settings.cfg` on subsequent launches.

Keep visible copy on native Label, Button or text controls, which use Godot's automatic localization. For composed messages translate the complete template with `tr()` before interpolation, then translate any nested status values. Preserve placeholders, whitespace in prefix/suffix keys, and literal newlines. HUD font rendering uses Rajdhani with bundled Noto Sans Arabic fallback. Real HUD position, lap readings and timings preserve LTR numerical order. Scene layout places cars, left/right arrows and meters in stable positions, while Settings fields and dialog copy use Arabic-specific text direction where appropriate.

Coverage includes navigation, Garage, room entry and lobby, track and mode selection, HUD and pause, results and rematch, Settings, confirmations, and the FUSION AI composer and reply states. Fictional names, player handles, room codes, and the branded RACE FUSION / FUSION AI wordmarks remain in Latin characters. Developer tools and the technical TileSet workbench use English.

FUSION AI sends the selected language as `context.language`. The local provider recognizes common English and Arabic racing terms and answers in the selected language, using the same vehicle and track catalogs. Existing messages retain their original language on preference changes. A future provider must honor this field and preserve vehicle names and room codes.

