"""Check decoded game assets, including the sample across each loop boundary."""
from pathlib import Path
import subprocess

import numpy as np


def decode(path):
    data = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", path, "-ar", "48000", "-ac", "2", "-f", "f32le", "-"
    ])
    return np.frombuffer(data, dtype="<f").reshape(-1, 2)


assets = sorted(Path("flight/audio").glob("*.ogg"))
assert {path.stem for path in assets} == {
    "music", "halls", "abyss", "crystal", "air", "turn", "flip", "portal"
}
for path in assets:
    clip = decode(path)
    loop = "loop=true" in Path(str(path) + ".import").read_text()
    assert loop == (path.stem not in ["portal", "flip"])
    duration = len(clip) / 48000
    if path.stem == "music":
        assert abs(duration - 120) < .01
    assert np.max(np.abs(clip)) < 1
    power = np.mean(clip**2)
    assert power > 1e-6
    summary = f"{path.stem} {duration:.3f}s peak {np.abs(clip).max():.3f} RMS {10*np.log10(power):.1f} dBFS"
    if loop:
        diffs = np.abs(np.diff(clip, axis=0))
        jump = np.abs(clip[-1] - clip[0]).max()
        high = np.percentile(diffs, 99.9)
        seam = np.concatenate([clip[-4800:], clip[:4800]])
        level = 10 * np.log10(np.mean(seam**2) / power)
        print(f"{summary} seam {jump:.6f} p99.9 {high:.6f} seam level {level:+.2f} dB")
        assert jump < high and abs(level) < 12
    else:
        print(summary)
        assert np.abs(clip[[0, -1]]).max() < .001
