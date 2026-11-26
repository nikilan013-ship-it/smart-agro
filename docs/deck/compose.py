"""Builds the final walkthrough MP4 from frames/ + timeline.json + sounds.
Usage: python compose.py <output.mp4>"""
import json
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).parent
FF = (HERE.parent / "deck" / "ffpath.txt").read_text().strip()
out = pathlib.Path(sys.argv[1])
tl = json.loads((HERE / "timeline.json").read_text(encoding="utf-8"))
frames = tl["frames"]
end = tl["end"]

# 1. Video: variable-rate screencast frames -> constant 30 fps
lst = HERE / "frames.txt"
lines = []
for k, f in enumerate(frames):
    nxt = frames[k + 1]["t"] if k + 1 < len(frames) else end
    d = max(0.001, nxt - f["t"])
    lines.append(f"file 'frames/{f['name']}'\nduration {d:.3f}\n")
lines.append(f"file 'frames/{frames[-1]['name']}'\n")
lst.write_text("".join(lines), encoding="utf-8")
silent = HERE / "video_silent.mp4"
subprocess.run([FF, "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst),
                "-vf", "fps=30,format=yuv420p", "-c:v", "libx264", "-preset", "medium", "-crf", "18",
                str(silent)], check=True, cwd=HERE)

# 2. Audio: music bed + voice-over + taps + chimes + ring
inputs, filters, labels = [], [], []


def add(path, at, vol, name):
    inputs.extend(["-i", str(path)])
    idx = len(inputs) // 2 - 1
    ms = max(0, int(at * 1000))
    filters.append(f"[{idx}:a]aformat=sample_rates=44100:channel_layouts=stereo,volume={vol},adelay={ms}|{ms}[{name}]")
    labels.append(f"[{name}]")


add(HERE / "sfx" / "music.wav", 0, 0.30, "m")
steps = {s["i"]: s["at"] for s in tl["steps"]}
for i, at in steps.items():
    add(HERE / "vo" / f"{i:02d}.wav", at + 0.6, 1.0, f"v{i}")
for k, t in enumerate(tl["taps"]):
    add(HERE / "sfx" / "click.wav", t, 0.55, f"c{k}")
for k, t in enumerate(tl["chimes"]):
    add(HERE / "sfx" / "chime.wav", t, 0.45, f"h{k}")
if len(tl["ring"]) >= 2:
    a, b = tl["ring"][0], tl["ring"][1]
    t, k = a, 0
    while t < b - 0.3:
        add(HERE / "sfx" / "ring.wav", t, 0.5, f"r{k}")
        t += 3.0
        k += 1
fc = ";".join(filters) + ";" + "".join(labels) + f"amix=inputs={len(labels)}:normalize=0:dropout_transition=0,atrim=0:{end:.2f},afade=t=out:st={end - 2.5:.2f}:d=2.5[mix]"
audio = HERE / "audio.m4a"
subprocess.run([FF, "-y", "-loglevel", "error", *inputs, "-filter_complex", fc, "-map", "[mix]",
                "-c:a", "aac", "-b:a", "192k", str(audio)], check=True, cwd=HERE)

# 3. Mux
subprocess.run([FF, "-y", "-loglevel", "error", "-i", str(silent), "-i", str(audio), "-map", "0:v", "-map", "1:a",
                "-c:v", "copy", "-c:a", "copy", "-shortest", "-movflags", "+faststart", str(out)], check=True)
print("wrote", out)
