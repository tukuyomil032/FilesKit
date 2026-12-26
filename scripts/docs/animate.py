"""Makes the animated webp argv[2] from the frames in the folder argv[1].

Each picture holds only what changed and is clear elsewhere. img2webp would skip
weak changes too, and what it leaves of a fade shows on dark windows."""

import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageFilter

FRAME = 33  # ms
NOISE = 5
GHOST = 0.8
LARGE = 0.04  # Of the picture: more than a pointer, or a row.
BLOCK = 8


def changed(image: Image.Image, before: Image.Image) -> Image.Image:
    """The mask of what is new in `image`, in blocks, without the noise of the video."""
    change = np.asarray(image, np.int16) - np.asarray(before, np.int16)
    mask = Image.fromarray(((np.abs(change).max(axis=2) > NOISE) * 255).astype(np.uint8))
    # The median drops lone noisy pixels; growing keeps the soft edge of the glass.
    mask = mask.filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.MaxFilter(5))
    strong = np.asarray(mask.reduce(BLOCK)) > 0
    # The end of a fade is as weak as noise, but noise averages out and it does not.
    light = Image.fromarray(change.mean(axis=2).astype(np.float32)).reduce(BLOCK)
    blocks = strong | (np.abs(np.asarray(light)) > GHOST)
    whole = blocks.repeat(BLOCK, axis=0).repeat(BLOCK, axis=1)[: image.height, : image.width]
    return Image.fromarray((whole * 255).astype(np.uint8))


def main(source: Path, output: Path) -> None:
    paths = sorted(source.glob("*.png"))
    before = Image.open(paths[0]).convert("RGB")
    frames, masks = [before], [Image.new("L", before.size, 255)]
    for path in paths[1:]:
        image = Image.open(path).convert("RGB")
        masks.append(changed(image, before))
        before = Image.composite(image, before, masks[-1])
        frames.append(before)
    large = [np.asarray(mask).mean() / 255 > LARGE for mask in masks] + [False]
    large[0] = False

    with tempfile.TemporaryDirectory() as folder:
        parts: list[tuple[Path, int, int, int]] = []
        rough = Image.new("L", before.size)
        for index, (frame, mask) in enumerate(zip(frames, masks)):
            # Rough while much moves; the first still picture makes up for it.
            moving = large[index] and large[index + 1]
            total = ImageChops.lighter(rough, mask)
            if moving:
                rough = total
            else:
                mask, rough = total, Image.new("L", before.size)
            box = mask.getbbox()
            if not box:
                name, left, top, duration = parts[-1]
                parts[-1] = (name, left, top, duration + FRAME)
                continue
            name = Path(folder) / f"{index:04}.webp"
            picture = frame.crop(box)
            picture.putalpha(mask.crop(box))
            picture.save(name, quality=30 if moving else 85, method=4)
            parts.append((name, box[0], box[1], FRAME))
        arguments = []
        for name, left, top, duration in parts:
            arguments += ["-frame", str(name), f"+{duration}+{left}+{top}+0+b"]
        subprocess.run(["webpmux", *arguments, "-loop", "0", "-o", str(output)], check=True, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
