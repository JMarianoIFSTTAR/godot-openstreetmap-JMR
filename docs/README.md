# godot-openstreetmap — documentation

Technical documentation for the standalone OpenStreetMap addon subproject and
its demo consumer (Godot 4, fork of `RodZill4/godot-openstreetmap`). Everything
here is derived from the actual source code of this repository.

## Where to start

- [`addon user guide`](../addons/openstreetmap/README.md) — standalone
  installation, host autoloads, map scene setup, renderer configuration, cache,
  troubleshooting, and separate-publication contents.
- [`addon-subproject.md`](addon-subproject.md) — the addon/demo boundary,
  distribution scope, and clean-project validation procedure.
- [Addon test guide](../addons/openstreetmap/testing/README.md) — standalone
  host layout, addon gdUnit4/Python commands, and the 200 + 2 addon inventory.
- [Root test guide](../testing/README.md) — root integration and combined
  runners, both Python discovery commands, and coverage artifacts.
- [`architecture.md`](architecture.md) — subproject layout, host autoloads and
  the data flow between OSM data and the rendered tiles.
- [`demos.md`](demos.md) — the optional demo consumer: three scenes, main menu,
  location picker and on-screen interface.
- [`customization.md`](customization.md) — how to change the start location,
  add cities, adjust the map size or swap rendering scenes.

## Reference

| Document | Contents |
|---|---|
| [`tiles-and-coordinates.md`](tiles-and-coordinates.md) | Zoom, `TILE_SIZE`, lat/lon ↔ tile ↔ local conversions. |
| [`data-pipeline.md`](data-pipeline.md) | Per-tile lifecycle: HTTP download → OSM XML → `.twm` → 3D tile, cache layout, tile states, and the **OSM element coverage** (which OSM tags become Godot objects). |
| [`twm-format.md`](twm-format.md) | Binary layout of the custom `.twm` tile format. |
| [`rendering.md`](rendering.md) | How each tile is drawn: splatmap ground, roads, buildings, water/grass, street objects, colliders. |
| [`traceability.md`](traceability.md) | Feature-level specification → code → test links and remaining coverage gaps for issue #57. |
| [`gdscript-linter.md`](gdscript-linter.md) | Headless GDScript Linter snapshot: reproduction command, issue counts, and critical findings. |
| [`nix.md`](nix.md) | Nix/nixGL setup for headless tests, graphical editor and demo launches, and host Mesa/EGL notes. |

## Quick start

1. Open the project with **Godot 4** and run the main scene (F5, main scene
   `res://openstreetmap_demos/menu.tscn`).
2. Pick a demo. The first view of any area triggers an OSM download over the
   network — an internet connection is required.
3. Downloaded data is cached under `user://tiles3d/` (`osm/…`, `twm/…`) so
   later visits are offline and instant.
4. Use the **Locations** panel (bottom left) to jump to any city from
   `openstreetmap_demos/cities.json`.

## Known limitations (as of this fork)

- The OSM download now uses HTTPS (`https://api.openstreetmap.org/api/0.6/map`) and still has no custom `User-Agent`.
- Materials no longer carry invalid UID hints; they now load without fallback warnings.
- Degenerate OSM polygons still produce `Polygon broken` warnings, but these are now ignored (the warning line has been commented out).
- The `game_state` autoload (save/load to `user://savedata.bin`) now supports `set_var()` for storing variables.
