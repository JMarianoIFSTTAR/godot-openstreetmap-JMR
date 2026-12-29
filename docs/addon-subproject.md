# Addon subproject

## Role in the repository

`addons/openstreetmap/` is the primary subproject: a runtime OpenStreetMap
renderer for Godot 4 with its own [user guide](../addons/openstreetmap/README.md)
and [MIT license](../addons/openstreetmap/LICENSE). It is organized so that it
can be published separately from this repository.

`openstreetmap_demos/` is a **consumer** of that subproject. The simple, car,
and third-person scenes demonstrate integration, camera controls, and renderer
configuration; they are not part of the addon's runtime distribution.

| Path | Role | Distribution |
|---|---|---|
| `addons/openstreetmap/` | Addon code, scenes, shaders, materials, textures, guide, and license | Separate-publication candidate |
| `addons/openstreetmap/testing/` | Addon-owned gdUnit4 and Python tests, plus their runner | May be included in a source publication; may be omitted from runtime-only packages; generated logs/results are always excluded |
| `openstreetmap_demos/` | Demo consumer and integration examples | Bundled monorepo demos |
| `testing/` | Root demo, host-configuration, and tools integration suites | Monorepo development only |
| `docs/` | Architecture and technical reference | Monorepo documentation |

The addon-owned tests are therefore not the same thing as the root
`testing/` directory. See the [addon test guide](../addons/openstreetmap/testing/README.md)
and [root test guide](../testing/README.md) for their separate commands and
inventories.

## Runtime boundary

All runtime resources referenced by the addon are located below
`res://addons/openstreetmap/`. This includes the house preview, its wall and
roof materials, the ground shader textures, and the shared assets used by the
demos. There are no runtime references to `res://openstreetmap_demos/`.

The host Godot project still supplies installation configuration:

- the required autoloads documented in the [addon user guide](../addons/openstreetmap/README.md#2-add-the-host-autoloads);
- TLS trust, using either the operating system trust store or a host-provided
  certificate bundle;
- renderer materials, meshes, and item scenes assigned through `map_objects`.

These settings are host configuration, not hidden resource dependencies on the
monorepo. `game_state` remains optional for rendering alone. Addon tests need
neither the demo directory nor the monorepo's root CA certificate; the root
integration suite checks the monorepo host's TLS configuration separately.

## Install in another project

1. Copy only `addons/openstreetmap/` to `<your-project>/addons/openstreetmap/`.
2. Copy `addons/openstreetmap/examples/host-project.godot` to the host project
   root as `project.godot`, or register the autoloads shown in the addon user guide.
3. Configure TLS trust for HTTPS downloads. The supplied template uses the
   operating system trust store by default; a host-owned CA bundle can be set
   explicitly instead.
4. Run `res://addons/openstreetmap/examples/basic_map.tscn`, or instance
   `res://addons/openstreetmap/map.tscn` in your own scene and configure
   `map_objects`.

The demo directory, root-level assets, and `.godot/` cache are not required.
For development testing only, also install gdUnit4 at
`<your-project>/addons/gdUnit4/`; it is not a runtime dependency.

## Separate publication

A **source publication** may contain the complete `addons/openstreetmap/`
directory, including its `README.md`, `LICENSE`, and `testing/` sources. When
`testing/` is included, gdUnit4 remains a development dependency installed at
the host's `addons/gdUnit4/`; it is not required by the runtime addon.

A **runtime-only package** may exclude `addons/openstreetmap/testing/`
entirely. In either publication mode, always exclude generated
`addons/openstreetmap/testing/logs/`,
`addons/openstreetmap/testing/results/`, `.godot/`, editor caches, and the demo
consumer. Do not publish generated test reports as source fixtures.

The release notes must retain the host setup requirements: autoload registration,
TLS trust, and renderer configuration. Publishing the directory does not turn it
into an editor plugin; it remains a runtime scene/script addon and has no
`plugin.cfg`.

## Validation procedure

The distribution boundary is checked by:

- importing the main project and searching addon runtime files for external
  `res://` references;
- copying only the addon into a clean temporary Godot project, using the supplied
  host template, importing it, and loading its scripts, scenes, and resources
  without the demo directory;
- running `examples/basic_map.tscn` graphically with a populated tile cache and
  no network or monorepo demo directory;
- installing gdUnit4 as a development dependency in that clean host and running
  the addon gdUnit4 and Python tests there, without the monorepo demo directory
  or root CA certificate;
- running the addon and root integration suites separately in the monorepo,
  then running the combined runner as a regression check:

  ```bash
  ./addons/openstreetmap/testing/run_tests.sh
  ./testing/run_tests.sh
  python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
  python3 -m unittest discover -s testing/tests -p 'test_*.py'
  ```

  The first command is addon-only. The second runs both gdUnit4 paths; the root
  integration path can also be run on its own with the direct command in the
  [root test guide](../testing/README.md#separate-gdunit4-runs). The two Python
  discovery commands remain separate.

The addon user guide contains the installation and troubleshooting details;
[architecture.md](architecture.md) describes the resulting repository layout.
