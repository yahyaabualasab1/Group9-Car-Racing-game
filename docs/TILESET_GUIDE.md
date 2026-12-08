# RACE FUSION TileSet handover

The four TileSets use square 64 × 64 px cells at 1× and a 512 × 384 RGBA atlas. Source ID is 0 with eight columns and six rows. Pixel (0,0) is top-left. In an atlas cell reference, X goes right and Y goes down. All six demonstration layers use Nearest filtering and share a cell origin. Road width on an open edge is roughly 44 px, with a visible shoulder and edge trim. Scale the whole map uniformly if gameplay chooses a larger world footprint.

| TileSet resource in `resources/tilesets/` | Terrain set 0, Match Sides | Placeable tiles |
| --- | --- | ---: |
| `racing_road_tileset.tres` | 0 Asphalt, 1 Shoulder | 41 |
| `neon_district_tileset.tres` | 0 Sidewalk, 1 Grass | 42 |
| `port_after_dark_tileset.tres` | 0 Industrial ground, 1 Harbor surface | 42 |
| `midnight_ridge_tileset.tres` | 0 Mountain ground, 1 Grass | 42 |

Atlas indices 0–15 are terrain 0 and 16–31 are terrain 1. For each group, the low four bits of the index encode north 1, east 2, south 4 and west 8. Straight horizontal is mask 10, vertical 5, an east-to-south turn 6, and the intersection 15. All masks have explicit peering data. A connected side uses that tile's terrain. The other sides use empty terrain. Compatible shoulder, sidewalk and ground treatments are provided on separate layers or as baked transitions within each terrain. There are no authored direct Asphalt-to-Sidewalk mixed peering masks. Use the Road layer above theme ground, and paint Shoulder on its own layer or place approved transitions manually.

Road indices 32–40 are horizontal and vertical dashes, start, finish, barrier, guardrail, curb, neon trim and warning strip. Theme indices 32–39 contain theme decorations. Their order is recorded in `tools/build_phase9_tiles.py`. Indices 40 and 41 are solid ground fills. Theme decorations and route markings have transparent margins so they can be placed independently. All three demos share a test route so the same connections can be compared across materials.

| Custom data field | Godot type | Example |
| --- | --- | --- |
| `surface_type` | String | `asphalt`, `shoulder`, `harbor_surface`, `guardrail` |
| `is_drivable` | bool | True for Asphalt and Shoulder |
| `traction_multiplier` | float | Asphalt 1.0, shoulder 0.84 |
| `speed_multiplier` | float | Asphalt 1.0, shoulder 0.88 |
| `is_hazard` | bool | True on harbor terrain and cliff decorations |
| `is_track_boundary` | bool | True on barriers and guardrails |

These are proposed integration values. Gameplay owns physics, route generation and collision. Agree on world scale, road width, semantics of markers, and which layers feed the gameplay grid before wiring vehicle behavior.

```gdscript
var cell := road.local_to_map(road.to_local(world_position))
var data := road.get_cell_tile_data(cell)
if data:
	var surface: String = data.get_custom_data("surface_type")
	var drivable: bool = data.get_custom_data("is_drivable")
```

Open a scene in `scenes/demos/` and press F6 to view it. Left-click paints Asphalt, right-click erases preview cells, and hovering reads cell metadata. Changes made while previewing are temporary. To author a route, select a TileMapLayer in the editor and use its Terrains tab. Ground, Road, Markings, Environment, Lighting and Boundaries are saved as editable nodes. Open `asset_workbench.tscn` to inspect a tile's actual layer values using the atlas selector. Review the original PNG generators before regenerating; the saved scenes and .tres resources work without Python.

