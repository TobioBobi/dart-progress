"""Generate reproducible HB10 test photos (no source images in Git)."""
import hashlib
import subprocess
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps


ROOT = Path('.ocr-lab')
PHOTOS = ROOT / 'photos'


def find_screen(image):
    """Estimate a screen quadrilateral from the largest non-background contour."""
    rgb = np.asarray(image).astype(np.int16)
    border = np.concatenate((rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]))
    background = np.median(border, axis=0)
    mask = (np.max(np.abs(rgb - background), axis=2) > 12).astype(np.uint8) * 255
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return None
    contour = max(contours, key=cv2.contourArea)
    if cv2.contourArea(contour) < image.width * image.height * .25:
        return None
    polygon = cv2.approxPolyDP(contour, .02 * cv2.arcLength(contour, True), True)
    if len(polygon) != 4:
        return None
    points = polygon.reshape(4, 2).astype(np.float32)
    sums = points.sum(axis=1)
    diffs = np.diff(points, axis=1).ravel()
    corners = np.float32([points[sums.argmin()], points[diffs.argmin()], points[sums.argmax()], points[diffs.argmax()]])
    return corners if len(np.unique(corners, axis=0)) == 4 else None


def corrected(image, perspective):
    corners = find_screen(image)
    if corners is None:
        return None
    if not perspective:
        x, y, width, height = cv2.boundingRect(corners)
        return image.crop((x, y, x + width, y + height))
    width = max(np.linalg.norm(corners[1] - corners[0]), np.linalg.norm(corners[2] - corners[3]))
    height = max(np.linalg.norm(corners[3] - corners[0]), np.linalg.norm(corners[2] - corners[1]))
    width, height = int(width), int(height)
    target = np.float32([[0, 0], [width-1, 0], [width-1, height-1], [0, height-1]])
    warp = cv2.getPerspectiveTransform(corners, target)
    return Image.fromarray(cv2.warpPerspective(np.asarray(image), warp, (width, height)))


def prepare():
    pdf = ROOT / 'hb10.pdf'
    assert hashlib.sha256(pdf.read_bytes()).hexdigest().upper() == '6BCF32B8E34246A34151968933107D90EE9E27C9AF9D653CB134A7D4BD585CF9'
    subprocess.run(['pdftoppm', '-f', '29', '-l', '30', '-r', '180', '-png', str(pdf), str(ROOT / 'hb10-page')], check=True)
    PHOTOS.mkdir(exist_ok=True)
    x01 = Image.open(ROOT / 'hb10-page-29.png').convert('RGB')
    cricket = Image.open(ROOT / 'hb10-page-30.png').convert('RGB')
    original = x01.crop((335, 1151, 1153, 1612))
    original.save(PHOTOS / 'original.png')
    x01.crop((335, 616, 1153, 1077)).save(PHOTOS / 'x01-ranking.png')
    cricket.crop((335, 319, 1153, 780)).save(PHOTOS / 'cricket-ranking.png')
    cricket_detail = cricket.crop((335, 854, 1153, 1315))
    cricket_detail.save(PHOTOS / 'cricket-original.png')
    cricket_cases(cricket_detail)
    dim = ImageEnhance.Brightness(original.resize((530, 299), Image.Resampling.BILINEAR)).enhance(0.5).filter(ImageFilter.GaussianBlur(0.8))
    dim = dim.resize(original.size, Image.Resampling.BILINEAR)
    dim.save(PHOTOS / 'dim-blur.png')
    ImageOps.autocontrast(dim).save(PHOTOS / 'dim-contrast.png')
    source = np.float32([[0, 0], [817, 0], [817, 460], [0, 460]])
    target = np.float32([[27, 16], [796, 4], [811, 446], [8, 427]])
    skewed = cv2.warpPerspective(np.asarray(original), cv2.getPerspectiveTransform(source, target), original.size)
    skewed = Image.fromarray(skewed)
    skewed.save(PHOTOS / 'perspective.png')
    rectified = corrected(skewed, perspective=True)
    if rectified is not None:
        rectified.save(PHOTOS / 'perspective-auto.png')
    for rotation in (90, 180, 270):
        original.rotate(rotation, expand=True).save(PHOTOS / f'rotation-{rotation}.png')
    background = Image.new('RGB', (1100, 750), (60, 53, 49))
    background.paste(original, (123, 151))
    background.save(PHOTOS / 'background.png')
    cropped_background = corrected(background, perspective=False)
    if cropped_background is not None:
        cropped_background.save(PHOTOS / 'background-auto.png')
    original.crop((0, 0, 818, 385)).save(PHOTOS / 'cropped.png')
    missing = original.copy()
    draw = ImageDraw.Draw(missing)
    draw.rectangle((0, 32, 215, 83), fill=(0, 0, 0))
    draw.rectangle((0, 315, 120, 341), fill=(0, 0, 0))
    draw.rectangle((586, 32, 815, 83), fill=(0, 0, 0))
    missing.save(PHOTOS / 'missing-labels.png')
    intermediate = original.copy()
    draw = ImageDraw.Draw(intermediate)
    draw.rectangle((220, 100, 810, 137), fill=(0, 0, 0))
    draw.text((240, 100), 'ZWISCHENSTAND', font=ImageFont.load_default(size=30), fill='white')
    intermediate.save(PHOTOS / 'intermediate.png')
    unfinished = original.copy()
    draw = ImageDraw.Draw(unfinished)
    draw.rectangle((450, 125, 590, 270), fill=(15, 15, 15))
    draw.text((470, 135), '50', font=ImageFont.load_default(size=100), fill='white')
    draw.rectangle((412, 413, 471, 454), fill=(15, 15, 15))
    unfinished.save(PHOTOS / 'intermediate-missing.png')
    other = original.copy()
    draw = ImageDraw.Draw(other)
    draw.rectangle((0, 0, 300, 26), fill=(0, 0, 0))
    draw.text((5, 2), 'COUNT UP', font=ImageFont.load_default(size=20), fill='white')
    other.save(PHOTOS / 'unknown-x01-like.png')
    orientation = Image.Exif()
    orientation[274] = 6
    original.rotate(90, expand=True).save(PHOTOS / 'exif-90.png', format='JPEG', quality=95, exif=orientation)




def cricket_cases(original):
    def save(name, image):
        image.save(PHOTOS / f'cricket-{name}.png')
    dim = ImageEnhance.Brightness(original.resize((530, 299), Image.Resampling.BILINEAR)).enhance(0.5).filter(ImageFilter.GaussianBlur(0.8))
    save('dim-blur', dim.resize(original.size, Image.Resampling.BILINEAR))
    source = np.float32([[0, 0], [817, 0], [817, 460], [0, 460]])
    target = np.float32([[27, 16], [796, 4], [811, 446], [8, 427]])
    save('perspective', Image.fromarray(cv2.warpPerspective(np.asarray(original), cv2.getPerspectiveTransform(source, target), original.size)))
    for rotation in (90, 180, 270):
        save(f'rotation-{rotation}', original.rotate(rotation, expand=True))
    background = Image.new('RGB', (1100, 750), (60, 53, 49))
    background.paste(original, (123, 151))
    save('background', background)
    save('cropped', original.crop((0, 0, 818, 281)))
    missing = original.copy()
    draw = ImageDraw.Draw(missing)
    draw.rectangle((0, 145, 150, 178), fill='black')
    draw.rectangle((700, 243, 817, 277), fill='black')
    save('missing-labels', missing)
    intermediate = original.copy()
    ImageDraw.Draw(intermediate).text((240, 40), 'ZWISCHENSTAND', font=ImageFont.load_default(size=30), fill='white')
    save('intermediate', intermediate)
    unknown = original.copy()
    draw = ImageDraw.Draw(unknown)
    draw.rectangle((0, 0, 300, 26), fill='black')
    draw.text((5, 2), 'COUNT UP', font=ImageFont.load_default(size=20), fill='white')
    save('unknown', unknown)


if __name__ == '__main__':
    prepare()
