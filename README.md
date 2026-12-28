![Logo](screenshot.png)

# godot-openstreetmap

3D rendering of OpenStreetMap data in Godot 4. Fork of
`github.com/RodZill4/godot-openstreetmap`, restored to run under Godot 4.7.2.

## Language

English is the project's default language unless explicitly stated otherwise.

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
    `roads_poly`, `railways_poly`, `platforms_poly`, `catenary_masts`, `zones_poly`, `collider`,
    `details`, `multi_mesh`, `draw_ground`, `map`, `tile3d`.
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
- The gdUnit4 headless suite passes (212/212 test cases under Godot 4.7.2).
- Save changes remain in memory until `game_state.write()` is called. Other
  notable leftovers: some invalid `ext_resource` UID hints that fall back to text
  paths, "Polygon broken" warnings from `draw_ground.gd`, and large binary assets
  in Git history (~66 MB worktree, ~50 MB `.git`).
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
3. Tile data is cached under `user://tiles3d/`; see
   [Tile cache and TLS certificates](#tile-cache-and-tls-certificates).

Transient tile-download failures are retried up to three attempts. A terminal
failure shows an **Error** indicator and a map notification; valid cached OSM or
TWM data is used when available.

### Tile cache and TLS certificates

The addon uses the following paths:

| Path | Contents |
|---|---|
| `user://tiles3d/osm/` | Raw OpenStreetMap XML files (`.osm`). |
| `user://tiles3d/twm/` | Converted binary tile data (`.twm`). |
| `user://http_download` | Temporary buffer used while a download is active. |

A valid cached TWM file can be loaded without network access. To force a fresh
download, close the project and run `python3 tools/purge_cache.py --yes` from
the repository root. Run the same command without `--yes` to preview the
deletion. Clearing the cache is also useful after changing the zoom or TWM
format version.

The project uses HTTPS and sets `network/tls/certificate_bundle_override` to
`res://ca-certificates.crt`. To renew the certificate bundle:

1. From the project root, download a current PEM bundle from a trusted source.
   For example, use the Mozilla bundle distributed by curl:
   ```bash
   curl --fail --location https://curl.se/ca/cacert.pem --output ca-certificates.crt.new
   ```
2. Validate the downloaded file and inspect its certificates before replacing
   the active bundle:
   ```bash
   openssl crl2pkcs7 -nocrl -certfile ca-certificates.crt.new |
     openssl pkcs7 -print_certs -noout
   ```
3. Replace `ca-certificates.crt` at the project root, keeping the same filename:
   ```bash
   mv ca-certificates.crt.new ca-certificates.crt
   ```
   Alternatively, keep the new filename and update
   `network/tls/certificate_bundle_override` to point to it.
4. Restart Godot and test an uncached HTTPS download. If errors remain, check
   the bundle path and that it contains current root certificates.

Clearing the tile cache is not required to renew the certificate bundle.

## License

MIT License — see `LICENSE` (upstream © 2017 Rodolphe Suescun).
