#!/usr/bin/env python3
"""Scan the OSM tile cache for `building=*` multipolygon relations.

These are buildings whose footprint is a relation (type=multipolygon) instead
of a plain closed way: stadiums, hospitals, schools, courtyarded blocks.
`osm.gd` only extrudes them since TWM v13 (see gen_twm relation handling).

Prints: total building relations, distribution of outer/inner rings, how many
carry `building:levels`/`height`, and examples (multi-outer / multi-inner).

Usage:
    python3 tools/osm_relations.py [tiles3d_dir]
    env OSM_TILES3D=<dir> python3 tools/osm_relations.py
"""
import glob
import os
import re
import sys
from collections import Counter

DEFAULT_TILES = os.path.expanduser(
    "~/.local/share/godot/app_userdata/godot-openstreetmap v4.1.2/tiles3d/osm")


def main():
    osmd = sys.argv[1] if len(sys.argv) > 1 else os.environ.get(
        "OSM_TILES3D", DEFAULT_TILES)
    outer_cnt = Counter()
    inner_cnt = Counter()
    multi_outer = []
    multi_inner = []
    bld_with_levels = 0
    bld_with_height = 0
    per_tile = Counter()
    bld_total = 0
    for f in sorted(glob.glob(os.path.join(osmd, "*.osm"))):
        s = open(f, encoding="utf-8", errors="replace").read()
        tile = os.path.basename(f).replace(".osm", "")
        for rid, body in re.findall(r'<relation id="(\d+)"[^>]*>(.*?)</relation>', s, re.S):
            tags = dict(re.findall(r'<tag k="([^"]+)" v="([^"]*)"', body))
            if "building" not in tags:
                continue
            bld_total += 1
            per_tile[tile] += 1
            members = re.findall(r'<member type="way" ref="(\d+)" role="(\w+)"/>', body)
            outers = [w for w, r in members if r == "outer"]
            inners = [w for w, r in members if r == "inner"]
            outer_cnt[len(outers)] += 1
            inner_cnt[len(inners)] += 1
            if "building:levels" in tags:
                bld_with_levels += 1
            if "height" in tags:
                bld_with_height += 1
            if len(outers) > 1 and len(multi_outer) < 8:
                multi_outer.append((rid, tags.get("building"), outers))
            if len(inners) > 2 and len(multi_inner) < 8:
                multi_inner.append((rid, tags.get("building"), len(inners)))
    print("relations building au total:", bld_total)
    print("distribution nb outer par relation:", dict(sorted(outer_cnt.items())))
    print("distribution nb inner par relation:", dict(sorted(inner_cnt.items())))
    print("avec building:levels:", bld_with_levels, "| avec height:", bld_with_height)
    print("exemples >1 outer:", multi_outer)
    print("exemples >2 inner:", multi_inner)
    top = per_tile.most_common(8)
    print("tuiles avec le plus de relations building:", top)


if __name__ == "__main__":
    main()
