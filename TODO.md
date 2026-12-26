# TODO

Corrective actions remaining on the JMR fork of godot-openstreetmap (Godot 4.2).
Stable numbering: identifiers are kept on edit and new items take the next free
number.

## P1 — Runtime correctness

- T1. Replace the Godot 3 `object.instance()` calls with `instantiate()` in
  `addons/openstreetmap/global/factory.gd` and `addons/openstreetmap/buildings.gd`.
- T2. Guard `_on_HTTPRequest_completed` against an empty queue in
  `addons/openstreetmap/global/http.gd` (it dereferences `queue.front()`
  unconditionally).
- T3. Point `openstreetmap_demos/car/materials/mat_building_wall.tres` at the
  existing `mat_building_wall.gdshader` (the `.shader` path it references no
  longer exists).
- T4. Port `addons/openstreetmap/scripts/render_ground.gd` to Godot 4
  (`Geometry.triangulate_polygon` → `Geometry2D.triangulate_polygon`,
  `PoolVector2Array` → `PackedVector2Array`).
- T5. Switch the tile download URL in `addons/openstreetmap/scripts/tile3d.gd`
  from `http://api.openstreetmap.org/api/0.6/map` to an HTTPS endpoint.
- T6. Fix or remove the disabled save/`set_var` system in
  `addons/openstreetmap/global/game_state.gd` (the setter is a no-op flagged
  "THIS BREAKS THE GAME", while `openstreetmap_demos/simple/camera.gd` still
  writes through it).

## P2 — Broken assets and cleanup

- T7. Delete the tracked temporary file `addons/openstreetmap/materials/groD8F4.tmp`.
- T8. Remove the orphan foliage scenes (`tree1.tscn`, `tree2.tscn`, `fern.tscn`,
  `pine_tree.tscn`) in `addons/openstreetmap/objects/` or commit the missing
  textures of the `objects/foliage/` directory they reference.
- T9. Remove or repair `openstreetmap_demos/car/objects/foliage/scene.tscn`,
  which references the absent, gitignored `scene.dae`.
- T10. Remove the unreferenced scenes and assets (`objects/zombie`,
  `objects/street_lamp`, `objects/traffic_light`, `objects/door`, the duplicate
  `materials/ground.shader`).
- T11. Add `.godot/` and `*.tmp` to `.gitignore` so editor cache and temporary
  files stay out of the repository.
- T12. Align the version string in `project.godot` (`config/name` reads
  "v4.1.2") with the declared Godot 4.2 feature set.
- T17. Restore or delete `openstreetmap_demos/simple/objects/tri6.mtl`, which
  `tri6.obj` references but is missing (surfaced by the editor import pass).
- T16. Pin a Godot 4.2.x binary and confirm the `testing` gdUnit4 suite passes
  on the target version (the nixpkgs package tracks Godot 4.7.x).

## P3 — Optional

- T13. Extract the shader code embedded in
  `addons/openstreetmap/materials/shader_ground_splat_nm.tres` into an external
  `.gdshader` resource.
- T14. Document the tile data layout (`user://tiles3d/` `.osm`/`.twm` cache and
  the `ca-certificates.crt` renewal procedure) in the README.
- T15. Convert the remaining format-2 scene resources that still use deprecated
  types (`Spatial` nodes, `PoolVector2Array` properties) through the Godot 4
  editor project conversion.
