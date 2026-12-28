"""Reproduce the HB10 screenshot OCR investigation. See ../ocr-machbarkeit.md."""

import argparse
import csv
import json
import re
import subprocess
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps
from rapidocr_onnxruntime import RapidOCR


def field(name, box, kind, expected, owner=None):
    return dict(name=name, box=box, kind=kind, expected=expected, owner=owner)


# Coordinates are relative to the 818 x 461 screenshots cropped from the PDF.
# Hidden, partially occluded or ambiguous information is deliberately excluded.
def common(cricket):
    return [
        field("game", (0, 0, 300, 26), "game", "CRICKET (25 RUNDEN)" if cricket else "301 DOUBLE IN"),
        field("round", (698, 0, 818, 26), "round", "3/25" if cricket else "3"),
    ]


def ranking(cricket):
    fields = common(cricket)
    for rank, player, y1, y2 in [(1, 4, 170, 216), (2, 2, 218, 253), (3, 1, 258, 284), (4, 3, 288, 320)]:
        fields.append(field(f"rank{rank}", (220, y1, 600, y2), "rank", f"{rank}:{player}"))
    return fields


def x01_detail():
    fields = common(False)
    fields += [
        field("active", (0, 32, 215, 83), "player", "4"),
        field("PPD", (329, 32, 545, 83), "decimal", "4:37.6", "active"),
        field("AVG", (586, 32, 815, 83), "decimal", "4:100.3", "active"),
    ]
    for player, x, y, score in [(1, 0, 315, 100), (2, 409, 315, 98), (3, 0, 389, 119), (4, 409, 389, 0)]:
        fields.append(field(f"player{player}", (x, y, x + 120, y + 22), "player", str(player)))
        fields.append(field(f"remaining{player}", (x, y + 22, x + 120, y + 68), "integer", f"{player}:{score}", f"player{player}"))
    return fields


def cricket_detail():
    fields = common(True)
    for player, y, mpr in [(1, 107, "3.00"), (2, 145, "5.33"), (3, 244, "4.33"), (4, 282, "7.00")]:
        fields.append(field(f"player{player}", (16, y, 150, y + 34), "player", str(player)))
        fields.append(field(f"MPR{player}", (699, y, 815, y + 34), "decimal", f"{player}:{mpr}", f"player{player}"))
    return fields


CASES = {
    "x01-rank": (29, (335, 616, 1153, 1077), ranking(False)),
    "x01-detail": (29, (335, 1151, 1153, 1612), x01_detail()),
    "cricket-rank": (30, (335, 319, 1153, 780), ranking(True)),
    "cricket-detail": (30, (335, 854, 1153, 1315), cricket_detail()),
}


def variants(original):
    yield "original", original
    small = original.resize((530, 299), Image.Resampling.BILINEAR)
    dim = ImageEnhance.Brightness(small).enhance(0.50).filter(ImageFilter.GaussianBlur(0.8))
    yield "dim-blur", dim.resize(original.size, Image.Resampling.BILINEAR)
    # Simulate perspective and then rectify with the known screen corners.
    # Automatic camera-screen detection is outside the experiment.
    source = np.float32([[0, 0], [817, 0], [817, 460], [0, 460]])
    target = np.float32([[27, 16], [796, 4], [811, 446], [8, 427]])
    warped = cv2.warpPerspective(np.asarray(original), cv2.getPerspectiveTransform(source, target), original.size)
    rectified = cv2.warpPerspective(warped, cv2.getPerspectiveTransform(target, source), original.size)
    yield "rectified-skew", Image.fromarray(rectified)


def prepare(work):
    items = []
    for case, (page, box, fields) in CASES.items():
        original = Image.open(work / f"hb10-page-{page}.png").convert("RGB").crop(box)
        for variant, sample in variants(original):
            sample_id = f"{case}/{variant}"
            path = work / f"{case}-{variant}.png"
            sample.save(path)
            items.append(dict(id=sample_id, path=str(path.resolve())))
            for entry in fields:
                # Light-on-dark display: gray, contrast stretch, invert, 3x upsample.
                region = sample.crop(entry["box"])
                region = ImageOps.invert(ImageOps.autocontrast(region.convert("L")))
                region = region.resize((region.width * 3, region.height * 3), Image.Resampling.BICUBIC)
                path = work / f"{case}-{variant}-{entry['name']}.png"
                ImageOps.expand(region, border=10, fill=255).save(path)
                items.append(dict(id=f"{sample_id}/{entry['name']}", path=str(path.resolve())))
    (work / "manifest.json").write_text(json.dumps(items, indent=2), encoding="utf-8")
    return items


def rapid(items, work):
    engine = RapidOCR(intra_op_num_threads=2, inter_op_num_threads=2, text_score=0.25)
    results = {}
    for item in items:
        if item["id"].count("/") == 1:
            found, _ = engine(item["path"])
            words = [
                dict(text=value, confidence=float(confidence), box=[
                    float(min(x for x, _ in corners)), float(min(y for _, y in corners)),
                    float(max(x for x, _ in corners)), float(max(y for _, y in corners)),
                ])
                for corners, value, confidence in (found or [])
            ]
        else:
            found, _ = engine(item["path"], use_det=False, use_cls=False, use_rec=True)
            words = [dict(text=value, confidence=float(confidence)) for value, confidence in (found or [])]
        results[item["id"]] = words
    (work / "rapid-raw.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
    return results


def win(items, work):
    output = work / "win-raw.json"
    subprocess.run([
        "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
        str(Path(__file__).with_name("winocr.ps1").resolve()),
        "-Manifest", str((work / "manifest.json").resolve()), "-Output", str(output.resolve())
    ], check=True)
    payload = json.loads(output.read_text(encoding="utf-8-sig"))
    print("Windows OCR language:", payload[0]["language"])
    return {entry["id"]: entry["words"] for entry in payload}


def within(words, box):
    x1, y1, x2, y2 = box
    return sorted([
        word for word in words
        if x1 <= (word["box"][0] + word["box"][2]) / 2 < x2
        and y1 <= (word["box"][1] + word["box"][3]) / 2 < y2
    ], key=lambda word: word["box"][0])


def parse(kind, text):
    text = " ".join(text.upper().split())
    compact = re.sub(r"\s+", "", text).replace(",", ".")
    if kind == "game":
        hit = re.fullmatch(r"(301|501|701|901)(DOUBLEIN|DOUBLEOUT|MASTEROUT|DOUBLEIN/DOUBLEOUT)?", compact)
        if hit:
            option = {"DOUBLEIN": " DOUBLE IN", "DOUBLEOUT": " DOUBLE OUT",
                      "MASTEROUT": " MASTER OUT", "DOUBLEIN/DOUBLEOUT": " DOUBLE IN/DOUBLE OUT"}
            return hit[1] + option.get(hit[2], "")
        hit = re.fullmatch(r"CRICKET\((\d+)RUNDEN\):?", compact)
        return f"CRICKET ({hit[1]} RUNDEN)" if hit else None
    if kind == "round":
        hit = re.fullmatch(r"RUNDE:?(\d{1,2}(?:/\d{1,2})?)", compact)
        return hit[1] if hit else None
    if kind == "player":
        hit = re.fullmatch(r"SPIELER([1-8])", compact)
        return hit[1] if hit else None
    if kind == "rank":
        hit = re.fullmatch(r"([1-8])\.?SPIELER([1-8])", compact)
        return f"{hit[1]}:{hit[2]}" if hit else None
    if kind == "integer":
        hit = re.fullmatch(r"(\d{1,3})", compact)
        return str(int(hit[1])) if hit else None
    if kind == "decimal":
        hit = re.fullmatch(r"(?:PPD:?|AVG:?)?(\d{1,3}\.\d{1,2})(?:M\.?P\.?R\.?)?", compact)
        return hit[1] if hit else None
    raise ValueError(kind)


def evaluate(results, method, cropped, threshold=0):
    rows = []
    for case, (_, _, fields) in CASES.items():
        for variant in ["original", "dim-blur", "rectified-skew"]:
            sample_id = f"{case}/{variant}"
            values = {}
            for entry in fields:
                words = results[f"{sample_id}/{entry['name']}"] if cropped else within(results[sample_id], entry["box"])
                raw = " ".join(word["text"] for word in words)
                confidence = min((word.get("confidence", 1) for word in words), default=0)
                value = parse(entry["kind"], raw) if confidence >= threshold else None
                if entry["owner"]:
                    owner = values.get(entry["owner"])
                    value = f"{owner}:{value}" if owner is not None and value is not None else None
                values[entry["name"]] = value
                rows.append(dict(method=method, case=case, variant=variant, field=entry["name"], kind=entry["kind"],
                                 expected=entry["expected"], raw=raw, confidence=round(confidence, 4),
                                 accepted=value or "", outcome="correct" if value == entry["expected"] else
                                 ("wrong" if value is not None else "missing")))
    return rows


def report(rows, work):
    with (work / "fields.csv").open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    print("method,case,variant,total,correct,wrong,missing,coverage,precision")
    # Player-label fields are evaluated and published in fields.csv, but counted
    # only as a guard for the associated values in the summary.
    rows = [row for row in rows if row["kind"] != "player"]
    for method in dict.fromkeys(row["method"] for row in rows):
        for case in CASES:
            for variant in ["original", "dim-blur", "rectified-skew"]:
                subset = [row for row in rows if (row["method"], row["case"], row["variant"]) == (method, case, variant)]
                correct = sum(row["outcome"] == "correct" for row in subset)
                wrong = sum(row["outcome"] == "wrong" for row in subset)
                precision = correct / (correct + wrong) if correct + wrong else None
                print(f"{method},{case},{variant},{len(subset)},{correct},{wrong},{len(subset)-correct-wrong},"
                      f"{correct/len(subset):.1%},{precision:.1%}" if precision is not None else
                      f"{method},{case},{variant},{len(subset)},{correct},{wrong},{len(subset)-correct-wrong},0%,n/a")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("work", type=Path)
    parser.add_argument("--reuse", action="store_true", help="Reuse existing raw OCR results for evaluator checks")
    args = parser.parse_args()
    work = args.work.resolve()
    if args.reuse:
        rapid_results = json.loads((work / "rapid-raw.json").read_text(encoding="utf-8"))
        win_results = {entry["id"]: entry["words"] for entry in json.loads((work / "win-raw.json").read_text(encoding="utf-8-sig"))}
    else:
        items = prepare(work)
        rapid_results = rapid(items, work)
        win_results = win(items, work)
    rows = []
    rows += evaluate(win_results, "win-full", False)
    rows += evaluate(win_results, "win-crop", True)
    rows += evaluate(rapid_results, "rapid-full", False)
    rows += evaluate(rapid_results, "rapid-full-90", False, 0.90)
    rows += evaluate(rapid_results, "rapid-crop", True)
    rows += evaluate(rapid_results, "rapid-crop-90", True, 0.90)
    report(rows, work)


if __name__ == "__main__":
    main()
