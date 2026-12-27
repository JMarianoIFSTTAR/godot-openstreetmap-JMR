# ROADMAP

Evolution outlook for the JMR fork of godot-openstreetmap (Godot 4.2).

## 1. Product status and scope

- R2 — Pin the supported environment (Godot 4.2.x, editor and headless) in a
  documented version matrix and record the acceptance pass results there.
  Justification: validation runs currently rely on the nixpkgs Godot 4.7.2 and
  the version string still reads `v4.1.2`.

## 2. Godot 4 modernization

- R4 — Unify the material/shader pipeline around external `.gdshader` resources
  (one ground shader, one split shader, coherent per-demo building materials).
  Justification: shader code remains inline in `house.tscn`,
  `materials/shader_ground_splat_nm.tres` and `simple/objects/grass.tres`; a
  single source of truth prevents drift.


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
  Justification: the suite passes (27/27) on the nixpkgs Godot 4.7.2 but
  coverage still stops at pure helpers and the target 4.2.x is not yet
  confirmed.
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
- R11 — Close the remaining documentation gaps: the `ca-certificates.crt`
  renewal procedure and a concise README pointer to the tile-cache layout.
  Justification: the certificate bundle and `user://tiles3d/` cache are
  operational requirements that are only partially documented.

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
