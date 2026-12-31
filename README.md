# Fractal Descent

**English** · [Русский](README.ru.md)

Fly through a 3D fractal. Pick a tiny opening in a distant wall, steer toward it, and let go. As you get closer, that opening can grow to fill the screen and reveal another world of passages.

Thanks to [@s_i_n_t_e_t_i_c_o](https://www.instagram.com/s_i_n_t_e_t_i_c_o/) and [@argentinox](https://www.instagram.com/argentinox/) for the videos that inspired me to make Fractal Descent. [Credits](CREDITS.md)

## Play

Open [flight/project.godot](flight/project.godot) in **Godot 4.7.2** and press **F5**. For Android or a browser, see [Build and run](#build-and-run).

Choose **Living Architecture**, **Organic Abyss**, or **Geometric Labyrinth**, then select a flyer and a mode.

- **Free flight** lets you explore at your own pace, with no objectives or time limit. Start here to get a feel for steering and scale.
- **Landmark expedition** gives you landmarks to discover. Approach a bloom to record it in your journal, then fly through its center to open a golden passage to another world. Use the book icon to return to the start of a saved route. The journal stays on your device or in your browser profile.

## What's new in 0.5.1

Passages in Living Architecture and Geometric Labyrinth now stay open at a distance. This fixes walls that appeared solid until you flew up to them.

Free flight now goes up to **8×**. To go from 1× to 8× in one gesture, swipe up with two fingers over roughly a third of the screen height.

## Controls

| Action | Touch or mouse | Keyboard |
| --- | --- | --- |
| Steer | Drag anywhere | Arrow keys |
| Coast on your current heading | Release | Release the arrow keys |
| Set speed from 0 to 8× | Swipe up or down with two fingers, then lift both. Or scroll the mouse wheel. | `+` or `-` in steps of 0.25× |
| Hover and look around | Swipe down with two fingers until **HOVER** appears. Lift both, then drag with one finger. | `0`, then arrow keys |
| Return to 1× | Set 1× with two fingers or the wheel | `R` |
| Brake temporarily | Hold still for a quarter of a second, then drag to steer while braking | Hold `Shift` |
| Flip for a short boost | Tap or click | `Space` |
| Change visual style | Choose **Visual style** in the main menu or **Compare styles** while paused | `1`, `2`, or `3` in the menu, in free flight, or while paused |
| Pause | Tap the pause icon at the top right or use Android's Back button | `P` or `Esc` |

Speed controls apply to free flight. Each flight starts at 1×. Braking, flipping, and pausing preserve your chosen speed. The speed indicator fades after 1.5 seconds. At 8× a flip changes the flyer's pose without adding speed.

While hovering, you can look around as the flyer and lighting continue to animate. Pausing freezes the whole scene.

### How scale works

At 1×, your speed is 89% of the current distance to the nearest surface per second. The game recalculates that distance as you fly. You slow down in world coordinates as you approach a wall, while the perceived pace stays steady through turns and changes of scale. In recorded flights, **DEPTH** increases by one each time the view magnifies threefold.

## Visual styles and settings

Choose **Lumina** (the default), **Iridescence**, or **Monolith** under **Visual style**. [Compare all three styles across the three worlds](docs/styles.jpg).

To compare them in flight, pause **Free flight** and select **Compare styles**. The buttons at the bottom change the material and lighting on the same frozen scene. Tap the scene to hide or show the controls. The play button resumes flight and the back arrow returns to the pause menu.

Open **Settings** from the main menu or pause screen. Tap the scene above the panel for a full-screen preview, then tap again to bring the panel back. **Reset** restores the defaults for the current tab.

- **Visual effects** offers **Calm** for matte surfaces, **Soft** for gentle lighting (the default), and **Living** for shifting colors and slow waves of light. Moving any of the nine sliders switches to **Custom**. Brightness and contrast are neutral at 50% and carry over when you switch presets.
- **Audio** lets you mute the game or adjust Master (70%), Music (35%), World ambience (60%), and Flight sounds (50%). In a browser, audio starts with your first interaction. The two-minute track plays continuously between chambers. Wind fades when you hover. Pausing lowers the music and ambience.
- **Graphics quality** is available in the main menu and on the pause screen. **Performance** targets 60 FPS. **Ultra** renders finer detail and targets 30 FPS.

The game saves visual style, quality, and effects separately on your device.

## Build and run

Install the matching Godot 4.7.2 export templates. Run the scripts from the repository root with `godot` on your path. The build script keeps its Godot settings in `.tools/config`, separate from your editor settings.

### Android

Use JDK 17, the Android SDK with platform-tools and build-tools, and a debug keystore at `~/.android/debug.keystore`. Set `FLIGHT_JAVA` and `FLIGHT_SDK` to override the default JDK and SDK paths.

```sh
scripts/build.sh android   # Build the ARM64 debug APK at output/FractalDescent.apk
scripts/deploy.sh          # Install over USB with ADB and launch, keeping saved data
adb -d logcat -s godot     # View engine logs from the connected device
```

### Web

Install Node.js for the standalone HTML build and `zip` for the web archive. Run `scripts/build.sh web` for web only, or `scripts/build.sh` to build both Android and web.

- **Offline** — Open `output/FractalDescent.html` in Chromium with hardware acceleration enabled. The file contains the entire game.
- **Hosted** — Extract `output/FractalDescent-Web.zip` into a single directory on your server. Serve `.wasm` files as `application/wasm`. Use HTTPS or localhost for audio.

The browser needs WebGL 2, WebAssembly, DecompressionStream, and AudioWorklet. To try the hosted build locally, run the following command and open [localhost on port 8264](http://127.0.0.1:8264/).

```sh
python3 -m http.server 8264 --bind 127.0.0.1 --directory output/web
```

## Tests and diagnostics

The [design notes](docs/design.md) cover geometry and flight controls. The [verification report](docs/verification.md) includes phone and browser measurements, scale transition tests, and known limitations. Both documents are in Russian.

```sh
scripts/test.sh                       # Simulate flights with isolated save data
scripts/continuity.sh                 # Compare 252 pairs of frames across scale changes
scripts/background.sh                 # Check distant silhouettes and visible walls against flight geometry
scripts/brightness.sh                 # Compare version 0.4 with Soft along identical rays
python3 tests/audio.py                # Check loop boundaries and audio peaks
node tests/browser.cjs                # Test the offline and hosted builds
FLIGHT_SPEEDS=1 node tests/browser.cjs # Test three worlds, five speeds, and two graphics profiles
```

The rendering tests require a GPU and a display. Brightness and audio analysis use Python 3 and NumPy. Audio analysis also needs FFmpeg. Browser tests use Playwright and Chromium with the local server running on port 8264.

### Recordings and screenshots

Video capture requires FFmpeg and a GPU. Allow about 6 GB of free space for a full capture. The still-image archive also requires `zip`.

```sh
scripts/comfort.sh           # Record the flight demo with audio and the lighting comparison
scripts/comfort.sh demo      # Record only the flight demo
scripts/comfort.sh effects   # Compare Calm, Soft, and Living
scripts/comparison.sh        # Record the style comparison and save nine full-resolution PNGs
scripts/comparison.sh stills # Save the PNGs and output/FractalDescent-Frames.zip
scripts/comparison.sh movie  # Record only the style comparison
scripts/descent.sh deep      # Record DeepDive without historical Git tags
scripts/descent.sh           # Compare versions 0.3 and 0.4 and record DeepDive
```

The historical comparison in `scripts/descent.sh` needs the local tags `concept-03` and `concept-04`. The brightness test needs `concept-04`. These tags are absent from the public repository.

## Credits and licenses

See [Credits](CREDITS.md) for the artists who inspired the game. Fractal Descent uses [Godot Engine](docs/GODOT.txt) and the [Space Grotesk typeface](flight/fonts/OFL.txt).
