#!/usr/bin/env python3
"""
Visual Diff Tool for iOS Simulator Screenshots

Compares two screenshots pixel-by-pixel to detect visual changes.
Optimized for minimal token output.

Usage: python3 visual_diff.py baseline.png current.png [options]

── v26.3 (F-25) — no third-party dependency ────────────────────────────────
This used to open with:

    try:
        from PIL import Image, ImageChops, ImageDraw
    except ImportError:
        print("Error: Pillow not installed. Run: pip3 install pillow")
        sys.exit(1)

Pillow was not installed on the host, its only caller
(`scripts/ui-visual-capture.sh --diff`) ran it as `2>/dev/null || echo`, and so
FW-16's pixel-diff path had never executed once while reporting nothing.
Decoding now goes through `pngio`, which is stdlib-only, so the check runs
wherever python3 does.

Two other defects fixed in the same pass:

  * `--output` defaulted to `.`, so calling this from the repository root — the
    only way `ui-visual-capture.sh` calls it — wrote `diff.png`,
    `side-by-side.png` and `diff-report.json` into the root of the project.
    It now defaults to a `.diff/` directory beside the CURRENT image.

  * exit was 0/1 only, so "images match", "images differ" and "this file is a
    format I cannot read" were two states, not three. A PNG that cannot be
    decoded is now 78 INCONCLUSIVE, in line with every other gate here.

  * the diff-image generator looped `getpixel`/`putpixel` over every pixel,
    which is ~3.2M round trips on a 1206x2622 screenshot. Rows that are
    byte-identical are now copied whole, so the cost tracks how much actually
    changed rather than the size of the screen.

Exit: 0 within threshold · 1 exceeds threshold or dimensions differ ·
      78 cannot compare (missing file, unreadable, unsupported PNG)
"""

import argparse
import json
import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pngio import Image, UnsupportedPNG, read_png, write_png  # noqa: E402

EXIT_PASS = 0
EXIT_FAIL = 1
EXIT_INCONCLUSIVE = 78

# Per-pixel luma difference above which a pixel counts as changed. Matches the
# previous Pillow implementation, which converted the difference image to "L"
# and counted values > 10, so baselines captured before this rewrite keep
# comparing the same way.
NOISE_FLOOR = 10


class VisualDiffer:
    """Performs visual comparison between screenshots."""

    def __init__(self, threshold: float = 0.01):
        """
        Args:
            threshold: Maximum acceptable difference ratio (0.01 = 1%)
        """
        self.threshold = threshold

    def compare(self, baseline: Image, current: Image) -> dict:
        """Compare two decoded images and return difference metrics."""
        if baseline.size != current.size:
            return {
                "error": "Image dimensions do not match",
                "baseline_size": baseline.size,
                "current_size": current.size,
            }

        base_rgb = baseline.to_rgb()
        curr_rgb = current.to_rgb()

        total_pixels = baseline.width * baseline.height
        diff_pixels = self._count_different_pixels(base_rgb, curr_rgb)
        diff_percentage = (diff_pixels / total_pixels) * 100
        passed = diff_percentage <= (self.threshold * 100)

        return {
            "dimensions": list(baseline.size),
            "total_pixels": total_pixels,
            "different_pixels": diff_pixels,
            "difference_percentage": round(diff_percentage, 2),
            "threshold_percentage": self.threshold * 100,
            "passed": passed,
            "verdict": "PASS" if passed else "FAIL",
        }

    @staticmethod
    def _count_different_pixels(a: Image, b: Image) -> int:
        """Count pixels whose luma difference exceeds the noise floor.

        Rows that are byte-identical are skipped with one C-level comparison,
        which is the difference between "as slow as the screen is big" and "as
        slow as the change is big".
        """
        if a.data == b.data:
            return 0

        stride = a.stride
        ad, bd = a.data, b.data
        changed = 0
        for y in range(a.height):
            lo = y * stride
            hi = lo + stride
            ra = ad[lo:hi]
            rb = bd[lo:hi]
            if ra == rb:
                continue
            for x in range(0, stride, 3):
                dr = ra[x] - rb[x]
                dg = ra[x + 1] - rb[x + 1]
                db = ra[x + 2] - rb[x + 2]
                if dr or dg or db:
                    # Rec.601 luma of the absolute difference, matching the
                    # "convert to L then threshold" the Pillow version did.
                    luma = (299 * (dr if dr >= 0 else -dr)
                            + 587 * (dg if dg >= 0 else -dg)
                            + 114 * (db if db >= 0 else -db)) // 1000
                    if luma > NOISE_FLOOR:
                        changed += 1
        return changed

    @staticmethod
    def generate_diff_image(baseline: Image, current: Image, output_path: str) -> None:
        """Write `current` with changed pixels painted red."""
        a = baseline.to_rgb()
        b = current.to_rgb()
        stride = a.stride
        out = bytearray(b.data)          # start from current; repaint what moved
        for y in range(a.height):
            lo = y * stride
            hi = lo + stride
            ra = a.data[lo:hi]
            rb = b.data[lo:hi]
            if ra == rb:
                continue                 # untouched row, already correct
            for x in range(0, stride, 3):
                total = (abs(ra[x] - rb[x])
                         + abs(ra[x + 1] - rb[x + 1])
                         + abs(ra[x + 2] - rb[x + 2]))
                if total > 30:
                    p = lo + x
                    out[p] = 255
                    out[p + 1] = 0
                    out[p + 2] = 0
        write_png(output_path, Image(a.width, a.height, 3, out))

    @staticmethod
    def generate_side_by_side(baseline: Image, current: Image, output_path: str) -> None:
        """Write the two images next to each other with a grey separator."""
        a = baseline.to_rgb()
        b = current.to_rgb()
        gap = 10
        width = a.width + gap + b.width
        height = max(a.height, b.height)
        out = bytearray(b"\x80" * (width * height * 3))   # mid grey
        row_bytes = width * 3
        for y in range(height):
            base = y * row_bytes
            if y < a.height:
                out[base:base + a.stride] = a.row(y)
            if y < b.height:
                off = base + (a.width + gap) * 3
                out[off:off + b.stride] = b.row(y)
        write_png(output_path, Image(width, height, 3, out))


def _load(path: str) -> Image:
    """Decode a PNG, or exit 78 saying exactly why it could not be read."""
    try:
        return read_png(path)
    except FileNotFoundError:
        print(f"⊘ INCONCLUSIVE: image not found — {path}")
        sys.exit(EXIT_INCONCLUSIVE)
    except UnsupportedPNG as exc:
        print(f"⊘ INCONCLUSIVE: {exc}")
        print("  This is not a failed comparison. Nothing was compared.")
        sys.exit(EXIT_INCONCLUSIVE)
    except OSError as exc:
        print(f"⊘ INCONCLUSIVE: could not read {path} — {exc}")
        sys.exit(EXIT_INCONCLUSIVE)


def main():
    """Main entry point."""
    parser = argparse.ArgumentParser(description="Compare screenshots for visual differences")
    parser.add_argument("baseline", help="Path to baseline screenshot")
    parser.add_argument("current", help="Path to current screenshot")
    parser.add_argument(
        "--output",
        default=None,
        help="Output directory for diff artifacts (default: a .diff/ directory "
             "beside the current image — NOT the working directory)",
    )
    parser.add_argument(
        "--threshold",
        type=float,
        default=0.01,
        help="Acceptable difference threshold (0.01 = 1%%, default: 0.01)",
    )
    parser.add_argument(
        "--details", action="store_true", help="Show detailed output (increases tokens)"
    )
    parser.add_argument(
        "--no-artifacts", action="store_true",
        help="Report numbers only; do not write diff.png / side-by-side.png",
    )

    args = parser.parse_args()

    output_dir = Path(args.output) if args.output \
        else Path(args.current).resolve().parent / ".diff"

    baseline = _load(args.baseline)
    current = _load(args.current)

    differ = VisualDiffer(threshold=args.threshold)
    result = differ.compare(baseline, current)

    # Dimension mismatch is a real difference, not an unreadable input.
    if "error" in result:
        print(f"Error: {result['error']}")
        print(f"Baseline: {result['baseline_size']}")
        print(f"Current: {result['current_size']}")
        sys.exit(EXIT_FAIL)

    diff_image_path = output_dir / "diff.png"
    comparison_image_path = output_dir / "side-by-side.png"
    artifacts_written = False

    if not args.no_artifacts:
        try:
            output_dir.mkdir(parents=True, exist_ok=True)
            differ.generate_diff_image(baseline, current, str(diff_image_path))
            differ.generate_side_by_side(baseline, current, str(comparison_image_path))
            artifacts_written = True
        except (OSError, UnsupportedPNG) as exc:
            print(f"Warning: could not generate images — {exc}")

    if args.details:
        report = {
            "summary": {
                "baseline": args.baseline,
                "current": args.current,
                "threshold": args.threshold,
                "passed": result["passed"],
            },
            "results": result,
            "artifacts": {
                "diff_image": str(diff_image_path) if artifacts_written else None,
                "comparison_image": str(comparison_image_path) if artifacts_written else None,
            },
        }
        print(json.dumps(report, indent=2))
    else:
        print(f"Difference: {result['difference_percentage']}% ({result['verdict']})")
        if result["different_pixels"] > 0:
            print(f"Changed pixels: {result['different_pixels']:,}")
        if artifacts_written:
            print(f"Artifacts saved to: {output_dir}/")

    if artifacts_written:
        with open(output_dir / "diff-report.json", "w") as fh:
            json.dump(
                {
                    "baseline": os.path.basename(args.baseline),
                    "current": os.path.basename(args.current),
                    "results": result,
                    "artifacts": {"diff": "diff.png", "comparison": "side-by-side.png"},
                },
                fh,
                indent=2,
            )

    sys.exit(EXIT_PASS if result["passed"] else EXIT_FAIL)


if __name__ == "__main__":
    main()
