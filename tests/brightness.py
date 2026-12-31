"""Compare within-route display luma, keeping the two renderers frame-aligned."""
import sys
import numpy as np

frames = np.memmap(sys.argv[1], dtype=np.uint8, mode="r").reshape(3, 3, 120, 2, 360, 162, 3)
print("162x360 RGB8, 30 Hz, 120 frames per route. Linear weights on display RGB.")
print("Sharp = |delta Y| >= 32/255. Flicker = mean |Y[n] - (Y[n-1]+Y[n+1])/2|.")
print("Each pair is concept-04 / Soft. Frame delta = absolute change in mean Y.")
results = []
for world, name in enumerate(["Living Architecture", "Organic Abyss", "Geometric Labyrinth"]):
    for style, label in enumerate(["Lumina", "Iridescence", "Monolith"]):
        y = frames[world, style] @ np.array([.2126, .7152, .0722], dtype=np.float32)
        assert np.std(y, axis=(2, 3)).min() > 1
        sharp = (np.abs(np.diff(y, axis=0)) >= 32).mean(axis=(0, 2, 3)) * 100
        flicker = .5 * np.abs(np.diff(y, 2, axis=0)).mean(axis=(0, 2, 3))
        delta = np.abs(np.diff(y.mean(axis=(2, 3)), axis=0))
        results.append((sharp, flicker, delta))
        print(f"{name} / {label}  sharp % {sharp.round(3)}  flicker {flicker.round(2)}"
              f"  frame delta p95 {np.percentile(delta, 95, axis=0).round(2)}"
              f"  max {delta.max(axis=0).round(2)}")
sharp, flicker, delta = zip(*results)
for label, pair in [("Sharp %", np.mean(sharp, 0)), ("Flicker", np.mean(flicker, 0)),
                    ("Frame delta p95", np.percentile(np.vstack(delta), 95, axis=0)),
                    ("Frame delta max", np.max(np.vstack(delta), axis=0))]:
    print(f"{label} {pair[0]:.3f} -> {pair[1]:.3f}, reduction {100*(1-pair[1]/pair[0]):.2f}%")
if np.mean(sharp, 0)[1] > .7 * np.mean(sharp, 0)[0]:
    sys.exit("Sharp-change reduction below 30%")
