from pathlib import Path
import re
import unittest

ADDON = Path(__file__).resolve().parents[2]
TESTING = ADDON / "testing"
RUNTIME_SUFFIXES = {".gd", ".tscn", ".tres", ".gdshader"}
RESOURCE_REFERENCE = re.compile(r"res://([A-Za-z0-9_./-]+)")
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


if __name__ == "__main__":
    unittest.main()
