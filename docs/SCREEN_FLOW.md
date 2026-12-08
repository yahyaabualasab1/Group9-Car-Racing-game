# Screen flow

The main scene is `scenes/main/main.tscn`. `scripts/screens/screen_router.gd` owns screen changes and retains the active local room when running or configuring a race.

```mermaid
flowchart LR
    Menu[Main Menu] --> Garage[Garage and paint]
    Garage -->|Confirm or discard edits| Menu
    Menu -->|Start Racing| Solo[Solo race configuration]
    Solo -->|Confirm| SoloHUD[Single-player HUD]
    Solo -->|Back| Menu
    SoloHUD --> SoloPause[Pause freezes the solo demo]
    SoloPause -->|Resume| SoloHUD
    SoloPause -->|Confirm restart| SoloHUD
    SoloPause -->|Leave race| Solo
    SoloPause -->|Return| Menu
    SoloHUD -->|Complete or time expires| SoloResults[Solo results]
    SoloResults -->|Race again| SoloHUD
    SoloResults -->|Change race settings| Solo
    SoloResults -->|Return| Menu
    Menu --> Entry[Multiplayer entry]
    Entry -->|Create or join| Lobby[Local 1v1 lobby]
    Entry -->|Back| Menu
    Lobby -->|Host edits or guest views| Config[Room race configuration]
    Config -->|Apply or return| Lobby
    Lobby -->|Two ready racers and host starts| MultiHUD[1v1 HUD]
    MultiHUD --> MultiPause[Race menu with demo still running]
    MultiPause -->|Resume| MultiHUD
    MultiPause -->|Leave race| Lobby
    MultiPause -->|Return| Menu
    MultiHUD -->|Finish or disconnect| MultiResults[1v1 results]
    MultiPause -->|Race finishes| MultiResults
    MultiResults -->|Back to lobby| Lobby
    MultiResults -->|Both accept rematch| MultiHUD
    MultiResults -->|Decline or cancel| MultiResults
    MultiResults -->|Return and leave room| Menu
    Menu <--> Settings[Settings]
    SoloPause <--> Settings
    MultiPause <--> Settings
    Settings -->|1v1 finishes| MultiResults
    Menu <--> AI[FUSION AI local chat]
    Lobby -->|Leave room| Entry
    Menu -->|Confirm Exit| Quit[Quit]
```

The current match context dictates whether an overlay freezes demo telemetry. Settings changes use a separate draft with Apply, Cancel and an automatic display rollback. Returning from the FUSION AI screen keeps chat history for the current application session. Garage and solo race selection persist in `user://race_fusion.cfg`; app preferences persist in `user://settings.cfg`.

