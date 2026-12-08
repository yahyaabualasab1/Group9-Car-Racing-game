# Group 9 collaboration

Import the root project.godot in Godot 4.7.2, let Godot import the assets, and press F5. The Main Menu is the default scene. The repository includes the editable UI and local mock providers. Build output and generated captures belong outside commits.

## Branches and integration

- **main** is the shared review and integration branch.
- **Feature/UI-UX-Designer** is for Role 1 UI changes and shared design assets.
- **Role 2** starts from a new gameplay branch. Start with the HUD state model, InputMap, TileSet metadata and the settings/result payloads. Keep telemetry and race rules in the gameplay provider.
- **Role 3** starts from a new multiplayer branch. Replace the local room adapter through its documented snapshot interface. Keep authority, validation and synchronization in the networking layer.
- **Role 4** starts from a new AI integration branch. Replace the mock coach through the asynchronous provider interface. Preserve request IDs, timeouts, retries, cancellation and the language context. Store API credentials on the backend.

Read [the integration guide](INTEGRATION_GUIDE.md) for scene paths, adapter contracts and handoff examples. Review [the screen flow](SCREEN_FLOW.md), [the design system](DESIGN_SYSTEM.md), [the TileSet guide](TILESET_GUIDE.md) and [third-party notices](THIRD_PARTY_NOTICES.md) before changing shared contracts or assets.

## Suggested review workflow

Pull the latest main, then switch to the existing UI branch or create a branch for your role, and open a pull request with the scenarios you checked. Discuss changes to shared scenes, signals or payloads in the pull request before merging. Keep the Godot .uid sidecars and asset import settings when moving or adding resources. Commit localized source copy and its referenced translation resource together. Keep credentials, editor caches, binaries and QA captures out of Git.
