# TODO

Corrective actions remaining on the JMR fork of godot-openstreetmap (Godot 4.2).
Stable numbering: identifiers are kept on edit and new items take the next free
number.

## P1 — Runtime correctness

- T2. Guard `_on_HTTPRequest_completed` against an empty queue in
  `addons/openstreetmap/global/http.gd` (it dereferences `queue.front()`
  unconditionally; `map.set_center`'s `http.cancel()` already reaches this
  path when a download is in flight).
- T5. Switch the tile download URL in `addons/openstreetmap/scripts/tile3d.gd`
  from `http://api.openstreetmap.org/api/0.6/map` to an HTTPS endpoint.
- T6. Fix or remove the disabled save/`set_var` system in
  `addons/openstreetmap/global/game_state.gd` (the setter is a no-op flagged
  "THIS BREAKS THE GAME", while `openstreetmap_demos/simple/camera.gd` still
  writes through it).
- T18. Fix the tile-sort distance in `addons/openstreetmap/scripts/map.gd`
  (`tile_distance` computes `sqrt(dx)*dx+dy*dy`, NaN for negative offsets).
- T19. Reset the transform of pooled instances in
  `addons/openstreetmap/objects.gd` before re-adding them (translate/rotate
  accumulate across data updates) and bound the pool size.
- T20. Build the wall triangle strip in `Walls.add()`
  (`addons/openstreetmap/global/meshes.gd`) from a local copy instead of
  appending the closing vertex to the caller's polygon.
- T21. Extrude the collision walls in `addons/openstreetmap/collider.gd` at
  the building's actual height instead of a fixed 10 m.

## P2 — Robustness and performance

- T22. Restrict the worker thread in `addons/openstreetmap/global/background.gd`
  to CPU-only work and marshal tree-touching calls (`load_twm`) back to the
  scene thread before re-enabling `background.run` in `scripts/map.gd`.
- T23. Skip `nd` references to nodes missing from the extract in `gen_twm`
  (`addons/openstreetmap/global/osm.gd`) instead of indexing `nodes[ref]`
  directly.
- T24. Parenthesize the combined `&&`/`||` tag conditions and drop the dead
  `if true || …` guards in `gen_twm` (`addons/openstreetmap/global/osm.gd`).
- T25. Make `add_item()` (`addons/openstreetmap/global/osm.gd`) and
  `polygon_has_problems()` (`addons/openstreetmap/global/geometry.gd`)
  sub-quadratic (grid bucketing / AABB early exit).
- T26. Harden the download-buffer rename in
  `addons/openstreetmap/global/http.gd`
  (`DirAccess.rename_absolute("user://http_download", …)`) against partial or
  failed downloads.
- T28. Handle degenerate polygons reported as `Polygon broken` by
  `addons/openstreetmap/draw_ground.gd` without emitting a warning per tile.

## P3 — Broken assets and cleanup

- T12. Align the version string in `project.godot` (`config/name` reads
  "v4.1.2") with the declared Godot 4.2 feature set.
- T17. Restore or delete `openstreetmap_demos/simple/objects/tri6.mtl`, which
  `tri6.obj` references but is missing (surfaced by the editor import pass).
- T16. Pin a Godot 4.2.x binary and confirm the `testing` gdUnit4 suite passes
  on the target version (the nixpkgs package tracks Godot 4.7.x).
- T27. Replace the invalid UID hints in the `ext_resource` lines of
  `addons/openstreetmap/materials/shader_ground_splat_nm.tres`,
  `openstreetmap_demos/third_person/house_wall.tres` and
  `openstreetmap_demos/simple/objects/tree.tres` so they load without text-path
  fallback warnings.

## P4 — Optional

- T13. Extract the shader code embedded in
  `addons/openstreetmap/materials/shader_ground_splat_nm.tres` into an external
  `.gdshader` resource.
- T14. Document the `ca-certificates.crt` renewal procedure in the README.
