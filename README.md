<p align="center">
  <strong>English</strong> · <a href="README.ru.md">Русский</a> · <a href="#flight-guide">Guide</a> · <a href="#build-and-run">Build</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/media/descent.jpg">
    <img src="docs/media/descent.webp" width="100%" alt="Fractal Descent — a winged pilot gliding through a turquoise fractal city">
  </picture>
</p>

<h1 align="center">Fly inside a fractal</h1>

<p align="center">
  Aim for a speck of light in a distant wall. As you draw closer, the gap opens into a canyon.<br>
  Pick another point of light and see how deep you can go.
</p>

<p align="center">
  &nbsp;<a href="https://github.com/ArmanAirapetov/FractalDescent/releases/download/v0.6.0/FractalDescent-0.6.0-arm64.apk"><img src="docs/media/download-en.svg" width="264" alt="Download Fractal Descent for Android"></a>&nbsp;
  &nbsp;<a href="#trailer"><img src="docs/media/trailer-en.svg" width="264" alt="Watch the 21-second gameplay trailer"></a>&nbsp;
</p>

<p align="center">
  <strong>Free to play</strong> · Offline · No ads · No account<br>
  <a href="https://github.com/ArmanAirapetov/FractalDescent/releases/tag/v0.6.0">v0.6.0</a> · Android 7.0+ · ARM64 · 28.6 MiB
</p>

## Choose your first world

<p align="center">
  <img src="docs/media/architecture.webp" width="32%" alt="Living Architecture — white wings between teal towers">
  <img src="docs/media/abyss.webp" width="32%" alt="Organic Abyss — a pilot diving into a crimson reef">
  <img src="docs/media/labyrinth.webp" width="32%" alt="Geometric Labyrinth — a blue glider in a violet maze of cubes">
</p>

- **Living Architecture** · Skim the towers, then turn into a window and find another city inside.
- **Organic Abyss** · Weave between coral-like forms and follow the folds down into the red glow.
- **Geometric Labyrinth** · Line up a row of square openings and see how many you can thread in one glide.

See how [three visual styles](docs/styles.jpg) turn the same walls into glowing veins, shimmering pearl or carved stone.

## Trailer

Three flights in 21 seconds. Turn up the sound to hear the wind pick up as you dive.

https://github.com/user-attachments/assets/ee70e353-d625-4c1d-9efd-306a5ad62300

**New in 0.6.0** · [Compare the view at 8× with 0.5.2](https://github.com/ArmanAirapetov/FractalDescent/releases/download/v0.6.0/FractalDescent-0.6.0-Comparison.mp4) · [Watch three materials side by side](https://github.com/ArmanAirapetov/FractalDescent/releases/download/v0.6.0/FractalDescent-0.6.0-Styles.mp4)

## Drift or chase the gold

**Free flight** gives you all the time you want. Drag to steer, then lift your finger to coast. Swipe up with two fingers to reach **8×** or slide down to **hover**. As the wind dies down, listen to the ambient score and look around for your next opening.

**Landmark expedition** sends you looking for golden blooms. Get close to record one in your journal. Fly through its center to open a passage to another world.

![A golden bloom marks the way through a passage in Geometric Labyrinth](docs/media/expedition.webp)

<p align="center">
  <a href="https://github.com/ArmanAirapetov/FractalDescent/releases/download/v0.6.0/FractalDescent-0.6.0-arm64.apk"><strong>Download Fractal Descent for Android</strong></a> &nbsp;·&nbsp; <a href="https://github.com/ArmanAirapetov/FractalDescent/releases/tag/v0.6.0">Release notes and checksum</a>
</p>

## Flight guide

<details>
<summary><strong>Install on Android</strong></summary>

Download the [signed APK](https://github.com/ArmanAirapetov/FractalDescent/releases/download/v0.6.0/FractalDescent-0.6.0-arm64.apk) on a 64-bit ARM device running Android 7.0 or later. Open the file and follow the Android installation prompts.

If you installed 0.5.1 or 0.5.2 from GitHub Releases, choose **Update** to keep your journal and settings. Arman Airapetov signed all three releases with the same key. Android cannot install this APK over a debug build. Removing a debug build can erase its local data.

</details>

<details>
<summary><strong>Controls, speed and scale</strong></summary>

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

Speed controls apply to free flight. Each flight starts at 1×. To reach 8× in one gesture, swipe up with two fingers across about a third of the screen. Braking, flipping, and pausing preserve your chosen speed. The speed indicator fades after 1.5 seconds. At 8× a flip changes the flyer's pose without adding speed.

While hovering, you can look around as the flyer and lighting continue to animate. Pausing freezes the whole scene.

### How scale works

At 1×, your speed is 89% of the current distance to the nearest surface per second. The game recalculates that distance as you fly. You slow down in world coordinates as you approach a wall, while the perceived pace stays steady through turns and changes of scale. In recorded flights, **DEPTH** increases by one each time the view magnifies threefold.

Tap the book icon in **Landmark expedition** to replay a saved approach. Your journal stays on your device or in your browser profile.

</details>

<details>
<summary><strong>Visual styles, lighting, audio and graphics quality</strong></summary>

Choose **Lumina** (the default), **Iridescence**, or **Monolith** under **Visual style**. [Compare all three styles across the three worlds](docs/styles.jpg).

To compare them in flight, pause **Free flight** and select **Compare styles**. The buttons at the bottom change the material and lighting on the same frozen scene. Tap the scene to hide or show the controls. The play button resumes flight and the back arrow returns to the pause menu.

Open **Settings** from the main menu or pause screen. Tap the scene above the panel for a full-screen preview, then tap again to bring the panel back. **Reset** restores the defaults for the current tab.

- **Visual effects** offers **Calm** for matte surfaces, **Soft** for gentle lighting (the default), and **Living** for shifting colors and slow waves of light. Moving any of the nine sliders switches to **Custom**. Brightness and contrast are neutral at 50% and carry over when you switch presets.
- **Audio** lets you mute the game or adjust Master (70%), Music (35%), World ambience (60%), and Flight sounds (50%). In a browser, audio starts with your first interaction. The two-minute track plays continuously between chambers. Wind fades when you hover. Pausing lowers the music and ambience.
- **Graphics quality** is available in the main menu and on the pause screen. **Performance** and **Ultra** both target 60 FPS in free flight. Ultra spends more steps on long rays and resolves finer edges. Distant walls keep their color in both profiles, with no fog or distance fade.

The game saves visual style, quality, and effects separately on your device.

</details>

## Build and run

Open [flight/project.godot](flight/project.godot) in **Godot 4.7.2** and press **F5** to fly on desktop.

<details>
<summary><strong>Export for Android and the web</strong></summary>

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

</details>

<details>
<summary><strong>Tests, diagnostics and gameplay capture</strong></summary>

The [design notes](docs/design.md) cover geometry and flight controls. The [verification report](docs/verification.md) includes phone and browser measurements, scale transition tests, and known limitations. Both documents are in Russian.

```sh
scripts/build.sh benchmark            # Build an isolated 15-minute Android flight test in .tools/
scripts/test.sh                       # Simulate flights with isolated save data
scripts/continuity.sh                 # Compare 252 pairs of frames across scale changes
scripts/background.sh                 # Check distant silhouettes and visible walls against flight geometry
scripts/openings.sh                   # Check for untraced gaps over 45 seconds per world
scripts/visibility.sh                 # Check all three worlds against 0.5.2 and a 512-step reference at 8×
scripts/brightness.sh                 # Compare version 0.4 with Soft along identical rays
python3 tests/audio.py                # Check loop boundaries and audio peaks
node tests/browser.cjs                # Test the offline and hosted builds
FLIGHT_SPEEDS=1 node tests/browser.cjs # Test three worlds, five speeds, and two graphics profiles
FLIGHT_SPEEDS=1 FLIGHT_WINDOWS=4 node tests/browser.cjs # Hold 8× for four samples in each profile
```

The rendering tests require a GPU and a display. Visibility, brightness and audio analysis use Python 3 and NumPy. Audio analysis also needs FFmpeg. Browser tests use Playwright and Chromium with the local server running on port 8264.

### Recordings and screenshots

Video capture requires FFmpeg and a GPU. Allow about 6 GB of free space for a full capture. The still-image archive also requires `zip`.

```sh
scripts/horizon.sh --styles  # Record the three materials side by side as well
scripts/horizon.sh           # Render the same 8× route in 0.5.2 and 0.6.0 with game audio
scripts/comfort.sh           # Record the flight demo with audio and the lighting comparison
scripts/comfort.sh demo      # Record only the flight demo
scripts/comfort.sh effects   # Compare Calm, Soft, and Living
scripts/comparison.sh        # Record the style comparison and save nine full-resolution PNGs
scripts/comparison.sh stills # Save the PNGs and output/FractalDescent-Frames.zip
scripts/comparison.sh movie  # Record only the style comparison
scripts/descent.sh deep      # Record DeepDive without historical Git tags
scripts/descent.sh           # Compare versions 0.3 and 0.4 and record DeepDive
```

The visibility test and the 8× recording use the Git tag `v0.5.2`. If you have a separate copy of that version, run `scripts/visibility.sh /path/to/0.5.2/flight/reef.gdshader` or `scripts/horizon.sh /path/to/0.5.2/flight`.

The historical comparison in `scripts/descent.sh` needs the local tags `concept-03` and `concept-04`. The brightness test needs `concept-04`. These tags are absent from the public repository.

</details>

## Credits and licenses

Thanks to [@s_i_n_t_e_t_i_c_o](https://www.instagram.com/s_i_n_t_e_t_i_c_o/) and [@argentinox](https://www.instagram.com/argentinox/) for the videos that inspired me to make Fractal Descent.

[Credits](CREDITS.md) · [Godot Engine license](docs/GODOT.txt) · [Space Grotesk license](flight/fonts/OFL.txt)
