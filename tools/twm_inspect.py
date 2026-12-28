#!/usr/bin/env python3
"""Inspect TWM files: the binary tile format produced by osm.gen_twm()

Reads either a single .twm file (verbose layout) or a whole tile directory
(summary table per tile). Layout (see tools/README.md):

    u16 id=7938 | u8 version
    u16 buildings      | per building: u8 height, u16 n, n x (f32,f32)
    u16 grasslands     | per ring: u16 n, n x (f32,f32)
    u16 water          | per ring: u16 n, n x (f32,f32)
    u16 parkings       | per ring: u16 n, n x (f32,f32)
    u16 sports         | per polygon: u8 surface, u16 n, n x (f32,f32)
    u16 roads          | per road: u8 lanes, u8 parking_aisle, u8 road_type,
                       |           u16 n, n x (f32,f32)
    u16 railways       | per railway: u8 class, u16 n, n x (f32,f32)
    u16 platforms      | per platform: u16 n, n x (f32,f32)
    4 x (u16 count, count x (f32,f32))   # railway stations, halts, tram stops,
                                         # catenary masts
    7 x (u16 count, count x (f32,f32))   # trees, rocks, post boxes, fountains,
                                         # bus stops, street lamps, benches

Usage:
    python3 tools/twm_inspect.py <tile.twm>          # verbose, one file
    python3 tools/twm_inspect.py --tiles <dir> [x y] # table for one tile or all
    env OSM_TILES3D=<dir> python3 tools/twm_inspect.py
"""
import glob
import os
import struct
import sys

DEFAULT_TILES = os.path.expanduser(
    "~/.local/share/godot/app_userdata/godot-openstreetmap v4.1.2/tiles3d")
TILE_SIZE = 256 * 156412.0 / (1 << 16)


def tile_dir():
    for a in sys.argv[1:]:
        if a != "--tiles" and not a.endswith(".twm"):
            return a
    return os.environ.get("OSM_TILES3D", DEFAULT_TILES)


def read_twm(path):
    """Parse a TWM file into a dict with named sections."""
    with open(path, "rb") as f:
        data = f.read()
    o = [struct.unpack("<HB", data[:3])[0], struct.unpack("<HB", data[:3])[1]]
    ident, version = o
    pos = 3

    def u16():
        nonlocal pos
        v = struct.unpack_from("<H", data, pos)[0]
        pos += 2
        return v

    def u8():
        nonlocal pos
        v = data[pos]
        pos += 1
        return v

    def f32():
        nonlocal pos
        v = struct.unpack_from("<f", data, pos)[0]
        pos += 4
        return v

    def rings():
        n = u16()
        res = []
        for _ in range(n):
            m = u16()
            res.append([(f32(), f32()) for _ in range(m)])
        return res

    buildings = []
    for _ in range(u16()):
        h = u8()
        buildings.append((h, [(f32(), f32()) for _ in range(u16())]))
    grasslands = rings()
    water = rings()
    parkings = rings()
    sports = []
    for _ in range(u16()):
        s = u8()
        sports.append((s, [(f32(), f32()) for _ in range(u16())]))
    roads = []
    for _ in range(u16()):
        lanes = u8()
        aisle = u8()
        road_type = u8()
        roads.append((lanes, aisle, road_type, [(f32(), f32()) for _ in range(u16())]))
    railways = []
    for _ in range(u16()):
        railway_class = u8()
        railways.append((railway_class, [(f32(), f32()) for _ in range(u16())]))
    platforms = rings()
    railway_points = []
    for _ in range(4):
        railway_points.append([(f32(), f32()) for _ in range(u16())])
    lists = []
    for _ in range(7):
        lists.append([(f32(), f32()) for _ in range(u16())])
    return {
        "id": ident, "version": version, "buildings": buildings,
        "grasslands": grasslands, "water": water, "parkings": parkings,
        "sports": sports, "roads": roads, "railways": railways,
        "platforms": platforms, "railway_points": railway_points, "lists": lists,
    }


def summary(d, zoom=16.0):
    n_bld = len(d["buildings"])
    big = max((len(p) for (_, p) in d["buildings"]), default=0)
    n_roads = len(d["roads"])
    n_sport = len(d["sports"])
    n_railways = len(d["railways"])
    n_platforms = len(d["platforms"])
    n_railway_points = [len(p) for p in d["railway_points"]]
    return n_bld, n_roads, n_sport, n_railways, n_platforms, n_railway_points, big, d["version"]


def main():
    args = sys.argv[1:]
    files = [a for a in args if a.endswith(".twm")]
    if files:
        for f in files:
            d = read_twm(f)
            print("=== %s" % f)
            print("  id=%d version=%d" % (d["id"], d["version"]))
            print("  buildings=%d grasslands=%d water=%d parkings=%d sports=%d roads=%d railways=%d platforms=%d railway_points=%s lists=%s" % (
                len(d["buildings"]), len(d["grasslands"]), len(d["water"]),
                len(d["parkings"]), len(d["sports"]), len(d["roads"]),
                len(d["railways"]), len(d["platforms"]),
                [len(x) for x in d["railway_points"]],
                [len(x) for x in d["lists"]]))
            for h, pts in sorted(d["buildings"], key=lambda b: -len(b[1]))[:5]:
                print("    bld h=%d npts=%d" % (h, len(pts)))
        return

    root = tile_dir()
    twd = os.path.join(root, "twm")
    rows = []
    for f in sorted(glob.glob(os.path.join(twd, "*.twm"))):
        d = read_twm(f)
        name = os.path.basename(f).replace(".twm", "")
        rows.append((name,) + summary(d))
    print("tile            ver  bld  roads sports railways platforms railwayPts(max) maxPts")
    for r in rows:
        name, n_bld, n_roads, n_sport, n_railways, n_platforms, n_railway_points, big, ver = r
        print("%-15s %4d %4d %5d %6d %8d %9d %17d %6d" % (
            name, ver, n_bld, n_roads, n_sport, n_railways, n_platforms,
            max(n_railway_points, default=0), big))
    print("\n%d tiles (dir %s)" % (len(rows), twd))


if __name__ == "__main__":
    main()
