# RACE FUSION design system

The editable Theme is `themes/race_fusion_theme.tres`. Shared state styles and colors live in `themes/race_fusion_design.gd`. Apply the Theme on the root Control so child controls inherit it. Use the common script helpers for programmatically assembled surfaces.

| Token | Value or source |
| --- | --- |
| Primary action | Neon Yellow `#F5F500` |
| Focus, selection and accent | Electric Cyan `#00E5FF` |
| Background | `#090B12` with night garage photography-inspired illustration |
| Panel surfaces | `#141923`, `#1B2230` and darker translucent overlays |
| Copy | `#F4F6FA`; muted `#9299A8` |
| Semantic colors | Success `#39E58C`, error `#FF4565`, warning `#FFB547` |

Use Rajdhani Regular for body text, SemiBold for labels, and Bold for display. Font files are `assets/fonts/Rajdhani-Regular.ttf`, `Rajdhani-SemiBold.ttf`, and `Rajdhani-Bold.ttf`. `assets/fonts/NotoSansArabic.ttf` supplies Arabic glyphs and shaping. Both families ship with SIL OFL 1.1 notices. Keep track names, car names and room codes in Latin script. Apply RTL to phrase content and Settings rows where appropriate. Keep timecodes, ratios, room codes, map orientation and left/right vehicle controls in their logical order.

Native components in `scenes/ui/components/` include primary and secondary buttons, navigation, toggle, progress bar, icon button, input field, profile, player card, readiness and dialogs. Their variants share geometry and present normal, hover, pressed, keyboard-focus, selected or disabled states where relevant. HUD controls live in `scenes/ui/hud/`; `scripts/hud/hud_theme.gd` centralizes HUD label and surface construction. Avatars and line icon marks are generated in component scripts. Add a readable label to critical state changes such as Ready, DNF or Disconnected.

Use an 8 px spacing rhythm, modest corner radii, and restrained glow. Primary buttons use high-contrast dark copy. Secondary cards and actions use dark surfaces with visible contours. Keep active controls clear of vehicle highlights in the composition. Prefer anchors, containers, and a stretched 1920 × 1080 logical canvas; the compact 4:3 test preserves the 16:9 content area. Validate both languages at reference widths before merging changes.

Tween supplies button, stats, overlay and screen motion. `resources/animations/coach_scan.tres` is the editable AnimationLibrary used by the FUSION AI avatar's AnimationPlayer. Preserve focus during transitions, honor reduced motion where supported, and keep functional countdown and telemetry legible. Music and cues are centralized by `scripts/state/game_audio.gd`. Clickable resource evidence is available in `scenes/demos/asset_workbench.tscn`.

