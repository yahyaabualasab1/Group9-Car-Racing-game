# Getting Started

## Install the tools

Install the [standard Godot 4.7.2 editor](https://godotengine.org/download/archive/4.7.2-stable/). The verified Windows build is `4.7.2.stable.official.ed1daf0bf`; the project uses GDScript and the Compatibility renderer. Install [Git](https://git-scm.com/downloads) for team development. The local demo needs no additional plugins, services or API credentials.

## Get the project

~~~bash
git clone https://github.com/yahyaabualasab1/Group9-Car-Racing-game.git race-fusion
cd race-fusion
~~~

Alternatively, choose **Code → Download ZIP** on GitHub and extract it. The folder you import must contain `project.godot`, `assets/` and `scenes/`. The current repository is public. If it becomes private, accept the collaborator invitation before cloning.

## Import and run

1. Start the Godot Project Manager and click **Import**.
2. Select [project.godot](../project.godot) at the root of the downloaded project.
3. Open the project and wait for Godot to finish importing the assets.
4. Press **F5** to open the [Main Menu](../scenes/main/main.tscn). Press **F8** to stop the editor-run game.
5. For an individual scene, open the `.tscn` file in Godot and press **F6**.

If imports are incomplete, check that you extracted the entire archive, then reopen it in the tested Godot version and let asset import finish.

## Try the main flows

| Flow | What to do |
| --- | --- |
| Garage | Select a car and paint finish, then confirm. Check that the Main Menu shows both choices. |
| Solo demo | Choose **Start Racing**, select a supported track and mode, then confirm. Use **Esc** or the Pause button; a remapped Pause key may differ. |
| Results | Let the demo finish and try its return, replay or rematch actions. |
| Settings | Change a preference and select **Apply**. Confirm display changes before they revert. Switch languages in the Language panel. |
| FUSION AI | Pick a suggestion or type your own question. **Enter** sends and **Shift+Enter** inserts a new line. Replies come from the local catalog mock. |

### Simulate a full 1v1 match

From the directory containing `project.godot`:

~~~bash
godot --path . -- --developer-mode
~~~

If the executable is outside your PATH, use its full path with the same arguments. In PowerShell, prefix a quoted executable path with `&`.

1. Open **Multiplayer** and choose **Create Room**.
2. In the lobby, open **Dev Mode · Simulation** and click **Simulate Join**.
3. Click **Ready Up** and then **Remote Ready**.
4. Select **Start Race** once both drivers are ready.

`NEON01` opens a guest demo room. `FULL02` exercises room-full feedback. Both are fixtures for the local mock service.

### Review the TileSets

Open a themed [demo scene](../scenes/demos) and press **F6**. The [Asset Workbench](../scenes/demos/asset_workbench.tscn) shows atlas cells and metadata. See the [TileSet Guide](TILESET_GUIDE.md) for controls and integration details.

## Start contributing

Use the [Collaboration Guide](COLLABORATION.md) for branch ownership and pull requests, the [Integration Guide](INTEGRATION_GUIDE.md) for gameplay, lobby and AI contracts, and the [Final QA report](QA_FINAL.md) for verified configurations and test limits.
