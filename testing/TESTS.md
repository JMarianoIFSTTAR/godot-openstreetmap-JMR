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
**148/148 test cases across 28 suites**, with `0 errors`, `0 failures`, and exit
code `0`. The log is `testing/logs/tests.log`. The tests do not require external
network access or render a scene; file-based tests use gdUnit4 temporary fixtures.

## Summary

| Suite | Test cases |
|---|---:|
| `test_background.gd` | 2 |
| `test_buildings.gd` | 7 |
| `test_catenary_masts.gd` | 4 |
| `test_check_roof_holes.gd` | 7 |
| `test_collider.gd` | 2 |
| `test_details.gd` | 4 |
| `test_draw_ground.gd` | 1 |
| `test_factory.gd` | 3 |
| `test_game_state.gd` | 5 |
| `test_geometry.gd` | 24 |
| `test_ground.gd` | 4 |
| `test_ground_details.gd` | 2 |
| `test_house.gd` | 2 |
| `test_http.gd` | 9 |
| `test_map.gd` | 5 |
| `test_map2polygons.gd` | 1 |
| `test_meshes.gd` | 5 |
| `test_multi_mesh.gd` | 3 |
| `test_objects.gd` | 4 |
| `test_osm.gd` | 25 |
| `test_osm_conversion.gd` | 4 |
| `test_platforms_poly.gd` | 5 |
| `test_polygon_clamp_test.gd` | 2 |
| `test_railways_poly.gd` | 6 |
| `test_render_ground.gd` | 3 |
| `test_roads_poly.gd` | 6 |
| `test_skeleton_test.gd` | 1 |
| `test_zones_poly.gd` | 2 |
| **Total** | **148** |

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

## `test_osm.gd` — 25 tests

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
| 16 | `test_railway_id_maps_supported_classes()` | Supported railway values map to their TWM IDs. |
| 17 | `test_railway_id_returns_zero_for_unsupported_value()` | Unsupported railway values map to ID zero. |
| 18 | `test_building_levels_rounds_height_to_nearest_storey()` | Metric height is rounded to the nearest storey. |
| 19 | `test_building_levels_area_fallback_for_larger_footprint()` | A larger footprint produces the expected fallback levels. |
| 20 | `test_way_center_single_point()` | A single-point way returns that point as its center. |
| 21 | `test_add_item_keeps_point_at_exact_minimum_distance()` | A point exactly at the minimum distance is kept. |
| 22 | `test_store_list_writes_points()` | Point lists are serialized and read back correctly. |
| 23 | `test_store_list_writes_empty_list()` | An empty point list is serialized as a zero count. |
| 24 | `test_is_valid_accepts_osm_xml()` | Valid OSM XML is accepted. |
| 25 | `test_is_valid_returns_false_for_missing_file()` | A missing OSM file is rejected. |

## `test_osm_conversion.gd` — 4 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_gen_twm_converts_building_fixture()` | A complete building/road XML fixture is converted to a TWM file with the expected header. |
| 2 | `test_gen_twm_skips_missing_node_references()` | A way referencing an absent node does not abort conversion. |
| 3 | `test_gen_twm_missing_input_reports_error()` | A missing input file reports an error and creates no output. |
| 4 | `test_gen_twm_writes_supported_railways_outside_roads()` | Supported railway ways are serialized in the dedicated section. |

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

## `test_objects.gd` — 4 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_reused_instances_reset_transform_and_bound_pool()` | Reused instances reset position, rotation and scale; unused pool entries are freed. |
| 2 | `test_scene_selection_and_pool_bounds()` | Points select the expected scene pool, and unused pools are released independently. |
| 3 | `test_object_type_uses_matching_data_key()` | `object_type` selects the matching tile-data key and ignores other categories. |
| 4 | `test_car_tree_scenes_have_ground_level_collision()` | All car-demo tree scenes provide a physics collision at ground level through the object renderer. |

## Additional addon suites

These suites cover the previously untested scripts under `addons/openstreetmap/`.
Test names are written exactly as they appear in the GDScript sources.

### `test_buildings.gd` — 7 tests

| # | Test case |
|---:|---|
| 1 | `test_hsv2rgb_preserves_requested_components()` |
| 2 | `test_add_horizontal_triangles_creates_normals_uvs_and_material()` |
| 3 | `test_add_primitive_creates_surface_with_constant_indexed_arrays()` |
| 4 | `test_add_primitive_ignores_empty_vertices()` |
| 5 | `test_on_updated_assigns_generated_mesh()` |
| 6 | `test_update_data_builds_flat_building_without_mutating_polygon()` |
| 7 | `test_update_data_builds_convex_house_and_preserves_input()` |

### `test_collider.gd` — 2 tests

| # | Test case |
|---:|---|
| 1 | `test_ready_creates_ground_shape_and_update_creates_wall_faces()` |
| 2 | `test_collider_uses_heights_computed_by_buildings_renderer()` |

### `test_details.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_ready_configures_particle_grid()` |
| 2 | `test_set_center_updates_rows_and_amount()` |
| 3 | `test_set_center_outside_tile_emits_one_particle()` |
| 4 | `test_set_ground_texture_updates_shader_parameter()` |

### `test_draw_ground.gd` — 1 test

| # | Test case |
|---:|---|
| 1 | `test_set_data_stores_tile_dictionary()` |

### `test_factory.gd` — 3 tests

| # | Test case |
|---:|---|
| 1 | `test_new_instantiates_then_reuses_pooled_instance()` |
| 2 | `test_newnew_consumes_pool_and_instantiates_remainder()` |
| 3 | `test_newnew_zero_count_matches_single_creation()` |

### `test_game_state.gd` — 5 tests

| # | Test case |
|---:|---|
| 1 | `test_get_var_returns_stored_value_and_default()` |
| 2 | `test_set_var_updates_only_the_in_memory_dictionary()` |
| 3 | `test_write_read_and_reset_round_trip()` |
| 4 | `test_read_missing_file_keeps_current_values()` |
| 5 | `test_write_failure_keeps_in_memory_values()` |

### `test_ground.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_standard_material_receives_ground_texture()` |
| 2 | `test_shader_material_receives_splatmap_parameter()` |
| 3 | `test_disabled_splatmap_leaves_material_unchanged()` |
| 4 | `test_ready_configures_plane_and_duplicates_material()` |

### `test_ground_details.gd` — 2 tests

| # | Test case |
|---:|---|
| 1 | `test_ready_creates_grid_of_multimesh_nodes()` |
| 2 | `test_add_and_update_flush_selected_subdivision()` |

### `test_house.gd` — 2 tests

| # | Test case |
|---:|---|
| 1 | `test_setters_update_house_properties()` |
| 2 | `test_force_update_builds_mesh_without_mutating_polygon()` |

### `test_map2polygons.gd` — 1 test

| # | Test case |
|---:|---|
| 1 | `test_mapfile_creates_polygon_children_from_binary_fixture()` |

### `test_meshes.gd` — 5 tests

| # | Test case |
|---:|---|
| 1 | `test_polygons_emits_upward_triangles_and_material()` |
| 2 | `test_empty_builder_does_not_add_surface()` |
| 3 | `test_walls_closes_ring_and_builds_strip_buffers()` |
| 4 | `test_convex_roof_raises_center_and_preserves_input()` |
| 5 | `test_straight_skeleton_roof_emits_geometry()` |

### `test_multi_mesh.gd` — 3 tests

| # | Test case |
|---:|---|
| 1 | `test_update_data_sets_instance_count_and_3d_format()` |
| 2 | `test_object_type_selects_matching_position_array()` |
| 3 | `test_empty_positions_clear_instances()` |

### `test_catenary_masts.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_update_data_places_and_orients_masts_toward_nearest_track()` |
| 2 | `test_mast_scale_follows_tile_latitude()` |
| 3 | `test_update_data_reuses_and_clears_mast_instances()` |
| 4 | `test_catenary_mast_blocks_physics_raycasts()` |

### `test_platforms_poly.gd` — 5 tests

| # | Test case |
|---:|---|
| 1 | `test_update_data_builds_top_and_side_surfaces()` |
| 2 | `test_platform_height_scales_with_tile_latitude()` |
| 3 | `test_multiple_platforms_keep_separate_side_strips()` |
| 4 | `test_platform_height_uses_minimum_world_height()` |
| 5 | `test_update_data_without_platforms_leaves_mesh_empty()` |

### `test_polygon_clamp_test.gd` — 2 tests

| # | Test case |
|---:|---|
| 1 | `test_half_plane_and_line_intersection()` |
| 2 | `test_show_polygons_setter_updates_flag()` |

### `test_railways_poly.gd` — 6 tests

| # | Test case |
|---:|---|
| 1 | `test_update_data_builds_ballast_and_rail_surfaces_with_shared_materials()` |
| 2 | `test_standard_gauge_ballast_and_rails_at_equator()` |
| 3 | `test_narrow_gauge_is_narrower_than_standard()` |
| 4 | `test_standard_gauge_scales_with_tile_latitude()` |
| 5 | `test_rail_width_uses_physical_width_above_minimum()` |
| 6 | `test_update_data_without_railways_leaves_mesh_empty()` |

### `test_render_ground.gd` — 3 tests

| # | Test case |
|---:|---|
| 1 | `test_terrain_map_packs_values_and_handles_bounds()` |
| 2 | `test_generate_image_rasterizes_grass_polygon()` |
| 3 | `test_init_clears_geometry_and_free_image_drops_terrain()` |

### `test_roads_poly.gd` — 6 tests

| # | Test case |
|---:|---|
| 1 | `test_closed_ring_detection_distinguishes_open_and_closed_lines()` |
| 2 | `test_smooth_closed_ring_subdivides_and_closes()` |
| 3 | `test_append_ribbon_builds_flat_strip_with_up_normals()` |
| 4 | `test_cycleway_ribbon_is_one_quarter_of_regular_road_width()` |
| 5 | `test_offset_polyline_places_lane_beside_road()` |
| 6 | `test_tagged_cycle_lanes_draw_on_both_road_edges()` |

### `test_skeleton_test.gd` — 1 test

| # | Test case |
|---:|---|
| 1 | `test_polygon_and_show_polygons_are_preserved()` |

### `test_zones_poly.gd` — 2 tests

| # | Test case |
|---:|---|
| 1 | `test_grass_polygons_create_a_mesh_surface()` |
| 2 | `test_sport_polygons_are_grouped_by_surface_id()` |

### `test_http.gd` — 9 tests

| # | Test case |
|---:|---|
| 1 | `test_download_serializes_and_coalesces_requests()` |
| 2 | `test_request_start_failure_discards_entry_and_continues()` |
| 3 | `test_http_failure_skips_callbacks_and_continues()` |
| 4 | `test_cancel_then_late_completion_is_safe()` |
| 5 | `test_missing_buffer_is_not_renamed_or_callback()` |
| 6 | `test_truncated_buffer_is_not_renamed_or_callback()` |
| 7 | `test_native_headers_allow_complete_buffer()` |
| 8 | `test_native_truncated_buffer_is_not_renamed_or_callback()` |
| 9 | `test_rename_failure_skips_callbacks()` |
