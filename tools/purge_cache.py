#!/usr/bin/env python3
"""Preview or remove the Godot OpenStreetMap tile cache.

Traceability: CACHE-PURGE.

The default target is the project's ``user://tiles3d`` directory on Linux.
Use ``--tiles`` or ``OSM_TILES3D`` to select another cache. The target's final
path component must be ``tiles3d`` and symbolic links are rejected.

Without ``--yes`` this tool only prints the action that would be performed.
"""

import argparse
import os
from pathlib import Path
import shutil

DEFAULT_TILES = Path.home() / ".local/share/godot/app_userdata/godot-openstreetmap v4.1.2/tiles3d"


class UnsafeCachePath(ValueError):
    """Raised when a path is not safe to treat as a tile cache."""


def default_tiles_dir() -> Path:
    """Return the environment override or the platform's default cache path."""
    return Path(os.environ.get("OSM_TILES3D", str(DEFAULT_TILES))).expanduser()


def _validated_cache_path(tiles_dir: Path) -> Path:
    raw_path = Path(tiles_dir).expanduser()
    if raw_path.is_symlink():
        raise UnsafeCachePath(f"Refusing symbolic link: {raw_path}")
    path = raw_path.resolve()
    if path.parent == path:
        raise UnsafeCachePath(f"Refusing filesystem root: {path}")
    if path == Path.home().resolve():
        raise UnsafeCachePath(f"Refusing home directory: {path}")
    if path.name != "tiles3d":
        raise UnsafeCachePath(
            f"Refusing path whose final component is not 'tiles3d': {path}"
        )
    if path.exists() and not path.is_dir():
        raise UnsafeCachePath(f"Cache path is not a directory: {path}")
    return path


def purge_cache(tiles_dir: Path, confirmed: bool = False) -> bool:
    """Remove a cache when confirmed; return whether a directory was removed."""
    path = _validated_cache_path(tiles_dir)
    if not path.exists():
        print(f"Cache not found: {path}")
        return False
    if not confirmed:
        print(f"Dry run: would remove {path}")
        return False
    shutil.rmtree(path)
    print(f"Removed {path}")
    return True


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(
        description="Preview or remove the OpenStreetMap tile cache."
    )
    parser.add_argument(
        "--tiles",
        type=Path,
        help="cache directory (default: OSM_TILES3D or the Godot user-data path)",
    )
    parser.add_argument(
        "--yes",
        action="store_true",
        help="actually remove the cache; without this flag, only preview the action",
    )
    args = parser.parse_args(argv)
    tiles_dir = args.tiles if args.tiles is not None else default_tiles_dir()
    try:
        purge_cache(tiles_dir, confirmed=args.yes)
    except (OSError, UnsafeCachePath) as error:
        parser.exit(1, f"error: {error}\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
