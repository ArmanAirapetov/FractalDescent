"""Count changes in ray visibility where the reference surface stays visible."""
import sys
import numpy as np

data = np.memmap(sys.argv[1], dtype=np.uint8, mode="r").reshape(3, 2, 420, 3, -1, 3)
losses = np.zeros(2, dtype=int)
for world, name in enumerate(("Living Architecture", "Organic Abyss", "Geometric Labyrinth")):
    for profile, label in enumerate(("Performance", "Ultra")):
        pairs = data[world, profile]
        baseline, current, reference = np.moveaxis(pairs, 1, 0)
        # The diagonal motion of an edge can expose real sky. Only consider
        # pixels for which both reference frames see a similarly distant wall.
        wall = (reference[..., 0] > 128) & (reference[..., 2] >= 220)
        change = np.abs(np.diff(reference[..., 1].astype(np.int16), axis=0))
        steady = wall[1:] & wall[:-1] & (change <= 5)
        assert steady.sum() > 10000
        switches = []
        visible_depth = []
        missed = []
        wrong_depth = []
        for frames in (baseline, current):
            hit = frames[..., 0] > 128
            assert hit.any() and frames[..., 2].max() > 200
            switches.append(np.count_nonzero(steady & (hit[1:] != hit[:-1])))
            # A completely empty frame would have zero switches, too.
            missed.append(np.count_nonzero(wall & ~hit))
            # Check range as well as coverage. Painting a uniform wall over
            # the sky could remove every switch and still fail this check.
            delta = np.abs(frames[..., 1].astype(np.int16) - reference[..., 1])
            wrong_depth.append(np.count_nonzero(wall & (delta > 3)) / wall.sum())
            visible = hit & (frames[..., 2] >= 128)
            code = np.percentile(frames[..., 1][visible], 99)
            visible_depth.append(round(2 ** (code * 20 / 255) - 1, 2))
        losses += switches
        print(name, label, "reference pairs", steady.sum(), "wall/sky switches", *switches)
        print("  missing walls", *missed, "visible depth p99", *visible_depth)
        print("  depth disagreement / reference wall", *(round(x, 6) for x in wrong_depth))
        if wrong_depth[1] > .01:
            sys.exit(f"Excessive disagreement with conservative tracing in {name} / {label}")
        if missed[1] > missed[0] or switches[1] > .30 * switches[0]:
            sys.exit(f"Visibility regression in {name} / {label}")
        if visible_depth[1] < 2 * visible_depth[0]:
            sys.exit(f"Expected twice the visible depth in {name} / {label}")
if losses[0] == 0 or losses[1] > .30 * losses[0]:
    sys.exit("Expected at least 70% fewer spurious wall/sky switches at 8x")
print("0.5.2 / current", *losses, "reduction %.2f%%" % (100 * (1 - losses[1] / losses[0])))
