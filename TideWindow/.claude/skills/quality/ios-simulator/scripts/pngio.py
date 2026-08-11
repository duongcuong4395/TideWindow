#!/usr/bin/env python3
"""
Minimal PNG read/write on the standard library alone.

WHY THIS EXISTS (v26.3, F-25)
`visual_diff.py` required Pillow and exited 1 with
`Error: Pillow not installed` on a host that had never had it. Its only caller,
`scripts/ui-visual-capture.sh --diff`, swallowed that with `2>/dev/null || echo`
and silently fell back to `cmp`, so the pixel-diff path had never once run and
nothing said so. Present, wired in, inert — the shape this framework exists to
eliminate.

A gate cannot depend on a package that is not there. `pip3 install pillow` is
also not a thing a build gate should do on someone's machine, and on a
PEP-668 Python it fails outright. So the dependency is removed rather than
documented: PNG is a simple enough format to read and write from `zlib` and
`struct`, which are stdlib.

SCOPE, deliberately narrow — this reads what `xcrun simctl io screenshot`
produces and refuses everything else out loud:
  * bit depth 8
  * colour types 0 (grey), 2 (RGB), 4 (grey+alpha), 6 (RGBA)
  * non-interlaced
Palette (type 3), 16-bit, and Adam7 interlacing raise `UnsupportedPNG`. Callers
turn that into INCONCLUSIVE (78), never a pass and never a silent fallback.

Performance note: a 1206x2622 RGBA screenshot decodes in about 1.8s here, which
is well inside the budget of a gate that already waits 20s for SpringBoard.
"""

import struct
import zlib

PNG_MAGIC = b"\x89PNG\r\n\x1a\n"

# colour type -> channels per pixel
_CHANNELS = {0: 1, 2: 3, 4: 2, 6: 4}


class UnsupportedPNG(Exception):
    """The file is a PNG this decoder deliberately does not handle."""


class Image:
    """An 8-bit image as a flat bytearray of `channels` bytes per pixel."""

    __slots__ = ("width", "height", "channels", "data")

    def __init__(self, width, height, channels, data):
        self.width = width
        self.height = height
        self.channels = channels
        self.data = data

    @property
    def stride(self):
        return self.width * self.channels

    @property
    def size(self):
        return (self.width, self.height)

    def row(self, y):
        s = self.stride
        return self.data[y * s:(y + 1) * s]

    def to_rgb(self):
        """Return a new Image with exactly 3 channels, dropping any alpha.

        Alpha is dropped rather than composited: these are opaque screenshots,
        and inventing a background colour to composite against would make the
        diff depend on a choice nobody made.
        """
        if self.channels == 3:
            return self
        src, n = self.data, self.channels
        out = bytearray(self.width * self.height * 3)
        if n == 4:                      # RGBA -> RGB
            out[0::3] = src[0::4]
            out[1::3] = src[1::4]
            out[2::3] = src[2::4]
        elif n == 1:                    # grey -> RGB
            out[0::3] = src
            out[1::3] = src
            out[2::3] = src
        elif n == 2:                    # grey+alpha -> RGB
            grey = src[0::2]
            out[0::3] = grey
            out[1::3] = grey
            out[2::3] = grey
        return Image(self.width, self.height, 3, out)


def read_png(path):
    """Decode a PNG file into an Image. Raises UnsupportedPNG or OSError."""
    with open(path, "rb") as fh:
        blob = fh.read()

    if blob[:8] != PNG_MAGIC:
        raise UnsupportedPNG(f"{path} is not a PNG (bad signature)")

    off = 8
    idat = bytearray()
    header = None
    while off + 8 <= len(blob):
        (length,) = struct.unpack(">I", blob[off:off + 4])
        ctype = blob[off + 4:off + 8]
        body = blob[off + 8:off + 8 + length]
        if ctype == b"IHDR":
            header = struct.unpack(">IIBBBBB", body)
        elif ctype == b"IDAT":
            idat += body
        elif ctype == b"IEND":
            break
        off += 12 + length

    if header is None:
        raise UnsupportedPNG(f"{path} has no IHDR chunk")

    width, height, depth, colour, _compress, _filter, interlace = header

    if depth != 8:
        raise UnsupportedPNG(f"{path}: bit depth {depth} (only 8 is supported)")
    if colour not in _CHANNELS:
        detail = " (palette images are not supported)" if colour == 3 else ""
        raise UnsupportedPNG(f"{path}: colour type {colour}{detail}")
    if interlace != 0:
        raise UnsupportedPNG(f"{path}: Adam7 interlacing is not supported")

    channels = _CHANNELS[colour]
    stride = width * channels
    raw = zlib.decompress(bytes(idat))
    expected = height * (stride + 1)
    if len(raw) < expected:
        raise UnsupportedPNG(
            f"{path}: truncated image data ({len(raw)} of {expected} bytes)"
        )

    out = bytearray(height * stride)
    prev = bytearray(stride)
    pos = 0
    bpp = channels  # depth is 8, so bytes-per-pixel == channels

    for y in range(height):
        ftype = raw[pos]
        pos += 1
        line = bytearray(raw[pos:pos + stride])
        pos += stride

        if ftype == 0:                                   # None
            pass
        elif ftype == 1:                                 # Sub
            for i in range(bpp, stride):
                line[i] = (line[i] + line[i - bpp]) & 0xFF
        elif ftype == 2:                                 # Up — the common case
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif ftype == 3:                                 # Average
            for i in range(stride):
                left = line[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + ((left + prev[i]) >> 1)) & 0xFF
        elif ftype == 4:                                 # Paeth
            for i in range(stride):
                left = line[i - bpp] if i >= bpp else 0
                up = prev[i]
                upleft = prev[i - bpp] if i >= bpp else 0
                p = left + up - upleft
                pa = abs(p - left)
                pb = abs(p - up)
                pc = abs(p - upleft)
                if pa <= pb and pa <= pc:
                    pred = left
                elif pb <= pc:
                    pred = up
                else:
                    pred = upleft
                line[i] = (line[i] + pred) & 0xFF
        else:
            raise UnsupportedPNG(f"{path}: unknown filter type {ftype} on row {y}")

        out[y * stride:(y + 1) * stride] = line
        prev = line

    return Image(width, height, channels, out)


def _chunk(tag, payload):
    return (
        struct.pack(">I", len(payload))
        + tag
        + payload
        + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)
    )


def write_png(path, image):
    """Write an Image (1, 3 or 4 channels, 8-bit) as a PNG."""
    colour = {1: 0, 3: 2, 4: 6}.get(image.channels)
    if colour is None:
        raise UnsupportedPNG(f"cannot write {image.channels}-channel image")

    stride = image.stride
    # Filter type 0 on every row: larger on disk, trivial and fast to produce.
    raw = bytearray()
    for y in range(image.height):
        raw.append(0)
        raw += image.data[y * stride:(y + 1) * stride]

    ihdr = struct.pack(">IIBBBBB", image.width, image.height, 8, colour, 0, 0, 0)
    with open(path, "wb") as fh:
        fh.write(PNG_MAGIC)
        fh.write(_chunk(b"IHDR", ihdr))
        fh.write(_chunk(b"IDAT", zlib.compress(bytes(raw), 6)))
        fh.write(_chunk(b"IEND", b""))
