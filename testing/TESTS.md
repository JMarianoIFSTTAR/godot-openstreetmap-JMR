# Unit test inventory

This document lists every gdUnit4 test case currently present under
`testing/tests/`. Test names are written exactly as they appear in the GDScript
sources.

## Run the tests

From the repository root, with Godot 4.7.2 available:

```bash
GODOT_BIN=/path/to/godot-4.7.2 ./testing/run_tests.sh
```

The last verified run used Godot `4.7.2.stable.official.ed1daf0bf` and passed
**64/64 test cases**, with `0 errors`, `0 failures`, and exit code `0`. The log
is `testing/logs/objects-tests.log`. The tests do not use the network or
render a scene; file-based tests use gdUnit4 temporary fixtures.

## Summary

| Suite | Test cases |
|---|---:|
| `test_geometry.gd` | 24 |
| `test_osm.gd` | 23 |
| `test_check_roof_holes.gd` | 7 |
| `test_background.gd` | 2 |
| `test_map.gd` | 5 |
| `test_objects.gd` | 3 |
| **Total** | **64** |

## `test_geometry.gd` — 24 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_polygon_area_ccw_square_is_positive()` | A counter-clockwise square has a positive area. |
| 2 | `test_polygon_area_reversed_square_is_negative()` | Reversing the square reverses the signed area. |
| 3 | `test_polygon_area_triangle()` | The area of a triangle is computed correctly. |
| 4 | `test_polygon_is_convex_ccw_square()` | A counter-clockwise square is accepted as convex. |
| 5 | `test_polygon_is_convex_cw_square_is_false()` | The clockwise square follows the expected convexity result. |
| 6 | `test_fix_polygon_drops_closing_vertex()` | A duplicate closing vertex is removed. |
| 7 | `test_fix_polygon_keeps_open_ring_untouched()` | An open ring keeps its original point count. |
| 8 | `test_triangulate_polygon_square_emits_two_triangles()` | A square produces two triangles (six indices). |
| 9 | `test_triangulated_area_matches_polygon_area()` | Triangulated area matches the polygon area. |
| 10 | `test_clamp_polygon_fully_inside_is_unchanged()` | A polygon fully inside the rectangle is unchanged. |
| 11 | `test_clamp_polygon_partial_overlap_area()` | Partial clipping preserves the expected area and bounds. |
| 12 | `test_clamp_polygon_partial_area_and_bounds()` | Clipping to a smaller rectangle gives the expected area and bounds. |
| 13 | `test_straight_skeleton_square()` | A square produces four skeleton faces with bounded points. |
| 14 | `test_is_inside_edge_half_plane()` | Points are classified against an edge half-plane. |
| 15 | `test_polygon_has_problems_accepts_simple_polygon()` | A simple polygon has no geometry problems. |
| 16 | `test_polygon_has_problems_detects_self_intersection()` | A self-intersecting bow-tie polygon is detected. |
| 17 | `test_polygon_is_convex_rejects_concave_polygon()` | A concave polygon is rejected as convex. |
| 18 | `test_intersect_line_with_edge_computes_crossing_point()` | The line/edge crossing point is computed correctly. |
| 19 | `test_fix_polygon_drops_near_closing_vertex()` | A near-closing vertex is removed. |
| 20 | `test_triangulate_concave_polygon_preserves_area()` | Concave triangulation preserves the polygon area. |
| 21 | `test_reverse_polygon_handles_odd_point_count()` | An odd-sized point list is reversed correctly. |
| 22 | `test_fix_polygon_keeps_vertex_at_exact_closing_threshold()` | A vertex exactly at the closing threshold is retained. |
| 23 | `test_polygon_area_degenerate_polygon_is_zero()` | A collinear degenerate polygon has zero area. |
| 24 | `test_triangles_area_clockwise_triangle_is_positive()` | A clockwise triangle has a positive absolute area. |

## `test_osm.gd` — 23 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_tile_size_matches_formula()` | `TILE_SIZE` matches the zoom-16 formula. |
| 2 | `test_twm_format_constants()` | The TWM identifier and current version are correct. |
| 3 | `test_tile_size_is_about_611_meters()` | A zoom-16 tile is approximately 611 metres wide. |
| 4 | `test_pos2tile_origin()` | The origin maps to the center of the tile grid. |
| 5 | `test_tile2pos_top_left_corner()` | Tile `(0, 0)` maps to the Web Mercator top-left corner. |
| 6 | `test_pos2tile_roundtrip()` | Longitude/latitude conversion round-trips correctly. |
| 7 | `test_way_center_is_average()` | A way center is the arithmetic mean of its vertices. |
| 8 | `test_add_item_drops_close_points()` | Points closer than the minimum distance are dropped. |
| 9 | `test_add_item_keeps_far_points()` | Points farther than the minimum distance are kept. |
| 10 | `test_building_levels_height_tag_takes_priority()` | The OSM height tag takes priority over level count. |
| 11 | `test_building_levels_falls_back_to_levels_tag()` | `building:levels` is used when height is unavailable. |
| 12 | `test_building_levels_area_fallback()` | Footprint area provides the fallback building height. |
| 13 | `test_building_levels_zero_without_height()` | A tiny footprint can produce zero fallback levels. |
| 14 | `test_surface_id_maps_supported_surfaces()` | Supported sport surfaces map to their TWM IDs. |
| 15 | `test_surface_id_returns_zero_for_unknown_surface()` | Unknown surfaces map to ID zero. |
| 16 | `test_building_levels_rounds_height_to_nearest_storey()` | Metric height is rounded to the nearest storey. |
| 17 | `test_building_levels_area_fallback_for_larger_footprint()` | A larger footprint produces the expected fallback levels. |
| 18 | `test_way_center_single_point()` | A single-point way returns that point as its center. |
| 19 | `test_add_item_keeps_point_at_exact_minimum_distance()` | A point exactly at the minimum distance is kept. |
| 20 | `test_store_list_writes_points()` | Point lists are serialized and read back correctly. |
| 21 | `test_store_list_writes_empty_list()` | An empty point list is serialized as a zero count. |
| 22 | `test_is_valid_accepts_osm_xml()` | Valid OSM XML is accepted. |
| 23 | `test_is_valid_returns_false_for_missing_file()` | A missing OSM file is rejected. |

## `test_check_roof_holes.gd` — 7 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_read_tile_reads_binary_sections()` | Binary TWM sections and sport surface IDs are read correctly. |
| 2 | `test_find_holes_accepts_grass_and_turf_but_not_asphalt()` | Eligible sport surfaces become roof holes; asphalt does not. |
| 3 | `test_find_holes_rejects_small_and_partial_pitches()` | Small and partially contained pitches are rejected. |
| 4 | `test_roof_stats_clips_edge_pitch_and_triangulates()` | Edge pitches are clipped and roof triangulation is correct. |
| 5 | `test_roof_stats_stitches_interior_hole()` | An interior hole is stitched into the roof polygon. |
| 6 | `test_roof_stats_without_holes_keeps_building_roof()` | A building without holes keeps its original roof. |
| 7 | `test_polygon_area_and_polys_area_use_absolute_areas()` | Signed and combined polygon areas follow the expected rules. |

## `test_background.gd` — 2 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_background_action_runs_off_main_thread_and_defers_callback()` | A pure action runs on a worker and its callback returns to the main thread. |
| 2 | `test_missing_twm_is_converted_and_loaded_on_main_thread()` | A missing TWM is converted in the background and loaded on the main thread. |

## `test_map.gd` — 5 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_tile_distance_handles_negative_offsets()` | Squared tile distances and ordering work for negative offsets without NaN. |
| 2 | `test_tile_distance_is_zero_and_symmetric()` | The center has zero distance and opposite offsets have equal distances. |
| 3 | `test_tile_order_sorts_tiles_by_distance()` | `sort_custom()` orders tiles from nearest to farthest. |
| 4 | `test_set_center_forwards_local_center_without_reloading()` | An unchanged center forwards tile-local offsets without reloading tiles. |
| 5 | `test_set_center_reuses_hidden_tiles_for_new_grid()` | A center change reuses hidden tiles to build the expected 3×3 grid. |

## `test_objects.gd` — 3 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_reused_instances_reset_transform_and_bound_pool()` | Reused instances reset position, rotation and scale; unused pool entries are freed. |
| 2 | `test_scene_selection_and_pool_bounds()` | Points select the expected scene pool, and unused pools are released independently. |
| 3 | `test_object_type_uses_matching_data_key()` | `object_type` selects the matching tile-data key and ignores other categories. |
