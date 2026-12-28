"""Exploratory seven-segment code probe on HB8/HB9 manual diagrams, not game photos."""

import argparse
import csv
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from rapidocr_onnxruntime import RapidOCR


SEGMENT_CENTERS = [(0.5, 0.1), (0.82, 0.27), (0.82, 0.73), (0.5, 0.86),
                   (0.16, 0.73), (0.16, 0.27), (0.5, 0.48)]
DIGIT_OR_LETTER = {
    "1111110": "0", "0110000": "1", "1101101": "2", "1111001": "3",
    "0110011": "4", "1011011": "5", "1011111": "6", "1110000": "7",
    "1111111": "8", "1111011": "9", "1110011": "9",
    "1100111": "P", "0111101": "d", "0000101": "r", "0011101": "o",
}
# The MPR label uses three special seven-segment shapes in these manuals.
MPR_SIGNATURE = ("0010101", "0010001", "0000101")
X01_CASES = [(348, 401, "PPd"), (402, 454, "PPr"), (560, 612, "6do"),
             (613, 665, "7do"), (666, 718, "8do"), (719, 771, "9do"),
             (772, 824, "10d"), (825, 876, "11d"), (877, 929, "12d")]
CRICKET_CASES = [(336, 388, "MPR")]


def masks(image):
    pixels = np.asarray(image.convert("L"))
    width = image.width / 3
    decoded = []
    for digit in range(3):
        samples = []
        for px, py in SEGMENT_CENTERS:
            x = round((digit + px) * width)
            y = round(py * image.height)
            samples.append(str(int(pixels[y-2:y+3, x-1:x+2].mean() < 180)))
        decoded.append("".join(samples))
    return tuple(decoded)


def decode(pattern):
    if pattern == MPR_SIGNATURE:
        return "MPR"
    text = [DIGIT_OR_LETTER.get(glyph) for glyph in pattern]
    return "".join(text) if all(text) else ""


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("work", type=Path)
    work = parser.parse_args().work
    engine = RapidOCR(intra_op_num_threads=2, inter_op_num_threads=2, text_score=0.25)
    with (work / "segment-codes.csv").open("w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)
        writer.writerow(["machine", "variant", "expected", "masks", "segment_decoded", "rapid_text"])
        for machine, x01_page, cricket_page in [("hb8", 35, 36), ("hb9", 34, 35)]:
            for mode, page, entries in [("x01", x01_page, X01_CASES), ("cricket", cricket_page, CRICKET_CASES)]:
                page_image = Image.open(work / f"{machine}-page-{page}.png").convert("L")
                for y1, y2, expected in entries:
                    image = page_image.crop((355, y1, 447, y2))
                    pattern = masks(image)
                    padded = ImageOps.expand(image.resize((image.width * 3, image.height * 3)), border=10, fill=255)
                    padded_file = work / "segment-probe.png"
                    padded.save(padded_file)
                    found, _ = engine(str(padded_file), use_det=False, use_cls=False, use_rec=True)
                    text = " ".join(value for value, _ in found or [])
                    writer.writerow([machine, mode, expected, " ".join(pattern), decode(pattern), text])


if __name__ == "__main__":
    main()
