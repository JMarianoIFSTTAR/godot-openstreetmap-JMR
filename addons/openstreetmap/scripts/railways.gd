# railways.gd – Simple Railway Renderer
# ----------------------------------------------------------
# This script reads the railway data that has been parsed by the
# OSM conversion pipeline (see `global/osm.gd`). It creates a visual
# representation of each railway line using an `ImmediateGeometry`
# node with a distinct material so that tracks are clearly separate
# from roads in the demos.
#
# Usage:
#   1. Add a `Node3D` (or any Spatial node) to the scene where you want
#      the railways to appear (e.g. as a child of the main map node).
#   2. Attach this script to that node.
#   3. Ensure that the global OSM autoload (`osm`) is present – the script
#      accesses `osm.data.railways`.
#   4. The script will automatically generate `ImmediateGeometry`
#      children, one per railway class (rail, light_rail, subway, tram,
#      narrow_gauge).
#
# The rendering is deliberately lightweight: it draws only thin lines
# with a predefined `railway_material.tres`. If you need a more complex
# 3‑D track (sleepers, ballast, etc.) you can replace the ImmediateGeometry
# logic with a MeshInstance3D built from a MeshGenerator.
# ----------------------------------------------------------

extends Node3D

# Path to the material used for railway lines. The material is a
# StandardMaterial3D with a bright cyan‑ish colour to stand out from the
# road colours.
const RAILWAY_MATERIAL_PATH = "res://addons/openstreetmap/materials/railway_material.tres"

# Mapping of railway class IDs (as stored in `osm.data.railways`) to a
# human‑readable name. The IDs are defined in `osm.gd` (`RAILWAY_RAIL = 1`,
# `RAILWAY_LIGHT_RAIL = 2`, …).
var railway_class_names = {
    1: "rail",
    2: "light_rail",
    3: "subway",
    4: "tram",
    5: "narrow_gauge"
}

func _ready():
    # Load the material once; it will be shared by all line geometries.
    var rail_material = load(RAILWAY_MATERIAL_PATH)
    if rail_material == null:
        push_error("Railway material not found at %s" % RAILWAY_MATERIAL_PATH)
        return

    # Ensure the global OSM autoload exists.
    if not Engine.has_singleton("osm"):
        push_error("OSM autoload not found; cannot render railways.")
        return
    var osm = Engine.get_singleton("osm")

    # Expected structure: osm.data.railways is an Array of dictionaries
    # each containing `class_id` (int) and `points` (Array of Vector3).
    if not osm.data.has("railways"):
        push_warning("No railway data available in osm.data.")
        return
    var railways = osm.data["railways"]

    # Group points by class for separate geometry nodes.
    var class_to_points = {}
    for rail in railways:
        var cid = rail.get("class_id", 0)
        var pts = rail.get("points", [])
        if not class_to_points.has(cid):
            class_to_points[cid] = []
        class_to_points[cid].append_array(pts)

    # Create an ImmediateGeometry node per railway class.
    for cid in class_to_points.keys():
        var ig = ImmediateGeometry.new()
        ig.name = "Railway_%s" % railway_class_names.get(cid, "unknown")
        ig.material_override = rail_material
        add_child(ig)
        ig.begin(Mesh.PRIMITIVE_LINE_STRIP)
        var pts = class_to_points[cid]
        for p in pts:
            # Ensure the point is a Vector3; OSM data may store as Array.
            var v = p if p is Vector3 else Vector3(p[0], p[1], p[2])
            ig.add_vertex(v)
        ig.end()

    # Optional: log summary.
    print("Rendered %d railway classes with total %d lines" % [class_to_points.size(), railways.size()])
