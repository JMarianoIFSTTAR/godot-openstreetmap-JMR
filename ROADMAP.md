# ROADMAP

Evolution outlook for the JMR fork of godot-openstreetmap (Godot 4.2).

## 1. Product status and scope

- R1 — Consolidate the demo set so every entry in the main menu runs: fix or
  drop the vehicle (`car/`) and third-person demos. Justification: `menu.tscn`
  currently exposes two demos known to be broken, which misleads users and
  reviewers.
- R2 — Pin the supported environment (Godot 4.2.x, editor and headless) and
  document a reproducible acceptance pass (open project → menu → simple demo →
  tile fetch) in the README. Justification: no run procedure is recorded and
  the version string still reads `v4.1.2`.

## 2. Godot 4 modernization

- R3 — Finish migrating the remaining Godot 3-era APIs (`object.instance()`,
  `PoolVector2Array`, `Geometry.triangulate_polygon`) across the addon and the
  demos. Justification: the 4.2.2 recovery pass was partial; leftover APIs keep
  failing at runtime and force statements to be patched ad hoc.
- R4 — Unify the material/shader pipeline around external `.gdshader` resources
  (one ground shader, one split shader, coherent per-demo building materials).
  Justification: three ground shader variants and an inline shader in a `.tres`
  currently coexist with only one actually referenced; a single source of truth
  prevents drift and doubles as a validation of the shader restoration.

## 3. Data pipeline and network robustness

- R5 — Serve OSM data over HTTPS and comply with the public-tile usage policy
  (user agent, caching, rate limiting, retries with backoff). Justification:
  `tile3d.gd` downloads over plain HTTP from `api.openstreetmap.org`, a
  security and usage-policy risk.
- R6 — Make the HTTP queue and the tile cache failure-safe (empty-queue guard,
  retry/cancel semantics, corrupt-cache recovery, configurable cache directory
  instead of implicit `user://` paths). Justification: the completion callback
  dereferences `queue.front()` unconditionally and the tile layout is fixed and
  undocumented.

## 4. Testing and quality infrastructure

- R7 — Keep the `testing/` gdUnit4 suite (geometry and OSM helper tests) green
  under the pinned Godot 4.2.x and extend its coverage to the full pipeline:
  OSM parse → `.twm`, straight skeleton and roof meshing, HTTP queue.
  Justification: the headless scaffold now runs green (validated with the
  nixpkgs `godot` package, which tracks 4.7.x, since no 4.2 build ships there)
  but coverage still stops at pure helpers and the target 4.2.x is not yet
  re-validated end to end.
- R8 — Wire a CI pipeline (Godot 4.2 headless: import, test suite, simple-demo
  boot) to run on every push and PR. Justification: regressions (such as the
  broken vehicle demo state) are currently only caught by manual runs.
- R9 — Enforce specification ↔ code ↔ test traceability on the core modules.
  Justification: no module links its implementation to a documented behavior or
  to a validating test, which breaks the audit invariant that the mapping must
  be re-checkable by running the test engine.

## 5. Repository hygiene

- R10 — Move large binary assets (19 MB `.blend`, multi-MB `.png`/`.tscn`) to
  Git LFS or prune them, and rewrite history if the trail must shrink.
  Justification: tracked files weigh about 66 MB and the history about 50 MB,
  which slows cloning and review.
- R11 — Close the `.gitignore` and documentation gaps: `.godot/`, `*.tmp`, the
  `user://` tile cache, tile naming, and the `ca-certificates.crt` renewal
  procedure. Justification: editor caches, temporary files and binary data can
  be committed accidentally and the data layout is currently unexplained.

## 6. Feature outlook

- R12 — Add terrain elevation (SRTM or similar heightmaps) to the ground
  pipeline. Justification: flat ground tiles limit the realism of the OSM
  rendering.
- R13 — Drive object placement (trees, street lamps, traffic lights, details)
  from OSM tags through a configurable mapping. Justification: several object
  scenes exist in `addons/openstreetmap/objects/` but are orphaned and never
  wired to tags.
- R14 — Turn the `tools/` geometry scenes into first-class developer utilities
  (script-driven polygon/skeleton checks) and integrate them with the test
  suite. Justification: they are useful geometry debuggers but are not
  reproducible or automatically verifiable.
