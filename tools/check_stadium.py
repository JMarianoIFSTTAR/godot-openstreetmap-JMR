#!/usr/bin/env python3
"""Locate where a multipolygon building ring ends up in the TWM cache.

Given a building way id (default: 138266077 = outer ring of the Stade du
Hainaut, relation 2464606), scan the OSM tiles for the way, compute the ring's
global centroid, find the tile that contains it, and list the TWM buildings of
that tile (plus neighbours) near the centroid. The extruded building should be
among the candidates.

Usage:
    python3 tools/check_stadium.py [--way <id>] [--rel <id>] [tiles3d_dir]
    env OSM_TILES3D=<dir> python3 tools/check_stadium.py
"""
import glob
import math
import os
import re
import struct
import sys

DEFAULT_TILES = os.path.expanduser(
    "~/.local/share/godot/app_userdata/godot-openstreetmap v4.1.2/tiles3d")
ZOOM = 16
N = 1 << ZOOM
TILE_SIZE = 256 * 156412.0 / N


def pos2tile(lon, lat):
    x = N * (lon / 360.0 + 0.5)
    a = lat * math.pi / 180.0
    y = N * (1 - (math.log(math.tan(a) + 1.0 / math.cos(a)) / math.pi)) * 0.5
    return x, y


def read_twm_buildings(path):
    data = open(path, "rb").read()
    pos = 3  # skip id + version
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
    version = data[1]
    blds = []
    for _ in range(u16()):
        h = u8()
        n = u16()
        pts = [(f32(), f32()) for _ in range(n)]
        blds.append((h, pts))
    return version, blds


def main():
    args = sys.argv[1:]
    way_id = "138266077"
    rel_id = "2464606"
    if "--way" in args:
        way_id = args[args.index("--way") + 1]
        args = args[:args.index("--way")] + args[args.index("--way") + 2:]
    if "--rel" in args:
        rel_id = args[args.index("--rel") + 1]
        args = args[:args.index("--rel")] + args[args.index("--rel") + 2:]
    root = args[0] if args else os.environ.get("OSM_TILES3D", DEFAULT_TILES)
    osmd = os.path.join(root, "osm")
    twd = os.path.join(root, "twm")

    # find the way and its nodes in any tile file
    ring_global = None
    for f in sorted(glob.glob(os.path.join(osmd, "*.osm"))):
        s = open(f, encoding="utf-8", errors="replace").read()
        wm = re.search(r'<way id="' + way_id + r'"[^>]*>(.*?)</way>', s, re.S)
        rel = re.search(r'<relation id="' + rel_id + r'"[^>]*>(.*?)</relation>', s, re.S)
        if wm:
            nodes = {}
            for m in re.finditer(r'<node id="(\d+)"[^>]*\blat="([^"]+)"[^>]*\blon="([^"]+)"/>', s):
                nodes[m.group(1)] = (float(m.group(3)), float(m.group(2)))
            refs = re.findall(r'<nd ref="(\d+)"/>', wm.group(1))
            ring = [pos2tile(*nodes[r]) for r in refs if r in nodes]
            if ring:
                ring_global = ring
                tags = re.findall(r'<tag k="([^"]+)" v="([^"]*)"/>', rel.group(1)) if rel else []
                print("way %s (%d pts) found in %s | relation %s tags %s" % (
                    way_id, len(ring), os.path.basename(f), rel_id, tags))
                break
    if not ring_global:
        print("way %s not found in any cached tile" % way_id)
        return

    cgx = sum(p[0] for p in ring_global) / len(ring_global)
    cgy = sum(p[1] for p in ring_global) / len(ring_global)
    tx, ty = int(math.floor(cgx)), int(math.floor(cgy))
    print("ring global centroid (tile coords): (%.3f, %.3f) -> tile %d_%d" % (cgx, cgy, tx, ty))

    area = 0.0
    for p1, p2 in zip(ring_global, ring_global[1:] + ring_global[:1]):
        area += p1[0] * p2[1] - p1[1] * p2[0]
    area = abs(0.5 * area) * TILE_SIZE * TILE_SIZE / 1.0  # ~m^2 per unit scale
    fallback_h = int(math.floor(0.75 * math.sqrt(math.sqrt(abs(
        sum(p1[0] * p2[1] - p1[1] * p2[0] for p1, p2 in zip(ring_global, ring_global[1:] + ring_global[:1])) / 2) * TILE_SIZE * TILE_SIZE))))
    print("computed 'area' fallback height would be: %d" % fallback_h)

    print("candidate extruded buildings near the centroid (same tile + neighbours):")
    for ax in (tx - 1, tx, tx + 1):
        for ay in (ty - 1, ty, ty + 1):
            p = os.path.join(twd, "tile_16_%d_%d.twm" % (ax, ay))
            if not os.path.exists(p):
                continue
            version, blds = read_twm_buildings(p)
            lx = (cgx - ax) * TILE_SIZE
            ly = (cgy - ay) * TILE_SIZE
            hits = []
            for h, pts in blds:
                n = len(pts)
                bcx = sum(q[0] for q in pts) / n
                bcy = sum(q[1] for q in pts) / n
                d = math.hypot(lx - bcx, ly - bcy)
                if d <= 60:
                    hits.append((round(d, 1), h, n, round(bcx), round(bcy)))
            if hits:
                print("  [%d_%d v%d]" % (ax, ay, version))
                for row in sorted(hits)[:6]:
                    print("      d=%s h=%d npts=%d centroid=(%s,%s)" % row)


if __name__ == "__main__":
    main()
