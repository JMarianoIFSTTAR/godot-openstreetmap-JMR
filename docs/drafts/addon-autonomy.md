# Draft: make the OpenStreetMap addon self-contained

Status: **draft — analysis and proposed plan; no implementation yet**.

## Purpose

Define what is required to copy `addons/openstreetmap/` into another Godot 4
project and use it without depending on `openstreetmap_demos/`, root-level
assets, or manual project setup.

The current [user guide](../../addons/openstreetmap/README.md) documents the
manual installation. This draft records the remaining work and the decisions
that must be made before implementation.

## Current state

The core scenes are mostly independent:

- `map.tscn` and `tile3d.tscn` do not reference `openstreetmap_demos/`.
- The base renderer scenes do not reference demo resources either.
- The addon has no `plugin.cfg`; it is a runtime scene/script addon, not an
  editor plugin.

However, a clean copy is not yet fully self-contained.

### External runtime resources

Thirteen unique runtime resources outside the addon are reachable from its
resource references. They occur through these addon files:

| Addon file | External references |
|---|---|
| `house.tscn` | `car/materials/mat_house_roof.tres`, `car/materials/water1.jpg`, `third_person/house_wall.tres` |
| `materials/mat_house_wall.tres` | Six wall textures: `244.jpg`, `244_norm.jpg`, `MarekCompositeWall00003.png`, and its `_mask`, `_nm`, and `_roughness` variants |
| `materials/shader_ground_splat_nm.tres` | `car/materials/water1.jpg` |

The recursive dependencies add:

- `mat_house_roof.tres` → `third_person/tiles.png`;
- `house_wall.tres` → `third_person/house_wall.gdshader`,
  `third_person/paper_albedo.png`, and `third_person/window.png`.

These files are used by the bundled demos and/or the standalone house preview.
They are not required by the core map and tile scenes, but a complete addon
distribution must either localize them or remove/replace them.

### Project-level dependencies

Copying the folder alone does not configure a new Godot project:

- six autoloads are declared in the repository's `project.godot` (`game_state`
  is optional for rendering alone);
- the HTTPS certificate override points to root-level
  `res://ca-certificates.crt`;
- the current main scene is `res://openstreetmap_demos/menu.tscn`;
- the demos also use `default_env.tres` and the project's `jump` input action;
- several base renderer scenes need materials, meshes, or item scenes assigned
  through `map_objects`.

## Goals

A self-contained distribution should satisfy all of the following:

1. Copy only `addons/openstreetmap/` into a clean Godot project.
2. Import it without missing-resource errors.
3. Configure the required autoloads and TLS settings through an installer or a
   supplied project template.
4. Run an included example scene with configured renderers and a camera/light.
5. Preserve the existing demos and the headless test suite.
6. Allow offline loading when valid TWM cache files already exist.

## Options

| Option | Scope | Benefit | Cost |
|---|---|---|---|
| Core-only | Remove or replace external optional resources; keep manual autoload setup. | Smallest change and smallest asset footprint. | Not a one-click installation. |
| Assets + example | Localize the 13 resources and add an addon-local example scene. | The folder contains its assets and a runnable example. | Still needs autoload/TLS configuration. |
| Full installer | Assets + example + installer/plugin for autoloads and TLS. | Closest to a one-copy, one-click addon. | Largest implementation and maintenance scope. |

## Proposed implementation phases

### Phase 1 — Decide the distribution boundary

- Decide whether `house.tscn`, `mat_house_wall.tres`, and
  `shader_ground_splat_nm.tres` are supported addon features or demo-only
  resources.
- Decide whether to ship the full demos or only a minimal addon-local example.
- Decide whether `game_state` is installed by default or offered as an optional
  autoload.

### Phase 2 — Localize resources

- Copy required assets into addon-local `materials/` and `textures/` paths.
- Rewrite every affected `ext_resource` path, including recursive dependencies.
- Let Godot regenerate import metadata and UIDs; do not copy `.godot/` caches.
- Remove or replace resources that are not part of the supported distribution.
- Update the user guide so it no longer describes a known external dependency.

### Phase 3 — Add a runnable example

- Add an addon-local example scene with a camera, light, optional environment,
  and an instance of `map.tscn`.
- Configure `map_objects` with the supported renderer scenes and their required
  materials/meshes/item scenes.
- Include the root script that sets `reference_position` with
  `osm.pos2tile(lon, lat)` and calls `map.set_center(Vector2.ZERO)`.
- Include any environment or input actions needed by that example.

### Phase 4 — Automate project configuration

- Provide an installer script or editor plugin that writes the required autoload
  entries and TLS setting, or supply a documented `project.godot` template.
- Bundle a current CA certificate inside the addon, or document use of the
  operating system trust store instead of the root-level override.
- Keep the installer explicit about which settings it changes.

### Phase 5 — Validate in a clean project

- Copy only the addon into a new Godot project.
- Import and run the included example.
- Check that no runtime file contains a `res://openstreetmap_demos/` reference:

  ```sh
  grep -RIn 'res://openstreetmap_demos' addons/openstreetmap \
    --include='*.gd' --include='*.tscn' --include='*.tres' \
    --include='*.gdshader'
  ```

- Run the existing headless suite in the main repository.
- Perform a graphical smoke test of the example and verify cached offline
  loading after the first download.

## Open decisions

- Keep the house preview and demo-facing materials, or remove them from the
  standalone distribution?
- Is a manual `project.godot` setup acceptable, or is a one-click installer a
  requirement?
- Should the addon bundle a CA file or rely on the system trust store?
- Should the example include the full demo set or only a minimal map?

## Related documentation

- [Addon user guide](../../addons/openstreetmap/README.md)
- [Architecture](../architecture.md)
- [Customization](../customization.md)
- [Data pipeline](../data-pipeline.md)
