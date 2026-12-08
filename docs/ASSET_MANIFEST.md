# RACE FUSION asset manifest

| Resource | Category and source | Dimensions or format | Use and status |
| --- | --- | --- | --- |
| `backgrounds/neon_garage.png` | Text-only ImageGen, byte-for-byte provenance match | 1672 × 941 RGB | Approved cinematic menu/garage backdrop. Included. |
| `cars/final/vortex_gt.png`, `cars/final/phantom_rx.png`, `cars/final/inferno_rs.png` | Phase 10 text-only ImageGen cutouts | Each 1774 × 887 RGBA | Active Main Menu, Garage, thumbnails, lobby and results art. Included. |
| `cars/vortex_gt.svg` | Existing project legacy vehicle illustration | SVG | Temporary early placeholder retained locally and excluded from the submission. |
| `race_cars/vortex_gt.png`, `race_cars/phantom_rx.png`, `race_cars/inferno_rs.png` | Text-only ImageGen, byte-for-byte provenance match | Each 1254 × 1254 RGBA | Included demonstration sprites. The preview crops alpha bounds and scales to roughly 93 logical px tall. Agree final gameplay proportions and orientation with Role 2. |
| `tracks/neon_district.png`, `tracks/port_after_dark.png`, `tracks/midnight_ridge.png` | Text-only ImageGen, byte-for-byte provenance match | Each 1672 × 941 RGB | Included cinematic previews and thumbnails. |
| Route previews, minimap, and preview environment | Project GDScript drawing and conceptual catalog points | Godot vectors and paths | Demonstration only, pending real track geometry. |
| `tilesets/racing_road/atlas.png`, `tilesets/neon_district/atlas.png`, `tilesets/port_after_dark/atlas.png`, `tilesets/midnight_ridge/atlas.png` | Original Phase 9 procedural raster art | Each 512 × 384 RGBA | Final phase source textures for the editable 64 px TileSets. |
| Helmet avatars, UI accents and icons | Original project drawing scripts and native controls | Godot shapes and text | Reusable visual components. Some native controls and HUD marks reuse Godot or font glyphs. |
| `fonts/Rajdhani-Regular.ttf`, `Rajdhani-SemiBold.ttf`, `Rajdhani-Bold.ttf` | Rajdhani | TTF | Licensed Latin font. SIL OFL 1.1 text is bundled. |
| `fonts/NotoSansArabic.ttf` | Noto Project Authors, distributed by Google Fonts | Variable TTF | Licensed UI Arabic fallback. See `fonts/OFL-NotoSansArabic.txt`. |
| `audio/music/night_grid.wav`, `redline.wav`, `afterglow.wav` | Original Phase 9 synthesis | Stereo PCM 16-bit, 22,050 Hz | Menu, race and results loops. |
| `audio/sfx/hover.wav`, `press.wav`, `navigation.wav`, `confirm.wav`, `open.wav`, `close.wav` | Original Phase 9 synthesis | Mono PCM 16-bit, 22,050 Hz | Navigation, selection and dialog feedback. |
| `audio/sfx/error.wav`, `success.wav`, `vehicle.wav`, `paint.wav`, `copy.wav`, `join.wav`, `ready.wav` | Original Phase 9 synthesis | Mono PCM 16-bit, 22,050 Hz | App, Garage and lobby cues. |
| `audio/sfx/countdown.wav`, `notification.wav`, `finish.wav`, `victory.wav`, `defeat.wav`, `message.wav` | Original Phase 9 synthesis | Mono PCM 16-bit, 22,050 Hz | Demo race and chat feedback. |

Paths in the table are relative to `assets/` unless named as scripts. The working project retains earlier key art at `assets/cars/vortex_gt_premium.png`, `assets/cars/phantom_rx.png`, and `assets/cars/inferno_rs.png`. They are excluded from the portable project and the Windows preset. For evidence and terms, see [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Replacement workflow

1. Record the creator, source URL, and actual license before replacing an asset. Keep a copy of any license or written permission.
2. Place final art next to the version it replaces until both languages, Garage recolor, thumbnails and Results have been tested. Keep alpha for car art and overlays.
3. Update the vehicle or track catalog and review both full-size and thumbnail use. Check dark paints and an Arabic locale against the final composition.
4. Ship the documented resource and archive old placeholders once the team approves the replacement. The current project retains the early Vortex SVG for reference.

