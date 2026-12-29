# Root integration test inventory

This is the inventory for the monorepo integration suites in [`tests/`](tests/). It contains **28 gdUnit4 cases across 4 suites** plus **8 Python cases**. Addon-owned suites are documented separately in [the addon test inventory](../addons/openstreetmap/testing/TESTS.md) (207 gdUnit4 cases and 2 Python cases). A separate SceneTree smoke script is documented below and is not included in these case counts.

Test names are copied from the source files. These suites cover the demo consumer, host configuration, and standalone tools rather than duplicating the addon inventory.

## Run the integration tests

From the repository root, the combined runner executes both gdUnit4 paths and the separate demo-switch smoke:

```bash
./testing/run_tests.sh
python3 -m unittest discover -s testing/tests -p 'test_*.py'
python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
```

The runner defaults `GODOT_BIN` to `/snap/bin/godot-4`; CI or a local caller can override it. See the [root test guide](README.md) for the root-only gdUnit4 command, the separate addon runner, and the smoke test.

Verified with `/snap/bin/godot-4` version `4.8.stable.mono.official.6b1d9928d`: **28/28 root gdUnit4 cases** and **8/8 root Python cases** passed. The separate demo-switch SceneTree smoke also passed with `failures=0`. The project targets **Godot 4.8**; this is not a new coverage measurement.

## gdUnit4 summary

| Suite | Test cases |
|---|---:|
| `test_check_roof_holes.gd` | 7 |
| `test_demo_objects.gd` | 4 |
| `test_demo_ui.gd` | 16 |
| `test_host_tls.gd` | 1 |
| **gdUnit4 total** | **28** |

## Detailed gdUnit4 inventory

### `test_check_roof_holes.gd` — 7 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_read_tile_reads_binary_sections()` | Binary TWM sections and sport surface IDs are read correctly. |
| 2 | `test_find_holes_accepts_grass_and_turf_but_not_asphalt()` | Eligible sport surfaces become roof holes; asphalt does not. |
| 3 | `test_find_holes_rejects_small_and_partial_pitches()` | Small and partially contained pitches are rejected. |
| 4 | `test_roof_stats_clips_edge_pitch_and_triangulates()` | Edge pitches are clipped and roof triangulation is correct. |
| 5 | `test_roof_stats_stitches_interior_hole()` | An interior hole is stitched into the roof polygon. |
| 6 | `test_roof_stats_without_holes_keeps_building_roof()` | A building without holes keeps its original roof. |
| 7 | `test_polygon_area_and_polys_area_use_absolute_areas()` | Signed and combined polygon areas follow the expected rules. |

### `test_demo_objects.gd` — 4 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_demo_object_scenes_have_ground_level_collision()` | Car tree and street-lamp scenes provide ground-level physics collision through the object renderer. |
| 2 | `test_driving_status_respects_oneway_and_road_edges()` | Forward, backward, double-sens, unsupported, off-road, low-speed, cycleway, perpendicular, and intersection cases are classified conservatively. |
| 3 | `test_wrong_way_warning_and_brake_are_progressive()` | The alert precedes braking; brake force increases, caps, decays, and resets correctly. |
| 4 | `test_vehicle_brakes_only_for_wrong_way_on_map()` | Tile-local wrong-way movement cuts engine force and brakes, while allowed movement retains normal engine/brake behavior. |

### `test_demo_ui.gd` — 16 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_demo_map_matches_displayed_city_at_startup_and_after_selection()` | All three demos keep the map position synchronized with the displayed city at startup and after selection. |
| 2 | `test_overlay_format_converts_seconds_and_bytes()` | Overlay formatting converts seconds to milliseconds and bytes to MiB. |
| 3 | `test_overlay_label_uses_consistent_units()` | The live overlay label uses consistent ms/frame and MiB units. |
| 4 | `test_compass_cardinal_points_are_positioned_and_click_through()` | Cardinal labels point in the correct directions and ignore mouse input. |
| 5 | `test_compass_follows_active_camera_and_keeps_labels_upright()` | The compass follows the active camera while its labels remain upright. |
| 6 | `test_compass_stays_top_right_without_overlapping_controls()` | The compass stays inside the top-right viewport margin without overlapping other controls. |
| 7 | `test_scale_indicator_formats_zoom_and_distances()` | Zoom labels, rounded 1/2/5 distances, and metre/kilometre formatting are deterministic. |
| 8 | `test_scale_indicator_computes_ground_scale_and_handles_horizon()` | Ground scale responds to altitude and viewport size, and unavailable horizon intersections return zero. |
| 9 | `test_scale_indicator_tracks_simple_zoom_and_follow_cameras()` | Mouse-wheel, explicit zoom, live tilt, and provider-group changes update the readout; follow cameras show N/A without losing their scale. |
| 10 | `test_scale_indicator_stays_below_compass_without_overlapping_controls()` | The indicator stays below the compass at three window sizes, updates ground scale after live viewport resizes, avoids all controls, and ignores mouse input. |
| 11 | `test_locations_are_hosted_under_user_interface()` | Locations and the compass are hosted under the demo UserInterface with the expected signal wiring. |
| 12 | `test_locations_loads_cities_and_emits_selected_coordinates()` | City JSON loading, default France/Valenciennes selection, coordinate signals, and subsequent selections work correctly. |
| 13 | `test_locations_layout_stays_inside_viewport()` | The location picker stays inside the viewport and coordinate labels/fields share an opaque background at multiple window sizes. |
| 14 | `test_stretch_settings_keep_menu_full_rect()` | Project stretch settings and menu anchors keep the menu at full rect; the third-person entry is hidden/disabled while the other buttons remain available. |
| 15 | `test_demo_switch_button_is_configured_only_for_simple_and_car()` | Simple and Car expose the correct target button without overlapping other controls; third-person keeps it hidden. |
| 16 | `test_demo_switch_restores_exact_state_in_both_directions()` | A Simple → Car → Simple → Car cycle restores picker, exact map center, Simple camera, car dynamics, and FollowCamera state; first Car → Simple derivation keeps Simple defaults, and an invalid target state falls back to normal location startup. |

### `test_host_tls.gd` — 1 test

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_tls_certificate_bundle_is_configured()` | The host configures an existing, non-empty `res://ca-certificates.crt` TLS bundle. |

## Demo-switch SceneTree smoke — separate script

[`testing/smoke/demo_switch_smoke.gd`](smoke/demo_switch_smoke.gd) is a standalone `SceneTree` check, not a gdUnit4 case. It emits the real button signals for Simple → Car → Simple → Car, checks derived and restored state, verifies button disabling, and confirms that **Restart** and **Back to menu** clear transient state. An isolated user directory and offline empty-OSM fixtures keep the check independent of network access and existing caches.

Run it directly with:

```bash
GODOT_BIN="${GODOT_BIN:-/snap/bin/godot-4}"
"$GODOT_BIN" --headless --path . --script res://testing/smoke/demo_switch_smoke.gd
```

The combined root runner executes it automatically, writes `testing/logs/demo-switch-smoke.log`, and fails on a non-zero exit or any `SCRIPT ERROR`, `ERROR:`, or `WARNING:` line.

## Python integration checks — 8 tests

| Suite | Test cases |
|---|---:|
| `test_purge_cache.py` | 6 |
| `test_shader_organization.py` | 2 |
| **Python total** | **8** |

### `test_purge_cache.py` — 6 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_dry_run_preserves_cache()` | A dry run reports without removing cache data. |
| 2 | `test_confirmed_purge_removes_only_cache()` | Confirmed removal deletes only the selected cache. |
| 3 | `test_missing_cache_is_noop()` | A missing cache is a successful no-op. |
| 4 | `test_rejects_unexpected_directory_name()` | Unsafe directory names are rejected. |
| 5 | `test_rejects_symbolic_link()` | Symbolic-link cache paths are rejected. |
| 6 | `test_cli_uses_environment_and_requires_yes()` | The CLI honors its environment and requires confirmation. |

### `test_shader_organization.py` — 2 tests

| # | Test case | Purpose |
|---:|---|---|
| 1 | `test_standalone_shaders_are_in_dedicated_directories()` | Standalone shaders remain in their dedicated addon/demo directories. |
| 2 | `test_every_standalone_shader_is_referenced_and_resolves()` | Every standalone shader is referenced and resolves to a file. |

Sources: [`tests/test_purge_cache.py`](tests/test_purge_cache.py) and [`tests/test_shader_organization.py`](tests/test_shader_organization.py). Together with the gdUnit4 cases, this root inventory contains **36 cases**, plus the separate SceneTree smoke script.
