# RACE FUSION

**Group 9 · Role 1 · UI/UX Design**  
A 2D stylized street-racing interface for a local 1v1 demonstration and team integration.

## Start the project

Tested on Windows x86-64 with Godot **4.7.2.stable.official.ed1daf0bf**, using the Compatibility/OpenGL renderer. Use the [standard Godot 4.7.2 editor](https://godotengine.org/download/archive/4.7.2-stable/). The source uses GDScript; no third-party plugins or game services are required. Other operating systems were outside the final test matrix.

1. Import this folder's `project.godot` through the Godot Project Manager. Let Godot import textures, fonts, audio and translations.
2. Press **F5**. The launch scene is `res://scenes/main/main.tscn`.
3. For the packaged Windows demonstration, keep the EXE and its adjacent PCK together and open the EXE.

## Demonstrate the UI

- **Garage:** Choose one of the three fictional vehicles, preview six paints, and confirm. The saved selection appears on the Main Menu.
- **Start Racing:** Select a compatible track and mode, then confirm to open the scripted race. Use **Esc** or the Pause button; Settings can remap the key. Finish the run to view results, race again, or edit the race configuration.
- **Multiplayer:** Join `NEON01` for the local guest demo. `FULL02` demonstrates room-full feedback. For a complete hosted 1v1, run Godot with `--path . -- --developer-mode`, create a room, open **Dev Mode · Simulation**, simulate the opponent joining, mark both racers ready and press Start Race. The ready gate requires exactly two connected players. Finish to try results and rematch.
- **Settings:** Apply or cancel settings, change display mode, remap keyboard actions, or switch English and Arabic. Display changes revert unless confirmed. The current scripted race consumes the Pause binding. The other actions are available to Role 2.
- **FUSION AI:** Choose a suggested question or type a question about a car, track, or race format. Enter sends, Shift+Enter starts a new line. The coach uses local catalog replies in English or Arabic and preserves history during the open app session.
- **TileSet:** Open any `scenes/demos/*_tileset_demo.tscn` scene and press **F6**. Open `scenes/demos/asset_workbench.tscn` to see the configured terrain and custom data. See [TILESET_GUIDE.md](docs/TILESET_GUIDE.md) for editor usage.

## Team integration and limitations

The editable screens, themes, rendering assets, local audio, localization and native TileSets are the Role 1 deliverable. The race provider, 1v1 service, rematches and coach are local demonstrations. Role 2 owns gameplay simulation and final tracks, Role 3 owns network sync and authority, and Role 4 owns live assistant integration. See [SCREEN_FLOW.md](docs/SCREEN_FLOW.md), [INTEGRATION_GUIDE.md](docs/INTEGRATION_GUIDE.md), [QA_FINAL.md](docs/QA_FINAL.md), and [THIRD_PARTY_NOTICES.md](docs/THIRD_PARTY_NOTICES.md). Prior QA reports refer to historical captures kept in the working project; the submission carries current captures separately.

## Windows export

In Godot, open **Editor → Manage Export Templates** and install the standard 4.7.2 templates. Open **Project → Export**, select **Windows UI Demo**, choose **Export Project** and save as `RACE_FUSION_UI_DEMO.exe`. Ship the adjacent generated PCK and Godot notices with it. The preset targets x86-64 and preserves runtime-loaded resources. See [Godot's Windows export documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html).


## Team collaboration

See [Group 9 collaboration](docs/COLLABORATION.md) for branch ownership, the review workflow, and handoffs for gameplay, multiplayer and AI integration.
