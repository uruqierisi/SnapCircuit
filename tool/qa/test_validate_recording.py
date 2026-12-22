"""Tests for tool/qa/validate_recording.py on generated recordings.

Run: python -m unittest tool/qa/test_validate_recording.py
The known-corrupted Phase 18F recording and the known-good clips are
gitignored evidence; they are checked when present (skipped otherwise).
"""
from __future__ import annotations

import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
import validate_recording as vr  # noqa: E402

# A moving, UI-like portrait source: navy background with a moving card.
SRC = ('color=c=0x18213a:s=360x640:r=30:d={d}[bg];color=c=0x3aa0ff:s=120x160:r=30:d={d}[card];'
       "[bg][card]overlay=x='40+mod(t*120\\,200)':y='200+20*sin(t*3)',"
       'drawbox=x=0:y=0:w=360:h=40:color=0x0c1020:t=fill,'
       'drawbox=x=20:y=560:w=320:h=50:color=0x2ecc71:t=fill')


def ff(*args: str) -> None:
    subprocess.run(['ffmpeg', '-v', 'error', '-y', *args], check=True)


def make(dirp: pathlib.Path, name: str, video_filter: str, seconds: float) -> pathlib.Path:
    out = dirp / f'{name}.mp4'
    ff('-f', 'lavfi', '-i', video_filter, '-f', 'lavfi', '-i', f'sine=f=440:d={seconds}',
       '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-shortest', str(out))
    return out


def check(path: pathlib.Path, *extra: str) -> dict:
    out = path.parent / 'val' / path.stem
    vr.main([str(path), '--expect-audio', '--out', str(out), *extra])
    return json.loads((out / 'report.json').read_text(encoding='utf-8'))


class SyntheticRecordings(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.tmp = tempfile.TemporaryDirectory()
        d = pathlib.Path(cls.tmp.name)
        cls.good = make(d, 'good', SRC.format(d=12), 12)
        black = f'{SRC.format(d=12)},drawbox=x=0:y=0:w=iw:h=ih:color=black:t=fill:enable=\'between(t,4,8)\''
        cls.black = make(d, 'black', black, 12)
        frozen = f'{SRC.format(d=3)},tpad=stop_mode=clone:stop_duration=40'
        cls.frozen = make(d, 'frozen', frozen, 43)
        noisy = (f'{SRC.format(d=12)},geq=lum=\'if(between(T,4,8),random(1)*255,lum(X,Y))\''
                 ':cb=\'if(between(T,4,8),random(2)*255,cb(X,Y))\':cr=\'if(between(T,4,8),random(3)*255,cr(X,Y))\'')
        cls.noisy = make(d, 'noisy', noisy, 12)
        fade = (f'{SRC.format(d=6)},fade=t=out:st=5.4:d=0.6[a];'
                + SRC.format(d=6).replace('[bg]', '[bg2]').replace('[card]', '[card2]')
                + ',fade=t=in:st=0:d=0.6[b];[a][b]concat=n=2')
        cls.fade = make(d, 'fade', fade, 12)
        cls.silent = d / 'silent.mp4'
        ff('-f', 'lavfi', '-i', SRC.format(d=6), '-c:v', 'libx264', '-pix_fmt', 'yuv420p', str(cls.silent))

    @classmethod
    def tearDownClass(cls) -> None:
        cls.tmp.cleanup()

    def test_good_recording_passes(self) -> None:
        r = check(self.good)
        self.assertEqual(r['verdict'], 'PASS', r)
        self.assertEqual(r['info']['frame_classes']['black'], 0)
        self.assertGreaterEqual(r['info']['distinct_fps_peak'], 25)

    def test_black_stretch_fails(self) -> None:
        r = check(self.black)
        self.assertEqual(r['verdict'], 'FAIL')
        self.assertTrue(any('black' in f for f in r['failures']), r['failures'])
        self.assertTrue(any(s['kind'] == 'black' and 3.5 < s['start'] < 4.5 for s in r['suspicious']))

    def test_frozen_stretch_fails(self) -> None:
        r = check(self.frozen)
        self.assertEqual(r['verdict'], 'FAIL')
        self.assertTrue(any('no visual change' in f for f in r['failures']), r['failures'])

    def test_noise_corruption_fails(self) -> None:
        r = check(self.noisy)
        self.assertEqual(r['verdict'], 'FAIL')
        self.assertTrue(any('corrupted' in f for f in r['failures']), r['failures'])

    def test_short_fade_is_not_corruption(self) -> None:
        r = check(self.fade)
        self.assertNotEqual(r['verdict'], 'FAIL', r)

    def test_missing_audio_fails_when_expected(self) -> None:
        r = check(self.silent)
        self.assertEqual(r['verdict'], 'FAIL')
        self.assertTrue(any('no audio stream' in f for f in r['failures']))

    def test_wrong_size_and_orientation_fail(self) -> None:
        r = check(self.good, '--expect-size', '1080x2400', '--landscape')
        self.assertEqual(r['verdict'], 'FAIL')
        self.assertTrue(any('size' in f for f in r['failures']))
        self.assertTrue(any('orientation' in f for f in r['failures']))

    def test_outputs_written(self) -> None:
        check(self.black)
        out = self.black.parent / 'val' / 'black'
        for name in ('report.json', 'report.md', 'contact_sheet.png', 'checkpoints.png', 'suspicious_00.png'):
            self.assertTrue((out / name).exists(), name)


EVIDENCE = ROOT / 'build' / 'evidence' / 'phase18f'


class Phase18FEvidence(unittest.TestCase):
    def test_known_corrupted_fresh_session_fails(self) -> None:
        p = EVIDENCE / 'fresh_player_final' / 'video' / 'fresh_session_dark.mp4'
        if not p.exists():
            self.skipTest('Phase 18F evidence not present')
        with tempfile.TemporaryDirectory() as t:
            vr.main([str(p), '--expect-audio', '--out', t])
            r = json.loads((pathlib.Path(t) / 'report.json').read_text(encoding='utf-8'))
        self.assertEqual(r['verdict'], 'FAIL')
        self.assertGreater(r['info']['bad_seconds']['black'], 300)

    def test_known_good_clip_does_not_fail(self) -> None:
        p = EVIDENCE / 'after_final' / 'video' / 'cmp_multi_dark.mp4'
        if not p.exists():
            self.skipTest('Phase 18F evidence not present')
        with tempfile.TemporaryDirectory() as t:
            vr.main([str(p), '--expect-audio', '--out', t])
            r = json.loads((pathlib.Path(t) / 'report.json').read_text(encoding='utf-8'))
        self.assertNotEqual(r['verdict'], 'FAIL', r['failures'])
        self.assertEqual(r['info']['bad_seconds']['black'], 0)


if __name__ == '__main__':
    unittest.main()
