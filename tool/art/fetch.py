"""Download a Figma-generated image and record its provenance.

Usage:
    python tool/art/fetch.py <name> <url> <node-id> "<prompt summary>"

Saves build/art18/raw/<name>.png (gitignored working copy) and upserts an
entry in tool/art/phase18_manifest.json, the committed provenance record
for every AI-assisted Phase 18 image (owner approval 2026-12-14, D-074).
"""

from __future__ import annotations

import json
import subprocess
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "build" / "art18" / "raw"
MANIFEST = ROOT / "tool" / "art" / "phase18_manifest.json"
FIGMA_FILE = "UIgPoCtGFusyCksEfN26Cw"


def main() -> None:
    if len(sys.argv) != 5:
        raise SystemExit(__doc__)
    name, url, node, summary = sys.argv[1:]
    if not url.startswith("https://www.figma.com/api/mcp/asset/"):
        raise SystemExit("refusing a URL that is not a Figma MCP asset")
    RAW.mkdir(parents=True, exist_ok=True)
    target = RAW / f"{name}.png"
    subprocess.run(
        ["curl", "-s", "-f", "-L", "--max-time", "120", "-o", str(target), url],
        check=True,
    )
    if target.stat().st_size == 0:
        raise SystemExit(f"empty download for {name}")
    entries = json.loads(MANIFEST.read_text("utf-8")) if MANIFEST.exists() else []
    entries = [e for e in entries if e["name"] != name]
    entries.append(
        {
            "name": name,
            "source": "Figma AI image generation (gpt-image-2.5-flare)",
            "figma_file": FIGMA_FILE,
            "figma_node": node,
            "generated": date.today().isoformat(),
            "prompt": summary,
        }
    )
    entries.sort(key=lambda e: e["name"])
    MANIFEST.write_text(json.dumps(entries, indent=2) + "\n", "utf-8")
    sys.stdout.write(f"{target.name}: {target.stat().st_size} bytes\n")


if __name__ == "__main__":
    main()
