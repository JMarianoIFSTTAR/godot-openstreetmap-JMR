from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[2]
RESOURCE_ROOTS = (ROOT / "addons/openstreetmap", ROOT / "openstreetmap_demos")
EXPECTED_SHADERS = {
    "addons/openstreetmap/shaders/details_particles.gdshader",
    "addons/openstreetmap/shaders/shader_ground_splat_nm.gdshader",
    "openstreetmap_demos/shaders/ground.gdshader",
    "openstreetmap_demos/shaders/osm_ground.gdshader",
    "addons/openstreetmap/shaders/house_wall.gdshader",
    "openstreetmap_demos/shaders/mat_building_wall.gdshader",
}
SHADER_REFERENCE = re.compile(r'\[ext_resource type="Shader" path="([^"]+)"')


def shader_references():
    references = set()
    for resource_root in RESOURCE_ROOTS:
        for path in resource_root.rglob("*"):
            if path.suffix not in {".tscn", ".tres"}:
                continue
            for resource_path in SHADER_REFERENCE.findall(path.read_text(encoding="utf-8")):
                references.add(resource_path.removeprefix("res://"))
    return references


class ShaderOrganizationTest(unittest.TestCase):
    def test_standalone_shaders_are_in_dedicated_directories(self):
        actual = {
            path.relative_to(ROOT).as_posix()
            for resource_root in RESOURCE_ROOTS
            for path in resource_root.rglob("*.gdshader")
        }
        self.assertEqual(actual, EXPECTED_SHADERS)

    def test_every_standalone_shader_is_referenced_and_resolves(self):
        references = shader_references()
        self.assertEqual(references, EXPECTED_SHADERS)
        for relative_path in references:
            self.assertTrue((ROOT / relative_path).is_file(), relative_path)


if __name__ == "__main__":
    unittest.main()
