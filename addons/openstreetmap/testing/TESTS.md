# Addon test inventory

This is the inventory for the addon-owned suites in [`tests/`](tests/). It contains **207 gdUnit4 cases across 31 suites** plus **3 Python cases**. Monorepo integration suites are listed separately in the [root integration inventory](../../../testing/TESTS.md).

Test names are copied from the GDScript and Python sources. The addon suite uses addon resources, temporary fixtures, and fake transports; integration cases are intentionally not duplicated here.

## Run the addon tests

From a standalone host project root or from this monorepo root:

```bash
./addons/openstreetmap/testing/run_tests.sh
python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
```

The runner defaults `GODOT_BIN` to `/snap/bin/godot-4`; set `GODOT_BIN` to another Godot 4 binary when needed. See the [addon test guide](README.md) for the host layout, development dependency, autoloads, and output directories.

Verified with `/snap/bin/godot-4` version `4.8.stable.mono.official.6b1d9928d`: **207/207 gdUnit4 cases** and **3/3 Python cases** passed. The project targets **Godot 4.8**; this is not a new coverage measurement.

## gdUnit4 summary

| Suite | Test cases |
|---|---:|
| `test_background.gd` | 2 |
| `test_buildings.gd` | 10 |
| `test_catenary_masts.gd` | 4 |
| `test_collider.gd` | 2 |
| `test_details.gd` | 4 |
| `test_draw_ground.gd` | 4 |
| `test_factory.gd` | 3 |
| `test_game_state.gd` | 5 |
| `test_geometry.gd` | 30 |
| `test_ground.gd` | 4 |
| `test_ground_details.gd` | 2 |
| `test_house.gd` | 2 |
| `test_http.gd` | 19 |
| `test_map.gd` | 11 |
| `test_map2polygons.gd` | 1 |
| `test_meshes.gd` | 6 |
| `test_multi_mesh.gd` | 4 |
| `test_objects.gd` | 6 |
| `test_osm.gd` | 32 |
| `test_osm_conversion.gd` | 15 |
| `test_osm_traceability.gd` | 4 |
| `test_pipeline_integration.gd` | 1 |
| `test_platforms_poly.gd` | 5 |
| `test_polygon_clamp_test.gd` | 2 |
| `test_railways_poly.gd` | 6 |
| `test_render_ground.gd` | 3 |
| `test_roads_poly.gd` | 9 |
| `test_skeleton_test.gd` | 1 |
| `test_tile_download.gd` | 6 |
| `test_waterways_poly.gd` | 2 |
| `test_zones_poly.gd` | 2 |
| **gdUnit4 total** | **207** |

## Detailed gdUnit4 inventory

### `test_background.gd` — 2 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_background_action_runs_off_main_thread_and_defers_callback()` | A pure action runs on a worker and its callback returns to the main thread. |
| 2 | `test_missing_twm_is_converted_and_loaded_on_main_thread()` | A missing TWM is converted in the background and loaded on the main thread. |

### `test_buildings.gd` — 10 tests

| # | Test case |
|---:|---|
| 1 | `test_hsv2rgb_preserves_requested_components()` |
| 2 | `test_add_horizontal_triangles_creates_normals_uvs_and_material()` |
| 3 | `test_add_primitive_creates_surface_with_constant_indexed_arrays()` |
| 4 | `test_add_primitive_ignores_empty_vertices()` |
| 5 | `test_on_updated_assigns_generated_mesh()` |
| 6 | `test_update_data_builds_flat_building_without_mutating_polygon()` |
| 7 | `test_update_data_builds_convex_house_and_preserves_input()` |
| 8 | `test_hole_winding_opposes_outer_and_preserves_input()` |
| 9 | `test_update_data_builds_flat_building_with_courtyard_hole()` |
| 10 | `test_update_data_house_with_holes_gets_flat_roof_at_house_height()` |

### `test_catenary_masts.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_update_data_places_and_orients_masts_toward_nearest_track()` |
| 2 | `test_mast_scale_follows_tile_latitude()` |
| 3 | `test_update_data_reuses_and_clears_mast_instances()` |
| 4 | `test_catenary_mast_blocks_physics_raycasts()` |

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

### `test_draw_ground.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_set_data_stores_tile_dictionary()` |
| 2 | `test_draw_ignores_degenerate_road_records()` |
| 3 | `test_normal_road_geometry_is_unchanged()` |
| 4 | `test_draw_accepts_all_area_layers_and_sport_surfaces()` |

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

### `test_geometry.gd` — 30 tests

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
| 25 | `test_triangulate_with_holes_square_with_central_hole()` | A square with a central hole preserves the outer-minus-hole area. |
| 26 | `test_triangulate_with_holes_emits_ccw_triangles()` | Every emitted triangle has counter-clockwise winding. |
| 27 | `test_triangulate_with_holes_two_holes()` | Two holes are both excluded from the triangulated area. |
| 28 | `test_triangulate_with_holes_without_holes_matches_outer_area()` | An empty hole list matches the outer polygon area. |
| 29 | `test_triangulate_with_holes_accepts_closed_rings_and_preserves_input()` | Closed rings are accepted without mutating the caller's arrays. |
| 30 | `test_triangulate_with_holes_triangle_with_triangular_hole()` | A triangular hole is subtracted from a triangular outer ring. |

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

### `test_http.gd` — 19 tests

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
| 10 | `test_non_https_download_is_rejected_before_queueing()` |
| 11 | `test_non_https_queued_url_is_discarded_without_request()` |
| 12 | `test_redirects_are_disabled_to_prevent_insecure_downgrades()` |
| 13 | `test_redirect_response_is_not_saved_or_callback()` |
| 14 | `test_transient_start_and_http_failures_retry_then_succeed()` |
| 15 | `test_retry_exhaustion_notifies_failure_and_continues()` |
| 16 | `test_permanent_http_status_does_not_retry()` |
| 17 | `test_cancel_invalidates_pending_retry()` |
| 18 | `test_truncated_buffer_is_retried_before_success_callback()` |
| 19 | `test_non_https_failure_callback_is_not_queued_or_retried()` |

### `test_map.gd` — 11 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_tile_distance_handles_negative_offsets()` | Squared tile distances and ordering work for negative offsets without NaN. |
| 2 | `test_tile_distance_is_zero_and_symmetric()` | The center has zero distance and opposite offsets have equal distances. |
| 3 | `test_tile_order_sorts_tiles_by_distance()` | `sort_custom()` orders tiles from nearest to farthest. |
| 4 | `test_set_center_forwards_local_center_without_reloading()` | An unchanged center forwards tile-local offsets without reloading tiles and retains the exact `center_offset`. |
| 5 | `test_set_center_reuses_hidden_tiles_for_new_grid()` | A center change reuses hidden tiles to build the expected 3×3 grid. |
| 6 | `test_download_failure_notification_shows_error_and_cache_fallback()` | A download failure displays the error and distinguishes cache fallback from no usable cache. |
| 7 | `test_ready_creates_missing_cache_directories_and_accepts_existing_ones()` | Map initialization creates isolated cache directories and tolerates existing ones. |
| 8 | `test_set_center_instantiates_map_objects_and_reuses_overlapping_grid()` | A center change instantiates map objects and reuses tiles in the overlapping grid. |
| 9 | `test_download_failure_without_notification_label_is_ignored()` | A download failure is handled safely when the optional notification label is absent. |
| 10 | `test_texture_from_image_handles_valid_and_missing_images()` | Image conversion handles valid images and returns a transparent fallback for missing images. |
| 11 | `test_generate_ground_texture_processes_queued_tiles_in_order()` | Queued textures retain request order and renderer flags; calls outside the tree are ignored, and removal or freeing during generation clears pending work without a tile callback. |

### `test_map2polygons.gd` — 1 test

| # | Test case |
|---:|---|
| 1 | `test_mapfile_creates_polygon_children_from_binary_fixture()` |

### `test_meshes.gd` — 6 tests

| # | Test case |
|---:|---|
| 1 | `test_polygons_emits_upward_triangles_and_material()` |
| 2 | `test_empty_builder_does_not_add_surface()` |
| 3 | `test_walls_closes_ring_and_builds_strip_buffers()` |
| 4 | `test_convex_roof_raises_center_and_preserves_input()` |
| 5 | `test_straight_skeleton_roof_emits_geometry()` |
| 6 | `test_polygons_add_with_holes_emits_ring_triangles()` |

### `test_multi_mesh.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_update_data_sets_instance_count_and_3d_format()` |
| 2 | `test_object_type_selects_matching_position_array()` |
| 3 | `test_empty_positions_clear_instances()` |
| 4 | `test_traffic_light_uses_roadside_position()` |

### `test_objects.gd` — 6 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_reused_instances_reset_transform_and_bound_pool()` | Reused instances reset position, rotation and scale; unused pool entries are freed. |
| 2 | `test_scene_selection_and_pool_bounds()` | Points select the expected scene pool, and unused pools are released independently. |
| 3 | `test_object_type_uses_matching_data_key()` | `object_type` selects the matching tile-data key and ignores other categories, even when road data is present. |
| 4 | `test_traffic_light_moves_to_deterministic_roadside()` | A centerline light moves beyond the road half-width, keeps its raw OSM point, and repeats the same placement. |
| 5 | `test_traffic_light_width_class_and_degenerate_geometry()` | Road class and demo width settings affect clearance; already-clear points and zero-length segments are handled safely. |
| 6 | `test_traffic_light_avoids_crossing_roads()` | Perpendicular and diagonal fallback placement clears both roads at an intersection. |

### `test_osm.gd` — 32 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_tile_size_matches_formula()` | `TILE_SIZE` matches the zoom-16 formula. |
| 2 | `test_twm_format_constants()` | The TWM identifier/version and supported `oneway` tag mapping are correct, with unsupported values falling back to double-sens. |
| 3 | `test_tile_size_is_about_611_meters()` | A zoom-16 tile is approximately 611 metres wide. |
| 4 | `test_pos2tile_origin()` | The origin maps to the center of the tile grid. |
| 5 | `test_tile2pos_top_left_corner()` | Tile `(0, 0)` maps to the Web Mercator top-left corner. |
| 6 | `test_pos2tile_roundtrip()` | Longitude/latitude conversion round-trips correctly. |
| 7 | `test_pos2local_matches_double_precision_projection()` | Tile-local projection matches the double-precision Web Mercator calculation. |
| 8 | `test_segment_intersects_rect_crossing_with_endpoints_outside()` | A segment crossing a rectangle is detected when both endpoints are outside. |
| 9 | `test_polyline_crosses_rect_keeps_simplified_line_crossing_tile()` | A simplified polyline crossing a tile is retained even without a vertex inside it. |
| 10 | `test_way_center_is_average()` | A way center is the arithmetic mean of its vertices. |
| 11 | `test_add_item_drops_close_points()` | Points closer than the minimum distance are dropped. |
| 12 | `test_add_item_keeps_far_points()` | Points farther than the minimum distance are kept. |
| 13 | `test_building_levels_height_tag_takes_priority()` | The OSM height tag takes priority over level count. |
| 14 | `test_building_levels_falls_back_to_levels_tag()` | `building:levels` is used when height is unavailable. |
| 15 | `test_building_levels_area_fallback()` | Footprint area provides the fallback building height. |
| 16 | `test_building_levels_zero_without_height()` | A tiny footprint can produce zero fallback levels. |
| 17 | `test_surface_id_maps_supported_surfaces()` | Supported sport surfaces map to their TWM IDs. |
| 18 | `test_surface_id_returns_zero_for_unknown_surface()` | Unknown surfaces map to ID zero. |
| 19 | `test_railway_id_maps_supported_classes()` | Supported railway values map to their TWM IDs. |
| 20 | `test_railway_id_returns_zero_for_unsupported_value()` | Unsupported railway values map to ID zero. |
| 21 | `test_road_class_id_maps_highway_values()` | OSM highway values map to their road class IDs. |
| 22 | `test_road_width_scale_per_class()` | Each road class applies the expected physical width scale. |
| 23 | `test_building_levels_rounds_height_to_nearest_storey()` | Metric height is rounded to the nearest storey. |
| 24 | `test_building_levels_area_fallback_for_larger_footprint()` | A larger footprint produces the expected fallback levels. |
| 25 | `test_way_center_single_point()` | A single-point way returns that point as its center. |
| 26 | `test_add_item_keeps_point_at_exact_minimum_distance()` | A point exactly at the minimum distance is kept. |
| 27 | `test_store_list_writes_points()` | Point lists are serialized and read back correctly. |
| 28 | `test_store_list_writes_empty_list()` | An empty point list is serialized as a zero count. |
| 29 | `test_is_valid_accepts_osm_xml()` | Valid OSM XML is accepted. |
| 30 | `test_is_valid_returns_false_for_missing_file()` | A missing OSM file is rejected. |
| 31 | `test_is_valid_deletes_html_error_page()` | An HTML error page is rejected and deleted. |
| 32 | `test_add_building_does_not_modify_input_ring()` | Building conversion does not mutate the input ring. |

### `test_osm_conversion.gd` — 15 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_gen_twm_converts_building_fixture()` | A complete building/road XML fixture is converted to a TWM file with the expected header. |
| 2 | `test_gen_twm_skips_missing_node_references()` | A way referencing an absent node does not abort conversion. |
| 3 | `test_gen_twm_missing_input_reports_error()` | A missing input file reports an error and creates no output. |
| 4 | `test_gen_twm_separates_railways_and_handles_combined_tags_and_tile_edges()` | Railways, combined tags, platforms, points and tile-edge clipping are serialized into their dedicated sections. |
| 5 | `test_gen_twm_relation_building_keeps_inner_ring_as_hole()` | A relation building preserves its inner ring as a hole. |
| 6 | `test_gen_twm_plain_way_building_has_no_holes()` | A plain way building is serialized without holes. |
| 7 | `test_gen_twm_split_rings_are_assembled_into_one_building_with_hole()` | Split outer and inner ways are assembled into one building with a hole. |
| 8 | `test_gen_twm_tagged_member_way_keeps_relation_hole_and_is_not_duplicated()` | A tagged member way remains part of the relation and is not duplicated as a separate building. |
| 9 | `test_gen_twm_keeps_road_crossing_tile_without_vertex_inside()` | A road crossing a tile is retained when all of its original vertices are outside. |
| 10 | `test_gen_twm_drops_road_fully_outside_tile()` | A road fully outside the tile is omitted. |
| 11 | `test_gen_twm_node_positions_are_not_quantized()` | Node positions retain their floating-point precision during conversion. |
| 12 | `test_gen_twm_stores_road_class_per_highway_value()` | Each highway value is stored with its expected road class. |
| 13 | `test_gen_twm_skips_ways_with_insufficient_geometry()` | Ways without enough usable geometry are skipped without aborting conversion. |
| 14 | `test_gen_twm_converts_open_waterways_and_preserves_closed_water()` | Open waterways are serialized as lines while closed water remains a polygon. |
| 15 | `test_gen_twm_stores_lane_markings_and_oneway_flags()` | Lane counts, marking flags, and TWM v27 direction bytes cover `oneway=yes`, `no`, `-1`, and an absent tag. |

### `test_osm_traceability.gd` — 4 tests

| # | Test case |
|---:|---|
| 1 | `test_all_documented_point_features_are_converted_and_loaded()` |
| 2 | `test_all_documented_area_variants_and_sport_surfaces_are_loaded()` |
| 3 | `test_load_twm_rebuilds_stale_header()` |
| 4 | `test_explicit_underground_features_are_filtered_without_losing_surface_features()` |

### `test_pipeline_integration.gd` — 1 test

This suite is addon-owned despite its name.

| # | Test case |
|---:|---|
| 1 | `test_download_conversion_and_rendering_pipeline()` |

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

### `test_roads_poly.gd` — 9 tests

| # | Test case |
|---:|---|
| 1 | `test_closed_ring_detection_distinguishes_open_and_closed_lines()` |
| 2 | `test_smooth_closed_ring_subdivides_and_closes()` |
| 3 | `test_append_ribbon_builds_flat_strip_with_up_normals()` |
| 4 | `test_cycleway_ribbon_is_one_quarter_of_regular_road_width()` |
| 5 | `test_offset_polyline_places_lane_beside_road()` |
| 6 | `test_tagged_cycle_lanes_draw_on_both_road_edges()` |
| 7 | `test_road_class_scales_regular_road_width()` |
| 8 | `test_parking_aisle_keeps_its_scale_regardless_of_road_class()` |
| 9 | `test_lane_markings_are_dashed_and_require_multi_lane_opt_in()` |

### `test_skeleton_test.gd` — 1 test

| # | Test case |
|---:|---|
| 1 | `test_polygon_and_show_polygons_are_preserved()` |

### `test_tile_download.gd` — 6 tests

| # | Test case |
|---:|---|
| 1 | `test_update_tile_configures_bounded_retry_and_failure_callbacks()` |
| 2 | `test_retry_then_valid_download_loads_tile()` |
| 3 | `test_terminal_transport_failure_shows_error_and_notifies()` |
| 4 | `test_invalid_downloaded_xml_does_not_start_another_download()` |
| 5 | `test_valid_osm_cache_is_used_after_download_failure()` |
| 6 | `test_valid_twm_cache_is_used_after_download_failure()` |

### `test_waterways_poly.gd` — 2 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_update_data_builds_flat_waterway_ribbon()` | A waterway produces a flat ribbon with the configured width, height, and material. |
| 2 | `test_update_data_without_waterways_leaves_mesh_empty()` | Empty waterway data leaves the renderer without a mesh surface. |

### `test_zones_poly.gd` — 2 tests

| # | Test case |
|---:|---|
| 1 | `test_grass_polygons_create_a_mesh_surface()` |
| 2 | `test_sport_polygons_are_grouped_by_surface_id()` |

## Python addon checks — 3 tests

| Suite | Test case | Purpose |
|---|---|---|
| `test_addon_subproject.py` | `test_runtime_references_stay_inside_subproject()` | Runtime resource references stay inside the addon subproject. |
| `test_addon_subproject.py` | `test_shared_runtime_resources_are_addon_local()` | Shared runtime resources are present below the addon directory. |
| `test_addon_subproject.py` | `test_osm_wiki_reference_registry()` | Registry IDs/rules, canonical wiki URL format, and source pointers are validated. |
| **Python total** | **3** | |

The Python source is [`tests/test_addon_subproject.py`](tests/test_addon_subproject.py). Together with the gdUnit4 cases, this addon inventory contains **210 cases**.
