"""Build the standalone Three.js game using the project's patched gateway."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".godot" / "web-build"
GATEWAY = "https://github.com/warlock-su/godot-theejs-gateway.git"
REVISION = "3fb3d1588a18a8718b1eeb1eb41868be640d9557"
SCENE = "res://preview/rpg_preview.tscn"


def run(*args, cwd=None):
    subprocess.run(args, cwd=cwd, check=True)


def prepare_gateway(destination):
    mirror = CACHE / "gateway.git"
    if not mirror.exists():
        run("git", "clone", "--bare", GATEWAY, mirror)
    archive = destination / "gateway.zip"
    run("git", "-C", mirror, "archive", "--format=zip", "-o", archive, REVISION)
    with zipfile.ZipFile(archive) as source:
        source.extractall(destination)
    run("git", "apply", "--no-index", "--directory=assets",
        ROOT / "preview/gateway-controls.patch", cwd=destination)
    viewer_source = destination / "assets/viewer"
    shutil.copy2(ROOT / "preview/web_hud.js", viewer_source)
    shutil.copy2(ROOT / "assets/ui/controls.svg", viewer_source)


def build(args):
    CACHE.mkdir(parents=True, exist_ok=True)
    # The gateway and this patched crate use the same Cargo package name.
    os.environ["CARGO_TARGET_DIR"] = str(CACHE / "cargo")
    output = args.out.resolve()
    with tempfile.TemporaryDirectory(prefix="rpg-web-") as scratch:
        temp = Path(scratch)
        prepare_gateway(temp)
        sys.path.insert(0, str(temp / "scripts"))
        from dependencies import host, rust, viewer
        from gateway import export_web, import_project, publish_tree

        project = temp / "project"
        for folder in ("assets", "materials", "preview", "scenes", "scripts", "addons/three_gateway"):
            shutil.copytree(ROOT / folder, project / folder, ignore=shutil.ignore_patterns("~*", "*.tmp"))
        shutil.copy2(ROOT / "project.godot", project)
        addon = project / "addons/three_gateway"
        locks = addon / "locks"
        work = project / ".godot/three_gateway"
        work.mkdir(parents=True)
        system, arch = host()
        native_bin = addon / "bin" / f"{system}-{arch}"
        if not native_bin.exists():
            library, _ = rust(work, locks, update=False)
            native_bin.mkdir(parents=True)
            shutil.copy2(library, native_bin)
        viewer(work, locks, addon / "view", update=False)
        import_project(args.godot, project)
        run(args.godot, "--headless", "--path", project, SCENE, "--quit-after", "3")
        room = work / "rpg_room"
        if not (room / "floor.glb").is_file():
            raise RuntimeError("Godot did not bake the arena floor")

        site = temp / "site"
        # These dependencies are reached through GDScript rather than scene resource links.
        script_resources = [
            "res://preview/hit_burst.gd",
            "res://assets/effects/blade_material.tres",
            "res://assets/ui/controls.svg",
            "res://scenes/player/hit_sparks.tscn",
            "res://scripts/player/states/player_state.gd",
            "res://scripts/player/states/movement_state.gd",
        ]
        options = argparse.Namespace(out=site, template=args.template, scene=SCENE,
                                     web_lock=None, update=False, extra_resource=script_resources)
        export_web(project, work, args.godot, options)
        shutil.copytree(room, site / "models/preview/room")
        shutil.copy2(ROOT / "LICENSE", site / "PROJECT-LICENSE.txt")
        shutil.copy2(ROOT / "tools/apache-game.conf", site / ".htaccess")
        (site / ".gdignore").touch()
        (site / ".three-gateway.json").unlink()  # Recompute hashes after adding the room.
        output.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=output.parent, prefix=".rpg-publish-") as publication:
            staged = Path(publication) / "site"
            shutil.copytree(site, staged)
            publish_tree(staged, output)
    print(f"Static site ready in {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Standard Godot editor executable")
    parser.add_argument("--template", type=Path, help="Matching web_dlink_nothreads_release.zip")
    parser.add_argument("--out", type=Path, default=ROOT / "dist", help="Dedicated output directory")
    build(parser.parse_args())
