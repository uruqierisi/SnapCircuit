"""Recording evidence validator (Phase 18F.1, brief §6).

Usage:
  python tool/qa/validate_recording.py VIDEO [--out DIR] [--expect-audio]
      [--expect-size WxH] [--landscape] [--max-freeze S] [--label TEXT]

Decodes the whole file and classifies every decoded frame. Writes to
--out (default: <video dir>/validation/<stem>/):
  report.json, report.md, contact_sheet.png, checkpoints.png and
  suspicious_*.png stills of each suspicious stretch.
Exit code 0 = PASS or REVIEW (warnings a human must check), 1 = FAIL.

Frame classes (thresholds calibrated on the Phase 18F recordings, see
docs/PHASE18F1_RECORDING_VALIDATION.md):
  black    - essentially uniform black (mean and contrast ~ 0). A game
             frame always has a status bar or UI, so a stretch of these
             is a capture failure, not a dark scene. Short fades
             (< --max-black seconds) are allowed.
  noise    - block noise: high-frequency energy at least 0.85 x the
             frame contrast. Real UI frames sit near 0.4-0.6.
  partial  - 25-97 % of the frame is pure black while the rest has
             content (torn or half-decoded image). A dimmed scene keeps
             its navy/grey levels and does not trip this.
"""
from __future__ import annotations

import argparse
import io
import json
import pathlib
import subprocess
import sys
from dataclasses import dataclass, field

import numpy as np
from PIL import Image, ImageDraw

W, H = 72, 160  # analysis size (portrait); orientation handled by ffmpeg scale
NOISE_RATIO = 0.85
PARTIAL_LOW, PARTIAL_HIGH = 0.25, 0.97
CHANGE_EPS = 0.6  # mean abs luma difference counted as a visual update
CHECKPOINTS = [5, 30, 60, 75, 120, 180, 300, 420, 600, 720]


@dataclass
class Stretch:
    kind: str
    start: float
    end: float
    frames: int = 0

    @property
    def seconds(self) -> float:
        return round(self.end - self.start, 3)


@dataclass
class Result:
    verdict: str = 'PASS'
    failures: list = field(default_factory=list)
    warnings: list = field(default_factory=list)
    info: dict = field(default_factory=dict)
    stretches: list = field(default_factory=list)


def run(cmd: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True)


def probe(path: pathlib.Path) -> dict:
    p = run(['ffprobe', '-v', 'error', '-show_streams', '-show_format', '-of', 'json', str(path)])
    if p.returncode != 0:
        return {}
    return json.loads(p.stdout)


def frame_times(path: pathlib.Path) -> list[float]:
    p = run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries',
             'frame=best_effort_timestamp_time', '-of', 'csv=p=0', str(path)])
    out = []
    for line in p.stdout.decode().split():
        try:
            out.append(float(line.strip(',')))
        except ValueError:
            out.append(out[-1] if out else 0.0)
    return out


def decode_errors(path: pathlib.Path) -> tuple[list[str], int]:
    p = run(['ffmpeg', '-v', 'error', '-i', str(path), '-f', 'null', '-'])
    lines = [l for l in p.stderr.decode(errors='replace').splitlines() if l.strip()]
    dts = [l for l in lines if 'non monotonically increasing dts' in l]
    real = [l for l in lines if l not in dts and 'Last message repeated' not in l]
    return real, len(dts)


def classify(frame: np.ndarray) -> tuple[str, float]:
    g = frame.mean(2)
    mean, std = float(g.mean()), float(g.std())
    if mean < 4 and std < 3:
        return 'black', mean
    hf = float(np.abs(np.diff(g, axis=1)).mean() + np.abs(np.diff(g, axis=0)).mean())
    zero = float((g < 8).mean())
    if std > 3 and hf / std >= NOISE_RATIO:
        return 'noise', mean
    if PARTIAL_LOW <= zero <= PARTIAL_HIGH:
        return 'partial', mean
    return 'ok', mean


def analyse_frames(path: pathlib.Path, times: list[float], landscape: bool):
    w, h = (H, W) if landscape else (W, H)
    proc = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', str(path), '-map', '0:v:0',
                             '-fps_mode', 'passthrough', '-vf', f'scale={w}:{h}:flags=area',
                             '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], stdout=subprocess.PIPE,
                            stderr=subprocess.DEVNULL)
    size = w * h * 3
    classes, changes, prev, i = [], [], None, 0
    while True:
        buf = proc.stdout.read(size)
        if len(buf) < size:
            break
        f = np.frombuffer(buf, np.uint8).reshape(h, w, 3).astype(np.float32)
        t = times[i] if i < len(times) else (times[-1] if times else 0.0)
        cls, _ = classify(f)
        classes.append((t, cls))
        g = f.mean(2)
        if prev is None or float(np.abs(g - prev).mean()) > CHANGE_EPS:
            changes.append(t)
        prev = g
        i += 1
    proc.stdout.close()
    proc.wait()
    return classes, changes


def stretches(classes, duration: float) -> list[Stretch]:
    out: list[Stretch] = []
    for idx, (t, cls) in enumerate(classes):
        nxt = classes[idx + 1][0] if idx + 1 < len(classes) else duration
        if cls == 'ok':
            continue
        if out and out[-1].kind == cls and abs(out[-1].end - t) < 1e-3:
            out[-1].end, out[-1].frames = nxt, out[-1].frames + 1
        else:
            out.append(Stretch(cls, t, nxt, 1))
    return out


def freezes(changes: list[float], duration: float, limit: float) -> list[Stretch]:
    pts = changes + [duration]
    return [Stretch('static', a, b) for a, b in zip(pts, pts[1:]) if b - a >= limit]


def silences(path: pathlib.Path, min_s: float) -> list[Stretch]:
    p = run(['ffmpeg', '-v', 'info', '-i', str(path), '-map', '0:a:0', '-af',
             f'silencedetect=noise=-60dB:d={min_s}', '-f', 'null', '-'])
    out, start = [], None
    for l in p.stderr.decode(errors='replace').splitlines():
        if 'silence_start:' in l:
            start = float(l.split('silence_start:')[1].split()[0])
        elif 'silence_end:' in l and start is not None:
            out.append(Stretch('silence', start, float(l.split('silence_end:')[1].split()[0])))
            start = None
    return out


def thumbs(path: pathlib.Path, at: list[float], width: int) -> list[Image.Image]:
    imgs = []
    for t in at:
        p = run(['ffmpeg', '-v', 'error', '-ss', f'{t:.3f}', '-i', str(path), '-frames:v', '1',
                 '-vf', f'scale={width}:-2', '-f', 'image2pipe', '-vcodec', 'png', '-'])
        if p.returncode == 0 and p.stdout:
            imgs.append(Image.open(io.BytesIO(p.stdout)).convert('RGB'))
        else:
            imgs.append(Image.new('RGB', (width, width * 2), (80, 0, 0)))
    return imgs


def sheet(imgs: list[Image.Image], labels: list[str], cols: int, dest: pathlib.Path, flags=None) -> None:
    if not imgs:
        return
    tw, th = imgs[0].size
    rows = (len(imgs) + cols - 1) // cols
    out = Image.new('RGB', (cols * tw, rows * (th + 18)), (20, 20, 20))
    d = ImageDraw.Draw(out)
    for i, (im, lab) in enumerate(zip(imgs, labels)):
        x, y = (i % cols) * tw, (i // cols) * (th + 18)
        out.paste(im.resize((tw, th)), (x, y + 18))
        bad = flags[i] if flags else False
        d.text((x + 3, y + 3), lab, fill=(255, 80, 80) if bad else (230, 230, 230))
    out.save(dest)


def fmt(t: float) -> str:
    return f'{int(t // 60):02d}:{t % 60:05.2f}'


def validate(args) -> Result:
    path = pathlib.Path(args.video)
    r = Result()
    meta = probe(path)
    if not meta:
        r.failures.append('file cannot be probed (not a readable media file)')
        r.verdict = 'FAIL'
        return r
    vs = [s for s in meta.get('streams', []) if s.get('codec_type') == 'video']
    aus = [s for s in meta.get('streams', []) if s.get('codec_type') == 'audio']
    duration = float(meta.get('format', {}).get('duration', 0) or 0)
    if not vs:
        r.failures.append('no video stream')
        r.verdict = 'FAIL'
        return r
    v = vs[0]
    width, height = int(v['width']), int(v['height'])
    r.info.update(duration_s=round(duration, 3), width=width, height=height, codec=v.get('codec_name'),
                  container_fps=v.get('r_frame_rate'), avg_fps=v.get('avg_frame_rate'), audio_streams=len(aus))
    if duration <= 0:
        r.failures.append('invalid duration')
    if args.expect_size and f'{width}x{height}' != args.expect_size:
        r.failures.append(f'size {width}x{height} != expected {args.expect_size}')
    if (height >= width) == args.landscape:
        r.failures.append(f'orientation {"portrait" if height >= width else "landscape"} not expected')
    errs, dts = decode_errors(path)
    r.info.update(decoder_errors=len(errs), duplicate_dts=dts)
    if errs:
        r.failures.append(f'{len(errs)} decoder errors, first: {errs[0][:160]}')
    if dts:
        r.warnings.append(f'{dts} duplicate/non-monotonic DTS (timestamp handling)')
    times = frame_times(path)
    classes, changes = analyse_frames(path, times, args.landscape)
    n = len(classes)
    r.info['decoded_frames'] = n
    if n == 0:
        r.failures.append('no decodable video frames')
        r.verdict = 'FAIL'
        return r
    gaps = [(a, b) for a, b in zip(times, times[1:]) if b - a > args.max_gap]
    back = sum(1 for a, b in zip(times, times[1:]) if b < a)
    r.info.update(timestamp_gaps=len(gaps), timestamp_backwards=back)
    if back:
        r.failures.append(f'{back} frames with timestamps going backwards')
    if gaps:
        big = max(gaps, key=lambda g: g[1] - g[0])
        r.warnings.append(f'{len(gaps)} frame-timestamp gaps > {args.max_gap}s (largest {big[1]-big[0]:.1f}s at '
                          f'{fmt(big[0])}); scrcpy-style capture sends no frames while the screen is still')
    # Visual updates per second.
    per_sec = np.bincount(np.array([int(t) for t in changes if t >= 0]), minlength=int(duration) + 1)
    active = per_sec[per_sec > 0]
    r.info.update(distinct_updates=len(changes),
                  distinct_fps_peak=int(per_sec.max()) if len(per_sec) else 0,
                  distinct_fps_median_active=float(np.median(active)) if len(active) else 0.0,
                  encoded_frames_per_s=round(n / duration, 2) if duration else 0)
    counts = {k: sum(1 for _, c in classes if c == k) for k in ('ok', 'black', 'noise', 'partial')}
    r.info['frame_classes'] = counts
    bad = stretches(classes, duration)
    bad_s = {k: round(sum(s.seconds for s in bad if s.kind == k), 2) for k in ('black', 'noise', 'partial')}
    r.info['bad_seconds'] = bad_s
    for s in bad:
        limit = args.max_black if s.kind == 'black' else 0.0
        if s.seconds > limit or s.kind != 'black':
            r.stretches.append(s)
    corrupt_s = bad_s['noise'] + bad_s['partial']
    long_black = [s for s in bad if s.kind == 'black' and s.seconds > args.max_black]
    if long_black:
        r.failures.append(f'{len(long_black)} black stretches longer than {args.max_black}s '
                          f'({bad_s["black"]}s black in total); first at {fmt(long_black[0].start)}')
    if corrupt_s > args.max_corrupt:
        first = next(s for s in bad if s.kind != 'black')
        r.failures.append(f'{corrupt_s:.1f}s of corrupted frames (noise {bad_s["noise"]}s, partial '
                          f'{bad_s["partial"]}s); first at {fmt(first.start)}')
    elif corrupt_s > 0:
        r.warnings.append(f'{corrupt_s:.2f}s of frames classed as corrupted (below the {args.max_corrupt}s limit); review stills')
    frozen = freezes(changes, duration, args.warn_freeze)
    for f in frozen:
        (r.failures if f.seconds >= args.max_freeze else r.warnings).append(
            f'no visual change for {f.seconds:.1f}s from {fmt(f.start)}')
        r.stretches.append(f)
    # Audio.
    if aus:
        adur = float(aus[0].get('duration', duration) or duration)
        r.info['audio_duration_s'] = round(adur, 3)
        vdur = float(v.get('duration', duration) or duration)
        if abs(adur - vdur) > args.max_av:
            r.failures.append(f'audio {adur:.2f}s vs video {vdur:.2f}s duration mismatch')
        sil = silences(path, args.min_silence)
        r.info['audio_silences'] = [[round(s.start, 2), round(s.end, 2)] for s in sil]
        for s in sil:
            r.warnings.append(f'audio silent for {s.seconds:.1f}s from {fmt(s.start)}')
    elif args.expect_audio:
        r.failures.append('audio expected but no audio stream')
    r.verdict = 'FAIL' if r.failures else ('REVIEW' if r.warnings else 'PASS')
    return r


def write_outputs(args, r: Result) -> pathlib.Path:
    path = pathlib.Path(args.video)
    out = pathlib.Path(args.out) if args.out else path.parent / 'validation' / path.stem
    out.mkdir(parents=True, exist_ok=True)
    dur = r.info.get('duration_s', 0)
    if dur:
        n = 48 if dur > 60 else 24
        at = [dur * (i + 0.5) / n for i in range(n)]
        ims = thumbs(path, at, 120)
        bad = [any(s.start <= t < s.end for s in r.stretches if s.kind != 'static')
               or classify(np.asarray(im.resize((W, H)), np.float32))[0] != 'ok' for t, im in zip(at, ims)]
        sheet(ims, [fmt(t) for t in at], 12, out / 'contact_sheet.png', bad)
        cps = [t for t in CHECKPOINTS if t < dur - 1] + [max(0.0, dur - 10), max(0.0, dur - 1)]
        sheet(thumbs(path, cps, 160), [fmt(t) for t in cps], 6, out / 'checkpoints.png')
        for old in out.glob('suspicious_*.png'):
            old.unlink()
        for i, s in enumerate([s for s in r.stretches if s.kind != 'static'][:12]):
            mid = (s.start + s.end) / 2
            ims = thumbs(path, [s.start + 0.01, mid, max(s.start, s.end - 0.05)], 200)
            sheet(ims, [f'{s.kind} {fmt(s.start)}', fmt(mid), fmt(s.end)], 3, out / f'suspicious_{i:02d}.png')
    data = dict(video=str(path), label=args.label, verdict=r.verdict, failures=r.failures,
                warnings=r.warnings, info=r.info,
                suspicious=[dict(kind=s.kind, start=round(s.start, 3), end=round(s.end, 3), seconds=s.seconds)
                            for s in r.stretches])
    (out / 'report.json').write_text(json.dumps(data, indent=2), encoding='utf-8')
    md = [f'# Recording validation: `{path.name}`', '', f'Label: {args.label or "-"}', '',
          f'**Verdict: {r.verdict}**', '', '## Failures', ''] + [f'- {x}' for x in r.failures or ['none']]
    md += ['', '## Warnings (manual review)', ''] + [f'- {x}' for x in r.warnings or ['none']]
    md += ['', '## Measurements', ''] + [f'- {k}: {v}' for k, v in r.info.items()]
    md += ['', '## Suspicious stretches', '', '| kind | start | end | seconds |', '|---|---|---|---|']
    md += [f'| {s.kind} | {fmt(s.start)} | {fmt(s.end)} | {s.seconds} |' for s in r.stretches] or ['| none | | | |']
    md += ['', 'Files: contact_sheet.png (red labels = suspicious), checkpoints.png, suspicious_*.png.', '']
    (out / 'report.md').write_text('\n'.join(md), encoding='utf-8')
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('video')
    ap.add_argument('--out')
    ap.add_argument('--label', default='')
    ap.add_argument('--expect-audio', action='store_true')
    ap.add_argument('--expect-size')
    ap.add_argument('--landscape', action='store_true')
    ap.add_argument('--max-black', type=float, default=1.0, help='longest allowed black stretch (fades)')
    ap.add_argument('--max-corrupt', type=float, default=0.5, help='total corrupted seconds allowed')
    ap.add_argument('--warn-freeze', type=float, default=8.0)
    ap.add_argument('--max-freeze', type=float, default=30.0)
    ap.add_argument('--max-gap', type=float, default=2.0)
    ap.add_argument('--max-av', type=float, default=1.0)
    ap.add_argument('--min-silence', type=float, default=4.0)
    args = ap.parse_args(argv)
    r = validate(args)
    out = write_outputs(args, r)
    print(f'{r.verdict}: {pathlib.Path(args.video).name}')
    for x in r.failures:
        print(f'  FAIL  {x}')
    for x in r.warnings[:15]:
        print(f'  WARN  {x}')
    print(f'  report: {out}')
    return 1 if r.verdict == 'FAIL' else 0


if __name__ == '__main__':
    sys.exit(main())
