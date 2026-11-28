# Godot RPG Character Controller

[![The character runs across the arena, rolls toward a training dummy and lands a three-hit sword combo.](docs/media/gameplay.gif)](https://godot.su/games/rpg-controller/)

[Play in the browser](https://godot.su/games/rpg-controller/) · [Русская версия](README_RUS.md)

An isometric character controller for RPGs and other 3D games. Move through a training arena, climb two ramps, drop from the upper deck and try a three-hit sword combo on the practice targets. The orthographic camera follows the player and walls fade when they obscure the character.

| Action | Keyboard and mouse |
| --- | --- |
| Move relative to the camera | W, A, S, D (also arrow keys in the browser) |
| Roll in the facing direction | Space |
| Sword attack | Left mouse button or J |
| Continue the combo | Press attack again during the current strike's combo window |

On a touchscreen, use the stick and the two action buttons. Strikes and rolls follow the character's facing direction. The camera tilt in the player scene is 30°.

## Run in Godot

Open `project.godot` in Godot 4.8 and press **F5**. The main scene is `scenes/main.tscn`. The GDScript controller in `scripts/player/player.gd` handles movement, falling, rolling and attacks. Animation tracks control hit detection and the timing of follow-up strikes. The repository includes the Windows x64 native gateway library.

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
