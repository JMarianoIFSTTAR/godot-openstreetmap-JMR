from pathlib import Path
import json
import re
import unittest

ADDON = Path(__file__).resolve().parents[2]
TESTING = ADDON / "testing"
RUNTIME_SUFFIXES = {".gd", ".tscn", ".tres", ".gdshader"}
RESOURCE_REFERENCE = re.compile(r"res://([A-Za-z0-9_./-]+)")
WIKI_REFERENCE = re.compile(
    r"^https://wiki\.openstreetmap\.org/wiki/(?:Key|Tag):[A-Za-z0-9_.:+=%-]+$"
)
WIKI_REGISTRY = ADDON / "osm_wiki_references.json"
WIKI_ENTRY_IDS = {
    "OSM-POINTS",
    "OSM-AREAS",
    "OSM-LINEAR",
    "OSM-CONVERT",
    "BUILDING-RENDER",
    "GROUND-DRAW",
    "ROAD-RENDER",
    "RAIL-RENDER",
}
ADDON_PREFIX = "addons/openstreetmap/"
SHARED_RUNTIME_RESOURCES = {
    "materials/house_wall.tres",
    "materials/mat_house_roof.tres",
    "shaders/house_wall.gdshader",
    "textures/244.jpg",
    "textures/244_norm.jpg",
    "textures/MarekCompositeWall00003.png",
    "textures/MarekCompositeWall00003_mask.png",
    "textures/MarekCompositeWall00003_nm.png",
    "textures/MarekCompositeWall00003_roughness.png",
    "textures/paper_albedo.png",
    "textures/tiles.png",
    "textures/water1.jpg",
    "textures/window.png",
}


class AddonSubprojectTest(unittest.TestCase):
    def test_runtime_references_stay_inside_subproject(self):
        external_references = []
        for path in ADDON.rglob("*"):
            if (
                not path.is_file()
                or path.suffix not in RUNTIME_SUFFIXES
                or TESTING in path.parents
            ):
                continue
            text = path.read_text(encoding="utf-8")
            for reference in RESOURCE_REFERENCE.findall(text):
                if not reference.startswith(ADDON_PREFIX):
                    external_references.append(
                        f"{path.relative_to(ADDON)} -> res://{reference}"
                    )
        self.assertEqual(external_references, [])

    def test_shared_runtime_resources_are_addon_local(self):
        for relative_path in sorted(SHARED_RUNTIME_RESOURCES):
            with self.subTest(resource=relative_path):
                self.assertTrue((ADDON / relative_path).is_file(), relative_path)

    def test_osm_wiki_reference_registry(self):
        data = json.loads(WIKI_REGISTRY.read_text(encoding="utf-8"))
        entries = data["entries"]
        ids = [entry["id"] for entry in entries]
        self.assertEqual(set(ids), WIKI_ENTRY_IDS)
        self.assertEqual(len(ids), len(set(ids)))

        rules = []
        for entry in entries:
            with self.subTest(entry=entry["id"]):
                self.assertTrue(entry["rules"])
                self.assertTrue(entry["references"])
                rules.extend(entry["rules"])
                for reference in entry["references"]:
                    self.assertRegex(reference, WIKI_REFERENCE)
        self.assertEqual(len(rules), len(set(rules)))

        expected_comments = {
            "global/osm.gd": {
                "OSM-CONVERT", "OSM-POINTS", "OSM-AREAS", "OSM-LINEAR"
            },
            "draw_ground.gd": {"GROUND-DRAW", "OSM-AREAS"},
            "roads_poly.gd": {"ROAD-RENDER", "OSM-LINEAR"},
            "buildings.gd": {"BUILDING-RENDER", "OSM-CONVERT"},
            "railways_poly.gd": {"RAIL-RENDER", "OSM-LINEAR"},
            "objects.gd": {"OSM-POINTS"},
            "object_positioning.gd": {"OSM-POINTS", "ROAD-RENDER"},
        }
        for relative_path, expected_ids in expected_comments.items():
            with self.subTest(script=relative_path):
                text = (ADDON / relative_path).read_text(encoding="utf-8")
                comments = re.findall(r"^## Wiki registry:\s*(.+)$", text, re.MULTILINE)
                actual_ids = {
                    item.strip().rstrip(".")
                    for comment in comments
                    for item in comment.split(",")
                }
                self.assertTrue(expected_ids <= actual_ids)


if __name__ == "__main__":
    unittest.main()
