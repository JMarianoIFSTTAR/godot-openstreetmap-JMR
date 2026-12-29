![Logo](screenshot.png)

# godot-openstreetmap

The main objective of this project is the development of the
`godot-openstreetmap` addon for Godot 4. Demonstration scenes accompany this
development by showing how the addon is used and integrated.

The addon renders OpenStreetMap data in 3D. This fork of
`github.com/RodZill4/godot-openstreetmap` is restored to run under Godot 4.8.

## Language

English is the project's default language unless explicitly stated otherwise.

## Object / Objectives

- Fetch OSM extracts tile by tile over the network and convert them to a custom
  binary format (`.twm`).
- Build 3D tiles procedurally: ground texture, roads, water, grass, buildings
  (with roofs generated from a straight skeleton), street objects and detail
  particles.
- Accompany addon development with three demo scenes reachable from a main menu,
  plus a location picker.

## Subproject organization

| Path | Role | Publication |
|---|---|---|
| `addons/openstreetmap/` | Primary addon subproject, with its own guide, license, code, and runtime assets | Separate-publication candidate |
| `addons/openstreetmap/testing/` | Addon-owned gdUnit4 and Python tests | Optional in source publications; excludable from runtime-only packages; generated logs/results always excluded |
| `openstreetmap_demos/` | Demo consumer showing how to integrate and use the addon | Bundled monorepo demos |
| `testing/` | Root demo, host-configuration, and tools integration tests | Monorepo development |
| `docs/` | Technical documentation | Monorepo |

The addon's runtime resources are contained in its own directory. The demos
consume those resources and are not required by the core map scenes. Addon
tests and monorepo integration tests are separate: see the
[addon test guide](addons/openstreetmap/testing/README.md), the
[root test guide](testing/README.md), and the
[subproject guide](docs/addon-subproject.md) for the distribution boundary.
See the [addon user guide](addons/openstreetmap/README.md) for installation.

## Structure

- `project.godot` — Godot 4.8 project (main scene `openstreetmap_demos/menu.tscn`;
  6 autoloads: `osm`, `geometry`, `meshes`, `game_state`, `http`, `background`).
- `addons/openstreetmap/` — **the autonomous addon subproject** (own README and
  LICENSE; separate-publication candidate):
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
  - `testing/` — addon-owned gdUnit4 and Python tests, with
    [`testing/README.md`](addons/openstreetmap/testing/README.md) and
    [`testing/TESTS.md`](addons/openstreetmap/testing/TESTS.md).
- `openstreetmap_demos/` — **demo consumer**: `menu.tscn` (main scene),
  `locations`/`cities.json` (location picker), `demo_interface` (FPS /
  back-to-menu overlay), and the three demos: `simple/` (map), `car/` (vehicle),
  `third_person/` (character).
- `docs/` — monorepo technical documentation, including the
  [subproject guide](docs/addon-subproject.md).
- `testing/` — root demo/host/tools integration gdUnit4 and Python tests, plus
  `testing/smoke/` SceneTree checks; [`testing/README.md`](testing/README.md)
  documents the separate and combined runners. The root runner defaults `GODOT_BIN` to `/snap/bin/godot-4`, which
  CI can override.
- `ca-certificates.crt` — TLS bundle used for network requests; `default_env.tres`
  (sky/environment); `LICENSE` (MIT, © 2017 Rodolphe Suescun).

## State

- **Godot 4.8** (`config/features=PackedStringArray("4.8")`); `config/name`
  remains `godot-openstreetmap v4.1.2` to preserve the existing user-data and
  cache path.
- All scenes, meshes and materials use Godot 4 text format
  (`format=3`, `PackedByteArray` written as decimal bytes) and target Godot
  4.8.
- **Simple demo** runs, although documented by the author as "working although
  unstable" (default teleport to Valenciennes, lat/lon (50.3579317, 3.5234846),
  zoom 16).
- **Vehicle (car/) and third-person demos** run under Godot 4.8: the car
  scene renders the splatmap ground with its `VehicleBody3D` physics, and the
  third-person character loads its `AnimationLibrary` (`Die`, `Idle`, `Punch`,
  `Run`, `Walk`, `Work`) and `Skeleton3D` pose.
- **Current functional verification:** separate runs with `/snap/bin/godot-4`
  version `4.8.stable.mono.official.6b1d9928d` passed addon **207/207 gdUnit4
  cases in 31 suites** plus **2/2 Python cases**, and root integration
  **28/28 gdUnit4 cases in 4 suites** plus **8/8 Python cases**. The combined
  total is **235 gdUnit4 cases across 35 suites** and **10 Python cases**.
  The separate `testing/smoke/demo_switch_smoke.gd` SceneTree check also passed
  with `failures=0`. These are functional test results for the Godot 4.8
  target, not new coverage measurements. Coverage CI separately uses
  `gdcov-4.8-rc1` until a stable 4.8
  runner is published.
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

For standalone installation and scene setup, see the
[`addon user guide`](addons/openstreetmap/README.md). For the subproject boundary,
separate-publication scope, and validation procedure, see
[`docs/addon-subproject.md`](docs/addon-subproject.md).

## Usage

1. Open the project with **Godot 4.8** and run the main scene (F5).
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

MIT License — see `LICENSE` (upstream © 2017 Rodolphe Suescun). The addon
subproject also includes its own [`LICENSE`](addons/openstreetmap/LICENSE) for
separate distribution.
