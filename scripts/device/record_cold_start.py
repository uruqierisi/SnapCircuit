"""Records SNAP CIRCUIT cold starts on a physical Android phone (D-062).

Each run:
  1. force-stops the *isolated test app* so the next launch is a cold start;
  2. goes to the launcher, starts `screenrecord`, finds the
     "SNAP CIRCUIT TEST" launcher icon with uiautomator and taps it (or, if
     the icon is not on the visible launcher page, sends the launcher intent);
  3. records until Home is up, then pulls the video;
  4. reads the system's "Displayed" time (process start to first frame).

Safety (D-057): only `com.elevateurbox.snapcircuit.test` is ever touched.
The script never uninstalls, never clears data and never changes settings.

Usage:
  python scripts/device/record_cold_start.py --device 97dc1f89 \
      --apk build/evidence/startup/snapcircuit-test-release.apk \
      --out build/evidence/startup --runs 3
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from pathlib import Path

PKG = "com.elevateurbox.snapcircuit.test"
ACTIVITY = f"{PKG}/com.elevateurbox.snapcircuit.MainActivity"
LABEL = "SNAP CIRCUIT TEST"
RECORD_SECONDS = 9
ADB = "adb"
SCRCPY: str | None = None

assert PKG.endswith(".test"), "only the isolated test app may be used"


def adb(device: str, *args: str, check: bool = True) -> str:
    result = subprocess.run(
        [ADB, "-s", device, *args],
        capture_output=True,
        text=True,
        check=False,
    )
    if check and result.returncode != 0:
        raise RuntimeError(f"adb {' '.join(args)} failed: {result.stderr}")
    return result.stdout


def wake(device: str) -> None:
    adb(device, "shell", "input", "keyevent", "KEYCODE_WAKEUP")


def find_icon(device: str) -> tuple[int, int] | None:
    adb(device, "shell", "uiautomator", "dump", "/sdcard/snap_ui.xml", check=False)
    xml = adb(device, "shell", "cat", "/sdcard/snap_ui.xml", check=False)
    adb(device, "shell", "rm", "-f", "/sdcard/snap_ui.xml", check=False)
    start = xml.find("<?xml")
    if start < 0:
        return None
    root = ET.fromstring(xml[start:])
    for node in root.iter("node"):
        text = node.get("text") or node.get("content-desc") or ""
        if text.strip().upper() == LABEL:
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds", ""))
            if m:
                x1, y1, x2, y2 = map(int, m.groups())
                return (x1 + x2) // 2, (y1 + y2) // 2
    return None


def displayed_ms(log: str) -> int | None:
    m = re.search(
        rf"Displayed {re.escape(PKG)}/\S+: \+(?:(\d+)s)?(\d+)ms", log
    )
    if not m:
        return None
    return int(m.group(1) or 0) * 1000 + int(m.group(2))


def classify(path: Path) -> str:
    """One recorded frame: white (a flash), navy (startup ground), home
    (the green PLAY button is visible) or other (launcher, intro art)."""
    from PIL import Image  # only needed for analysis

    im = Image.open(path).convert("RGB").resize((90, 200))
    px = list(im.getdata())
    n = len(px)
    white = sum(1 for r, g, b in px if r > 225 and g > 225 and b > 225) / n
    navy = sum(1 for r, g, b in px if r < 40 and g < 50 and 15 < b < 75) / n
    green = sum(1 for r, g, b in px if g > 140 and r < 110 and b < 130) / n
    if green > 0.02:
        return "home"
    if white > 0.6:
        return "white"
    if navy > 0.7:
        return "navy"
    return "other"


def white_bar(path: Path) -> bool:
    """True when the system navigation bar (bottom 3 % of the screen) is
    mostly white: a light flash a full-screen check would miss."""
    from PIL import Image

    im = Image.open(path).convert("RGB")
    w, h = im.size
    strip = im.crop((0, int(h * 0.97), w, h)).resize((60, 4))
    px = list(strip.getdata())
    return sum(1 for r, g, b in px if min(r, g, b) > 200) / len(px) > 0.5


def analyse(video: Path, ffmpeg: str, fps: int = 30) -> dict:
    """Timeline of a recording, read from its frames. The recorder's frame
    rate only bounds timing precision (1/fps); it says nothing about the
    app's rendering performance."""
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(
            [ffmpeg, "-loglevel", "error", "-i", str(video), "-vf",
             f"fps={fps}", str(Path(tmp) / "f_%04d.png")],
            check=True,
        )
        frames = sorted(Path(tmp).glob("f_*.png"))
        kinds = [classify(f) for f in frames]
        bars = [white_bar(f) for f in frames]
    # The tap happens 0.8 s (screenrecord) or ~2 s (scrcpy) into the video.
    first_navy = next((i for i, k in enumerate(kinds) if k == "navy"), None)
    first_home = next((i for i, k in enumerate(kinds) if k == "home"), None)
    after = kinds[first_navy:first_home] if first_navy is not None else []
    return {
        "frames": len(kinds),
        "fps": fps,
        "launch_to_home_ms": (
            round((first_home - first_navy) * 1000 / fps)
            if first_navy is not None and first_home is not None
            else None
        ),
        "white_frames_during_startup": after.count("white"),
        "white_nav_bar_frames_during_startup": sum(
            bars[first_navy:first_home] if first_navy is not None else []
        ),
        "sequence": "".join(
            {"navy": "N", "home": "H", "white": "W", "other": "o"}[k]
            for k in kinds
        ),
    }


def run_once(device: str, out: Path, index: int) -> dict:
    wake(device)
    adb(device, "shell", "am", "force-stop", PKG)
    adb(device, "shell", "input", "keyevent", "KEYCODE_HOME")
    time.sleep(1.5)
    icon = find_icon(device)
    if icon is None:
        # Not on the first page: swipe through the next home pages. Only
        # the exact TEST label is ever matched, never the player's app.
        m = re.search(r"(\d+)x(\d+)", adb(device, "shell", "wm", "size"))
        w, h = (int(m.group(1)), int(m.group(2))) if m else (1080, 2400)
        for _ in range(4):
            adb(device, "shell", "input", "swipe", str(w * 83 // 100),
                str(h // 2), str(w * 14 // 100), str(h // 2), "200", check=False)
            time.sleep(1.2)
            icon = find_icon(device)
            if icon:
                break
    adb(device, "logcat", "-c", check=False)
    local = out / f"cold_start_{index}.mp4"
    if SCRCPY:
        # ColorOS blocks `screenrecord` for the shell user; scrcpy streams
        # the real display to the PC and writes the file there.
        recorder = subprocess.Popen(
            [
                SCRCPY, "-s", device, "--no-window", "--no-audio",
                "--record", str(local), "--time-limit", str(RECORD_SECONDS),
                "--max-fps", "60",
            ],
            env={**os.environ, "ADB": ADB},
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        time.sleep(2.0)  # scrcpy needs longer to start capturing
    else:
        remote = f"/sdcard/snap_cold_start_{index}.mp4"
        recorder = subprocess.Popen(
            [
                ADB, "-s", device, "shell", "screenrecord",
                "--time-limit", str(RECORD_SECONDS), "--bit-rate", "12000000",
                remote,
            ]
        )
        time.sleep(0.8)  # let the recorder show the launcher first
    tapped_at = time.time()
    if icon:
        adb(device, "shell", "input", "tap", str(icon[0]), str(icon[1]))
        how = "launcher icon tap"
    else:
        adb(device, "shell", "am", "start", "-n", ACTIVITY)
        how = "launcher intent (icon not on the visible page)"
    recorder.wait()
    if not SCRCPY:
        adb(device, "pull", remote, str(local))
        adb(device, "shell", "rm", "-f", remote, check=False)
    log = adb(device, "logcat", "-d", "-s", "ActivityTaskManager:I", check=False)
    return {
        "run": index,
        "launch": how,
        "icon": icon,
        "displayed_ms": displayed_ms(log),
        "video": local.name,
        "tap_epoch": tapped_at,
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--device", required=True)
    parser.add_argument("--apk", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--adb", default="adb")
    parser.add_argument("--aapt", default="aapt")
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--scrcpy", help="record with scrcpy (ColorOS)")
    args = parser.parse_args()
    global ADB, SCRCPY
    ADB = args.adb
    SCRCPY = args.scrcpy
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    badging = subprocess.run(
        [args.aapt, "dump", "badging", args.apk], capture_output=True, text=True
    ).stdout
    if f"package: name='{PKG}'" not in badging:
        print("refusing: the APK is not the isolated test app", file=sys.stderr)
        return 2
    # -r keeps the test app's own data; the player's app is a different id.
    adb(args.device, "install", "-r", args.apk)

    results = [run_once(args.device, out, i + 1) for i in range(args.runs)]
    for r in results:
        r["video_analysis"] = analyse(out / r["video"], args.ffmpeg)
    (out / "cold_start_runs.json").write_text(json.dumps(results, indent=2))
    for r in results:
        print(r)
    return 0


if __name__ == "__main__":
    sys.exit(main())
