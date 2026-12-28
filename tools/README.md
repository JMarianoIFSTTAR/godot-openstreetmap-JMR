# tools/

Diagnostics and validation scripts for the **openstreetmap addon** demo
(`openstreetmap_demos/simple`): OSM tile cache, TWM conversion, and checks of
relations (multipolygon buildings), stadiums, tramways and sports surfaces.

They were extracted from ad-hoc `/tmp` scratch scripts used while building
TWM v13 (building relations) and are kept here because they are reusable.

## Data locations

The OSM/TWM tile cache lives in the project's user data directory:

```
user://tiles3d/osm      # raw OSM downloads (per tile)
user://tiles3d/twm      # converted TWM binaries (one per tile)
```

On Linux with the default project name this is
`~/.local/share/godot/app_userdata/godot-openstreetmap v4.1.2/tiles3d`.
Every Python tool accepts the tiles directory as `--tiles <dir>` (or the
`OSM_TILES3D` environment variable) and otherwise falls back to that default.

## Godot headless invocations

The GDScript tools must run from the project root so that the `osm` and
`geometry` autoloads are available. They look the `osm` autoload up from the
tree (`root.get_node`) instead of the global identifier, which is not injected
for the main script in `-s` mode. Example command line:

```sh
godot --headless --path . -s res://tools/convert_twm.gd -- 33410 22127
```

For host-specific Mesa/EGL settings, see [Nix and nixGL](../docs/nix.md).
On a normal desktop install, plain `godot` works.

## Purge the tile cache

Close Godot before purging the cache. Preview the default action without
changing any files:

```sh
python3 tools/purge_cache.py
```

Remove the default cache after reviewing the preview:

```sh
python3 tools/purge_cache.py --yes
```

Select another cache with `--tiles <dir>` or `OSM_TILES3D`. The final path
component must be `tiles3d`; filesystem roots, home directories, non-directory
paths, and symbolic links are rejected. A missing cache is a no-op.

## Tools

| Tool | Kind | Purpose |
|------|------|---------|
| `convert_twm.gd` | GDScript | Regenerate TWM tiles from the cached OSM files with the current `osm.TWM_VERSION`. No args = every cached tile; `-- x y` = a single tile. |
| `purge_cache.py` | Python | Preview or remove the OSM/TWM tile cache. Dry-run by default; `--yes` confirms deletion. Accepts `--tiles <dir>` and `OSM_TILES3D`. |
| `lint_gdscript.sh` | Shell | Run GDScript Linter headlessly with `--clickable` by default. Requires `addons/gdscript-linter`; set `GODOT_BIN` if needed. Pass `--json`, `--html -o report.html`, or other CLI options. |
| `capture_city.gd` | GDScript | Headless-ish offscreen screenshot of the demo: instances `simple/test.tscn`, waits for tiles, snaps a bird's-eye view, saves the PNG (arg or default path). |
| `twm_inspect.py` | Python | Binary TWM reader: prints layout/section counts and, in table mode, per-tile statistics (version, buildings, roads, sports, railways, platforms, railway points, max polygon size). |
| `osm_relations.py` | Python | Scans the OSM cache for `building=*` multipolygon relations: count, outer/inner ring distribution, `building:levels`/`height` presence, examples. |
| `check_stadium.py` | Python | Locates where a building ring (way id, e.g. the Stade du Hainaut `138266077`) ends up in the TWM cache and lists the matching extruded building(s). |
| `check_tram.py` | Python | Reports where `railway=tram` ways are stored (stats over the cache + per-tile OSM↔TWM geometry match). It checks the dedicated `railways` section and legacy matches in `roads`. The converter retains source way geometry when any node is inside a tile, including points beyond its bounds. |

Fast facts used by the validators (keep in sync with the addon):

- Tile size at z16: `TILE_LOCAL = 256 * 156412 / 2**16 ≈ 610.98` (metres).
- TWM header: `u16 id=7938, u8 version`; sections: buildings
  (`u8 height, u16 n, n×(f32,f32)`), grasslands, water, parkings, then sports
  (`u8 surface, ...`), roads (`u8 lanes, u8 parking_aisle, u8 road_type, ...`),
  railways (`u8 railway_class, u16 n, n×(f32,f32)`), platforms
  (`u16 n, n×(f32,f32)` polygons), railway infrastructure point lists
  (stations, halts, tram stops, catenary masts), then 7 general
  point-cloud lists
  (trees, rocks, post boxes, fountains, bus stops, street lamps, benches).
