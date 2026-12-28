#!/usr/bin/env python3
"""Check where `railway=tram` ways live in the OSM cache and the TWM of the
demo area.

The tramways are stored in the dedicated TWM `railways` section. This tool
also reports legacy matches in `roads` for cache-transition diagnostics.

Usage:
    python3 tools/check_tram.py [--tiles <dir>] [--version 18] [--zone x1 y1 x2 y2]
    env OSM_TILES3D=<dir> python3 tools/check_tram.py

Options:
    --version N   TWM version to expect (default 18)
    --zone ...    only report tram ways of tiles whose (x,y) is within the
                  given x1 y1 x2 y2 range; default = whole cache
"""
import glob
import math
import os
import re
import struct
import sys
from collections import Counter

DEFAULT_TILES = os.path.expanduser(
    "~/.local/share/godot/app_userdata/godot-openstreetmap v4.1.2/tiles3d")
ZOOM = 16
N = 1 << ZOOM
TILE_SIZE = 256 * 156412.0 / N  # ~611 m


def pos2tile(lon, lat):
    x = N * (lon / 360.0 + 0.5)
    a = lat * math.pi / 180.0
    y = N * (1 - (math.log(math.tan(a) + 1.0 / math.cos(a)) / math.pi)) * 0.5
    return x, y


def tile_xy(fname):
    m = re.search(r"tile_16_(\d+)_(\d+)\.osm$", fname)
    return (int(m.group(1)), int(m.group(2))) if m else None


def twm_rail(path):
    """Return (version, roads, railways) from a TWM file, or (None, None, None)."""
    b = open(path, "rb").read()
    o = 0
    def u16():
        nonlocal o
        v = struct.unpack_from("<H", b, o)[0]; o += 2; return v
    def u8():
        nonlocal o
        v = struct.unpack_from("<B", b, o)[0]; o += 1; return v
    def f():
        nonlocal o
        v = struct.unpack_from("<f", b, o)[0]; o += 4; return v
    u16(); ver = u8()
    for _ in range(u16()):  # buildings
        u8(); m = u16()
        for _ in range(m):
            f(); f()
    for _ in range(3):  # grasslands, water, parkings
        n = u16()
        for _ in range(n):
            m = u16()
            for _ in range(m):
                f(); f()
    for _ in range(u16()):  # sports
        u8(); m = u16()
        for _ in range(m):
            f(); f()
    nr = u16()
    roads = []
    for _ in range(nr):
        lanes = u8(); aisle = u8()
        road_type = u8()
        m = u16()
        pts = [(f(), f()) for _ in range(m)]
        roads.append((lanes, aisle, road_type, pts))
    railways = []
    for _ in range(u16()):
        railway_class = u8()
        m = u16()
        pts = [(f(), f()) for _ in range(m)]
        railways.append((railway_class, pts))
    for _ in range(u16()):  # railway platforms
        for _ in range(u16()):
            f(); f()
    for _ in range(4):  # railway stations, halts, tram stops, catenary masts
        for _ in range(u16()):
            f(); f()
    return ver, roads, railways


def osm_tram_ways(path):
    """Return [(way_id, [(lon, lat)...])] of railway=tram ways in a tile."""
    s = open(path, encoding="utf-8", errors="replace").read()
    nodes = {}
    for nid, lat, lon in re.findall(
            r'<node id="(\d+)"[^>]*\blat="([^"]+)"[^>]*\blon="([^"]+)"[^>]*/>', s):
        nodes[nid] = (float(lon), float(lat))
    ways = []
    for wid, tags in re.findall(r'<way id="(\d+)"[^>]*>(.*?)</way>', s, re.S):
        ts = dict(re.findall(r'<tag k="([^"]+)" v="([^"]*)"', tags))
        if ts.get("railway") == "tram":
            refs = re.findall(r'<nd ref="(\d+)"/>', tags)
            coords = [nodes[r] for r in refs if r in nodes]
            ways.append((wid, coords))
    return ways


def main():
    args = sys.argv[1:]
    root = DEFAULT_TILES
    if "--tiles" in args:
        i = args.index("--tiles")
        root = args[i + 1]
        del args[i:i + 2]
    expected = 18
    if "--version" in args:
        i = args.index("--version")
        expected = int(args[i + 1])
        del args[i:i + 2]
    zone = None
    if "--zone" in args:
        i = args.index("--zone")
        x1, y1, x2, y2 = map(int, args[i + 1:i + 5])
        zone = (x1, y1, x2, y2)
        del args[i:i + 5]
    osmd = os.path.join(root, "osm")
    twd = os.path.join(root, "twm")

    # --- global scan: railway tag values, tram ways, stops -----------------
    rail = Counter()
    tram_ways = []
    tram_tiles = set()
    shared_highway = []
    tram_stops = 0
    for f in sorted(glob.glob(os.path.join(osmd, "*.osm"))):
        xy = tile_xy(f)
        if zone and not (zone[0] <= xy[0] <= zone[2] and zone[1] <= xy[1] <= zone[3]):
            continue
        s = open(f, encoding="utf-8", errors="replace").read()
        for kind, wid, tags in re.findall(r'<(way|relation|node) id="(\d+)"[^>]*>(.*?)</\1>', s, re.S):
            ts = dict(re.findall(r'<tag k="([^"]+)" v="([^"]*)"', tags))
            rw = ts.get("railway")
            if rw:
                rail[rw] += 1
                if rw == "tram" and kind == "way":
                    ndn = len(re.findall(r"<nd ref=", tags))
                    tram_ways.append((wid, ndn, ts.get("electrified", ""),
                                      ts.get("gauge", ""), ts.get("name", ""),
                                      os.path.basename(f)))
                    tram_tiles.add(xy)
                    if "highway" in ts and len(shared_highway) < 6:
                        shared_highway.append((wid, ts.get("highway"), os.path.basename(f)))
            if kind == "node" and ts.get("railway") == "tram_stop":
                tram_stops += 1
    print("valeur de railway (cache %s): %s" % (root, dict(rail)))
    print("tram_stops (nodes):", tram_stops)
    print("ways railway=tram:", len(tram_ways))
    for wid, ndn, elec, gauge, name, file in sorted(tram_ways)[:15]:
        print("  way %s: %d nds electrified=%r gauge=%r name=%r [%s]"
              % (wid, ndn, elec, gauge, name, file))
    print("tuiles avec tram:", len(tram_tiles), "| ways tram ayant AUSSI highway=*:",
          len(shared_highway), shared_highway)

    # --- geometry check: tram ways in the TWM roads of those tiles ---------
    if not zone:
        zone = (min(x for x, _ in tram_tiles), min(y for _, y in tram_tiles),
                max(x for x, _ in tram_tiles), max(y for _, y in tram_tiles))
    print("\n--- correspondance OSM -> TWM roads (zone %d-%d / %d-%d, version attendue %d) ---"
          % (zone[0], zone[2], zone[1], zone[3], expected))
    for x, y in sorted(tram_tiles):
        p = os.path.join(twd, "tile_16_%d_%d.twm" % (x, y))
        if not os.path.exists(p):
            continue
        ver, roads, railways = twm_rail(p)
        if ver is None or ver != expected:
            print("tile %d_%d: PAS en v%d (v=%s) - ignoree" % (x, y, expected, ver))
            continue
        for wid, coords in osm_tram_ways(os.path.join(osmd, "tile_16_%d_%d.osm" % (x, y))):
            if len(coords) < 2:
                print("  tram way %s: trop peu de nodes (%d)" % (wid, len(coords)))
                continue
            loc = [((pos2tile(lon, lat)[0] - x) * TILE_SIZE,
                    (pos2tile(lon, lat)[1] - y) * TILE_SIZE) for lon, lat in coords]
            xs = [p[0] for p in loc]; ys = [p[1] for p in loc]
            match = None
            for ri, (lanes, aisle, road_type, pts) in enumerate(roads):
                if len(pts) == len(loc):
                    dd = sum(math.hypot(a[0]-b[0], a[1]-b[1]) for a, b in zip(pts, loc)) / len(pts)
                    if dd < 0.01:
                        match = ("exact", ri, lanes, aisle)
                        break
            if match is None:
                for ri, (railway_class, pts) in enumerate(railways):
                    if len(pts) == len(loc):
                        dd = sum(math.hypot(a[0]-b[0], a[1]-b[1]) for a, b in zip(pts, loc)) / len(pts)
                        if dd < 0.01:
                            match = ("exact in railways", ri, railway_class, 0)
                            break
            if match is None and loc:
                for ri, (lanes, aisle, road_type, pts) in enumerate(roads):
                    if pts and math.hypot(pts[0][0]-loc[0][0], pts[0][1]-loc[0][1]) < 0.01:
                        match = ("meme point de depart", ri, lanes, aisle)
                        break
                if match is None:
                    for ri, (railway_class, pts) in enumerate(railways):
                        if pts and math.hypot(pts[0][0]-loc[0][0], pts[0][1]-loc[0][1]) < 0.01:
                            match = ("meme point de depart en railways", ri, railway_class, 0)
                            break
            if match:
                print("  tile %d_%d tram way %s: %d pts x=[%.0f..%.0f] y=[%.0f..%.0f] -> TWM[%d] (%s, class_or_lanes=%d aisle=%d)"
                      % (x, y, wid, len(loc), min(xs), max(xs), min(ys), max(ys),
                         match[1], match[0], match[2], match[3]))
            else:
                crosses_tile = min(xs) < -0.5 or max(xs) > TILE_SIZE + 0.5 \
                    or min(ys) < -0.5 or max(ys) > TILE_SIZE + 0.5
                extra = " (way crosses tile boundary; source geometry is retained)" if crosses_tile else ""
                print("  tile %d_%d tram way %s: %d pts x=[%.0f..%.0f] y=[%.0f..%.0f] -> AUCUN match TWM%s"
                      % (x, y, wid, len(loc), min(xs), max(xs), min(ys), max(ys), extra))


if __name__ == "__main__":
    main()
