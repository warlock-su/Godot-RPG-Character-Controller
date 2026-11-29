# Godot RPG Character Controller

[![Using the on-screen stick and buttons, the character runs, rolls toward a training dummy, lands a three-hit sword combo, then aims a skill and places a cube.](docs/media/gameplay.gif)](https://godot.su/games/rpg-controller/)

[Play in the browser](https://godot.su/games/rpg-controller/) · [Русская версия](README_RUS.md)

An isometric character controller for RPGs and other 3D games. Move through a training arena, climb two ramps, drop from the upper deck and try a three-hit sword combo on the practice targets. The orthographic camera follows the player and walls fade when they obscure the character.

| Action | Keyboard and mouse |
| --- | --- |
| Move relative to the camera | W, A, S, D (also arrow keys in the browser) |
| Roll in the facing direction | Space |
| Sword attack | Left mouse button or J |
| Continue the combo | Press attack again during the current strike's combo window |

The on-screen controls are always visible in Godot and in the Three.js build. The left stick selects one of eight directions at full speed. On the right, the large sword button attacks and the smaller button above it rolls. Both actions follow the character's facing direction. You can hold the stick with one finger and use an action with another.

The three unlabelled utility buttons fire on press. Hold one of the three skill buttons to aim, then release to activate it or drag onto the **×** and release to cancel. Connect gameplay effects to the player's `utility_pressed(slot)` and `skill_requested(slot, aim)` signals. Slots are numbered 1–3 and the aim vector is in world space. The camera tilt in the player scene is 30°.

In the training arena, the three skill buttons form an arc around attack and roll. Drag to move a square footprint across the ground, then release to spawn a rotating cube there. The slots reach 3, 5 and 7 units and spawn cubes with sides of 1, 2 and 3 units respectively. A tap places the cube at your feet. Each cube shrinks until it disappears.

## Run in Godot

Open `project.godot` in Godot 4.8 and press **F5**. The main scene is `scenes/main.tscn`. The controller in `scripts/player/player.gd` runs the active state on each physics tick. Idle, walking, falling, rolling and attacking each have a script in `scripts/player/states/`. Animation tracks control hit detection and the timing of follow-up strikes. The repository includes the Windows x64 native gateway library.

To move the on-screen controls, open the [HUD scene](scenes/ui/mobile_controls.tscn) in the **2D** editor. Drag the individual controls inside `Landscape` (left frame) or `Portrait` (right frame). Each layout can be edited independently. Save the scene and press **F5** to try it. The Three.js preview reads the same scene on restart. Rebuild the standalone web game to include a saved layout change.

## Build for the web with Three.js

The browser runs Godot physics, input and animation in WebAssembly. A Rust GDExtension sends the camera, bone poses and world transforms to Three.js, which draws the game. The output is a static website that can be hosted in a subdirectory.

1. Install Git, Python 3.11+, Node.js with npm, Rust via rustup, and the **standard Godot 4.8 beta 3** editor. Use the matching standard Godot export templates. The published build uses Three.js 0.187.0 and Emscripten 6.0.12. [Godot 4.8 beta 3 downloads](https://github.com/godotengine/godot-builds/releases/tag/4.8-beta3) · [Emscripten SDK](https://emscripten.org/docs/getting_started/downloads.html)
2. In your emsdk directory, install and activate the SDK. These commands are for PowerShell. On Linux or macOS, use `./emsdk` and `source ./emsdk_env.sh`. Keep this shell open for the build.

   ```powershell
   .\emsdk.bat install 6.0.12
   .\emsdk.bat activate 6.0.12
   . .\emsdk_env.ps1
   rustup toolchain install nightly --profile minimal --component rust-src --target wasm32-unknown-emscripten
   ```

3. In the project root run the commands below, with the standard Godot executable on your PATH as `godot`. Alternatively, pass its full path using `--godot`. To use an unpacked template, add `--template "/path/to/web_dlink_nothreads_release.zip"`.

   ```sh
   python tools/build_web.py --godot godot --out dist
   python -m http.server 8000 --bind 127.0.0.1 --directory dist
   ```

4. Open the local game. For deployment, upload the **contents** of `dist/` together, preserving the `models/` tree. Serve `.wasm` as `application/wasm` and `.pck` as `application/octet-stream`. The build includes Apache MIME and compression settings in `.htaccess`. [Local game](http://127.0.0.1:8000/)

The build script fetches a pinned gateway revision, applies the project's input and rendering patch, bakes the arena geometry and exports a single-threaded game. Rust and npm dependency locks are in `addons/three_gateway/locks/`. The published build used Rust nightly 2026-11-25. The first build needs network access. [Gateway source](https://github.com/warlock-su/godot-theejs-gateway)

## Verification

After Godot imports the project, run the controller regression test. For the browser check, install Google Chrome and the Python Playwright package. The check loads the published game, disconnects the browser from the network and exercises movement, rolling and attacking.

```sh
godot --headless --path . --fixed-fps 60 --script tests/training_controller.gd
python -m pip install playwright
python tools/check_web.py http://127.0.0.1:8000/
```

## License and credits

The controller code and build tools are licensed under MIT. The demo features Styl Alice, retargeted Mixamo animations and arena textures from Kenney's Prototype Textures. Third-party assets and runtime components retain their respective licenses. [MIT license](LICENSE) · [Mixamo usage terms](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) · [Kenney Prototype Textures](https://kenney.nl/assets/prototype-textures)

© 2026 Godot Zavod · [godot.su](https://godot.su/) · [X](https://x.com/godotzavod) · [Reddit](https://www.reddit.com/user/GodotZavod/submitted/) · [Telegram](https://t.me/godotzavod)
