# Plan to Improve Railway Feature Representation

## Objective

Improve the representation of OpenStreetMap railway tracks and infrastructure
in Godot, distinguishing them from roads without excessively increasing tile
conversion or rendering costs.

## Current state

The dedicated railway TWM sections described in this proposal are implemented:
supported `railway=*` ways are stored in `data.railways`, separate from roads,
closed `railway=platform`/`public_transport=platform`/`highway=platform` ways
are stored in `data.platforms`, and `railway=station`, `railway=halt`, and
`railway=tram_stop`, and `power=catenary_mast` nodes are stored in dedicated
point sections; catenary masts are rendered as solid poles whose cantilevers
point toward the nearest track. The TWM format is now version 18, including
the platform polygon and catenary mast point sections.
`tools/twm_inspect.py` and `tools/check_tram.py` understand the current format.

## Design principles

1. Keep railway data separate from `roads` without breaking the existing road
   renderer.
2. Start with linear features; handle stations, stops, and other infrastructure
   in a later phase.
3. Reuse existing conversion, polyline-rendering, and tile-loading mechanisms
   where appropriate.
4. Bump the TWM format version whenever a section is added so existing caches
   are regenerated.
5. Add OSM attributes to the format only when they have a defined visual or
   functional use.

## Proposed phases

### Phase 1 — OSM inventory and scope

- Analyze several urban and suburban tiles using the existing diagnostic
  tools.
- Record the `railway=*` values found and useful associated tags, such as
  `gauge`, `electrified`, `service`, and `usage`.
- Explicitly define the classes supported by the first milestone, for example
  `rail`, `light_rail`, `subway`, `tram`, and `narrow_gauge`.
- Define how to handle features tagged with `construction=*`, `abandoned=*`,
  or both `railway=*` and `highway=*`, to prevent omissions and duplicates.

**Deliverable:** a table of supported OSM values, associated attributes, and
excluded cases.

### Phase 2 — Railway section in TWM

- Add a `railways` section containing polyline points and a compact track
  class.
- Store only attributes needed by the initial renderer; defer unused details
  to a later iteration.
- Update serialization in `global/osm.gd` and deserialization in
  `scripts/tile3d.gd`.
- Increment `TWM_VERSION` and update the format documentation and
  `tools/twm_inspect.py`.
- Update `tools/check_tram.py` to verify the new section instead of checking
  for tramways in `roads`.

**Deliverable:** railway geometries are identifiable in the loaded data
without changing road classification.

### Phase 3 — OSM classification and conversion

- Classify supported `railway=*` ways separately from roads.
- Preserve node order and apply spatial rules consistent with existing linear
  features at tile boundaries.
- Define a deterministic rule for features tagged as both railway and road.
- Keep stops and stations out of this milestone unless the inventory shows
  that an essential case depends on their geometries.

**Deliverable:** OSM-to-TWM conversion tested for every supported class,
including tracks crossing tile boundaries.

### Phase 4 — Railway rendering

- Add a dedicated renderer and register it in `map_objects` for the relevant
  demos.
- Make the tracks readable at different distances: at minimum, distinguish
  them from roads; then add ballast, rails, and sleepers if the cost is
  acceptable.
- Distinguish classes primarily through materials or geometry parameters, and
  avoid unique materials for each track.
- Check alignment, junctions, curves, and continuity at tile boundaries.

**Deliverable:** railway tracks are visually distinct in the simple demo, with
rendering cost measured.

### Phase 5 — Infrastructure and refinement

- Add `railway=station`, `halt`, and `tram_stop` nodes, plus any high-priority
  infrastructure identified during the inventory, using a dedicated point
  section if needed.
- Use electrification and gauge attributes only when their representation is
  defined and the data is sufficiently reliable.
- Evaluate platforms, signals, level crossings, and complex railway relations
  separately; do not implicitly include them in the first milestone.

**Deliverable:** infrastructure is added incrementally, with the OSM → TWM →
scene mapping documented.

## Validation and success criteria

- Conversion tests cover every supported railway class, combined tags, and
  tracks at tile boundaries.
- TWM reader tests confirm section ordering and preservation of railway data.
- Verify the output with `tools/twm_inspect.py` and compare OSM to TWM using
  the updated `tools/check_tram.py`.
- Visually inspect tiles containing railways, tramways, and intersecting or
  adjacent roads.
- Compare performance before and after on the same area; set no numeric
  target until a baseline has been measured.
- Keep `docs/data-pipeline.md`, `docs/twm-format.md`, and `docs/rendering.md`
  consistent.

## Recommended priority

Deliver phases 1–4 first to support linear railway features and their distinct
rendering. Defer infrastructure and signalling details to phase 5, after the
format, geometry quality, and rendering cost have been validated.
