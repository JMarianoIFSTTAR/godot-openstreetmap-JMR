![Logo](screenshot.png)

# godot-openstreetmap

3D rendering of OpenStreetMap data in Godot 4. Fork of
`github.com/RodZill4/godot-openstreetmap`, restored to run under Godot 4.7.2.

## Object / Objectives

- Fetch OSM extracts tile by tile over the network and convert them to a custom
  binary format (`.twm`).
- Build 3D tiles procedurally: ground texture, roads, water, grass, buildings
  (with roofs generated from a straight skeleton), street objects and detail
  particles.
- Provide three demo scenes reachable from a main menu, plus a location picker.

## Structure

- `project.godot` — Godot 4.7.2 project (main scene `openstreetmap_demos/menu.tscn`;
  6 autoloads: `osm`, `geometry`, `meshes`, `game_state`, `http`, `background`).
- `addons/openstreetmap/` — the rendering engine / addon:
  - `global/` — autoload scripts: `osm.gd` (OSM XML → `.twm`), `geometry.gd`
    (polygon fixing, straight skeleton, triangulation), `meshes.gd` (ArrayMesh
    builders), `http.gd` (HTTP download queue), `game_state.gd` (save/state),
    `background.gd` (worker conversion with main-thread callbacks).
  - `scripts/` — `tile3d.gd` (per-tile fetch/load), `map.gd` (tile grid,
    ground-texture generation), `render_ground.gd`.
  - root scenes/scripts (`.gd` + `.tscn`): `buildings`, `ground`, `objects`,
    `roads_poly`, `zones_poly`, `collider`, `details`, `multi_mesh`,
    `draw_ground`, `map`, `tile3d`.
  - `materials/`, `textures/`, `objects/` (scatter textures and materials),
    and `tools/` (geometry debug scenes `polygon_clamp_test`, `skeleton_test`,
    `map2polygons`).
- `openstreetmap_demos/` — `menu.tscn` (main scene), `locations`/`cities.json`
  (location picker), `demo_interface` (FPS / back-to-menu overlay), and the
  three demos: `simple/` (map), `car/` (vehicle), `third_person/` (character).
- `docs/` — the technical documentation (see below).
- `ca-certificates.crt` — TLS bundle used for network requests; `default_env.tres`
  (sky/environment); `LICENSE` (MIT, © 2017 Rodolphe Suescun).

## State

- **Godot 4.7.2** (`config/features=PackedStringArray("4.7")`); `config/name`
  remains `godot-openstreetmap v4.1.2` to preserve the existing user-data and
  cache path.
- All scenes, meshes and materials use Godot 4 text format
  (`format=3`, `PackedByteArray` written as decimal bytes) and target Godot
  4.7.2.
- **Simple demo** runs, although documented by the author as "working although
  unstable" (default teleport to Valenciennes, lat/lon (50.3579317, 3.5234846),
  zoom 16).
- **Vehicle (car/) and third-person demos** run under Godot 4.7.2: the car
  scene renders the splatmap ground with its `VehicleBody3D` physics, and the
  third-person character loads its `AnimationLibrary` (`Die`, `Idle`, `Punch`,
  `Run`, `Walk`, `Work`) and `Skeleton3D` pose.
- The gdUnit4 headless suite passes (64/64 test cases under Godot 4.7.2).
- Notable leftovers: plain-HTTP OSM download, a disabled save system
  (`game_state.set_var` is a no-op), some invalid `ext_resource` UID hints that
  fall back to text paths, "Polygon broken" warnings from `draw_ground.gd`, and
  large binary assets in Git history (~66 MB worktree, ~50 MB `.git`).
- Git: branch `master`.

## Documentation

The `docs/` folder holds the technical documentation:
[`docs/README.md`](docs/README.md) is the index — architecture, tile and
coordinate math, the OSM → `.twm` → 3D pipeline, the binary `.twm` format,
per-tile rendering, the demos, and customization recipes.

For a user-focused installation and scene-setup guide, see
[`addons/openstreetmap/README.md`](addons/openstreetmap/README.md).

## Usage

1. Open the project with **Godot 4.7.2** and run the main scene (F5).
2. Pick a demo. The simple demo downloads OSM data on demand: an internet
   connection is required on first view of an area.
3. Tile data is cached under `user://` (`tiles3d/osm/…`, `tiles3d/twm/…`); the
   TLS bundle is shipped in `ca-certificates.crt` and must be renewed when it
   expires or if certificates change.

## License

MIT License — see `LICENSE` (upstream © 2017 Rodolphe Suescun).
