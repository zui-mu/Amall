import argparse
import csv
import hashlib
import json
import re
import sys
from itertools import combinations
from pathlib import Path

import numpy as np
from PIL import Image

PROJECT_ROOT = Path(__file__).resolve().parents[2]
CATALOG = PROJECT_ROOT / 'fixtures' / 'catalog.sql'


def catalog_references():
    text = CATALOG.read_text(encoding='utf-8')
    paths = sorted(set(re.findall(r"/images/(?:products|categories|banners)/[A-Za-z0-9_.\-]+\.png", text)))
    return paths


def sha256_file(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def dhash(image, crop=None, size=16):
    if crop is not None:
        width, height = image.size
        box = (int(width * crop[0]), int(height * crop[1]), int(width * crop[2]), int(height * crop[3]))
        image = image.crop(box)
    gray = image.convert('L').resize((size + 1, size), Image.Resampling.LANCZOS)
    array = np.asarray(gray, dtype=np.int16)
    return (array[:, 1:] > array[:, :-1]).flatten()


def hamming(left, right):
    return int(np.count_nonzero(left != right))


def small_rgb(image, crop=None, size=64):
    if crop is not None:
        width, height = image.size
        box = (int(width * crop[0]), int(height * crop[1]), int(width * crop[2]), int(height * crop[3]))
        image = image.crop(box)
    return np.asarray(image.convert('RGB').resize((size, size), Image.Resampling.LANCZOS), dtype=np.float32)


def mean_abs_diff(left, right):
    return float(np.abs(left - right).mean())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--images-root', required=True)
    parser.add_argument('--manifest', default='')
    parser.add_argument('--json-out', default='')
    args = parser.parse_args()
    images_root = Path(args.images_root)
    manifest_path = Path(args.manifest) if args.manifest else images_root / 'manifest.csv'
    failures = []
    report = {}

    refs = catalog_references()
    expected = set(refs)
    actual = sorted(
        f'/images/{directory}/{path.name}'
        for directory in ('products', 'categories', 'banners')
        for path in (images_root / directory).glob('*.png')
    )
    expected_dirs = {'products': 72, 'categories': 6, 'banners': 3}
    counts = {directory: len(list((images_root / directory).glob('*.png'))) for directory in expected_dirs}
    report['counts'] = counts
    report['catalog_reference_count'] = len(expected)
    if counts != expected_dirs:
        failures.append(f'Image counts mismatch: {counts}')
    if expected != set(actual):
        missing = sorted(expected - set(actual))
        extra = sorted(set(actual) - expected)
        failures.append(f'Catalog references mismatch: missing={missing}, extra={extra}')
    if len(refs) != 81:
        failures.append(f'Expected 81 unique catalog image references, got {len(refs)}')

    images = {}
    hashes = {}
    metadata = {}
    for relative in actual:
        path = images_root / relative[len('/images/'):]
        raw = path.read_bytes()
        if raw[:8] != b'\x89PNG\r\n\x1a\n':
            failures.append(f'Not a PNG signature: {relative}')
        try:
            with Image.open(path) as image:
                image.verify()
            image = Image.open(path)
            image.load()
        except Exception as error:
            failures.append(f'Decode failed: {relative}: {error}')
            continue
        if image.format != 'PNG':
            failures.append(f'Format is not PNG: {relative} ({image.format})')
        expected_size = (640, 640) if relative.startswith('/images/products/') else ((240, 240) if relative.startswith('/images/categories/') else (1200, 420))
        if image.size != expected_size:
            failures.append(f'Wrong dimensions: {relative}: {image.size}, expected {expected_size}')
        digest = hashlib.sha256(raw).hexdigest()
        hashes.setdefault(digest, []).append(relative)
        images[relative] = image.convert('RGB')
        metadata[relative] = {'width': image.width, 'height': image.height, 'size_bytes': len(raw), 'sha256': digest}

    duplicate_groups = [group for group in hashes.values() if len(group) > 1]
    report['exact_unique_sha256'] = len(hashes)
    report['exact_duplicate_groups'] = duplicate_groups
    if duplicate_groups:
        failures.append(f'Exact duplicate images: {duplicate_groups}')

    product_paths = [path for path in actual if path.startswith('/images/products/')]
    dhash_full = {}
    dhash_center = {}
    rgb_small = {}
    for path in product_paths:
        image = images[path]
        dhash_full[path] = dhash(image)
        dhash_center[path] = dhash(image, crop=(0.1, 0.1, 0.9, 0.9))
        rgb_small[path] = small_rgb(image)

    pair_metrics = []
    near_duplicates = []
    for left, right in combinations(product_paths, 2):
        full_distance = hamming(dhash_full[left], dhash_full[right])
        center_distance = hamming(dhash_center[left], dhash_center[right])
        rgb_distance = mean_abs_diff(rgb_small[left], rgb_small[right])
        pair_metrics.append((full_distance, center_distance, rgb_distance, left, right))
        if (full_distance <= 14 and rgb_distance < 4.0) or (center_distance <= 12 and rgb_distance < 3.0):
            near_duplicates.append({
                'left': left,
                'right': right,
                'dhash_full': full_distance,
                'dhash_center': center_distance,
                'rgb_mae': round(rgb_distance, 3),
            })
    if pair_metrics:
        min_pair = min(pair_metrics, key=lambda item: (item[0], item[2]))
        min_rgb = min(pair_metrics, key=lambda item: item[2])
        report['product_pairs'] = {
            'pair_count': len(pair_metrics),
            'min_dhash_full': min_pair[0],
            'min_dhash_pair': [min_pair[3], min_pair[4]],
            'min_rgb_mae': round(min_rgb[2], 3),
            'min_rgb_pair': [min_rgb[3], min_rgb[4]],
            'near_duplicate_count': len(near_duplicates),
            'near_duplicates': near_duplicates,
        }
    if near_duplicates:
        failures.append(f'Near duplicate product images detected: {near_duplicates[:5]}')

    pair_diffs = []
    cover_detail_failures = []
    for product_id in range(101, 137):
        cover = f'/images/products/{product_id}-1.png'
        detail = f'/images/products/{product_id}-2.png'
        full_distance = hamming(dhash_full[cover], dhash_full[detail])
        center_distance = hamming(dhash_center[cover], dhash_center[detail])
        rgb_distance = mean_abs_diff(rgb_small[cover], rgb_small[detail])
        center_rgb = mean_abs_diff(small_rgb(images[cover], crop=(0.1, 0.1, 0.9, 0.9)), small_rgb(images[detail], crop=(0.1, 0.1, 0.9, 0.9)))
        entry = {
            'product_id': product_id,
            'dhash_full': full_distance,
            'dhash_center': center_distance,
            'rgb_mae': round(rgb_distance, 3),
            'center_rgb_mae': round(center_rgb, 3),
        }
        pair_diffs.append(entry)
        if (full_distance < 14 and rgb_distance < 4.0) or (center_distance < 12 and center_rgb < 3.0):
            cover_detail_failures.append(entry)
    report['cover_detail_differences'] = {
        'pairs': pair_diffs,
        'min_dhash_full': min(item['dhash_full'] for item in pair_diffs),
        'min_dhash_center': min(item['dhash_center'] for item in pair_diffs),
        'min_rgb_mae': min(item['rgb_mae'] for item in pair_diffs),
        'min_center_rgb_mae': min(item['center_rgb_mae'] for item in pair_diffs),
        'insufficient_pairs': cover_detail_failures,
    }
    if cover_detail_failures:
        failures.append(f'Cover/detail differences insufficient: {cover_detail_failures}')

    manifest_rows = []
    required_columns = [
        'path', 'type', 'related_id', 'description', 'source', 'license',
        'product_name', 'usage', 'source_url', 'acquisition_method',
        'width', 'height', 'size_bytes', 'sha256',
    ]
    if not manifest_path.exists():
        failures.append(f'Manifest missing: {manifest_path}')
    else:
        with manifest_path.open('r', encoding='utf-8-sig', newline='') as handle:
            reader = csv.DictReader(handle)
            if reader.fieldnames != required_columns:
                failures.append(f'Manifest columns mismatch: {reader.fieldnames}')
            manifest_rows = list(reader)
        if len(manifest_rows) != 81:
            failures.append(f'Manifest rows expected 81, got {len(manifest_rows)}')
        manifest_paths = [row.get('path', '') for row in manifest_rows]
        if sorted(manifest_paths) != actual:
            failures.append('Manifest paths do not match actual image files')
        for row in manifest_rows:
            path = row.get('path', '')
            if path not in metadata:
                continue
            meta = metadata[path]
            if row.get('sha256') != meta['sha256']:
                failures.append(f'Manifest sha256 mismatch for {path}')
            if int(row.get('width', 0)) != meta['width'] or int(row.get('height', 0)) != meta['height']:
                failures.append(f'Manifest dimensions mismatch for {path}')
            if int(row.get('size_bytes', 0)) != meta['size_bytes']:
                failures.append(f'Manifest size mismatch for {path}')
            for field in ('source', 'license', 'usage', 'acquisition_method'):
                if not row.get(field, '').strip():
                    failures.append(f'Manifest missing {field} for {path}')
            if row.get('type') == 'product' and not row.get('product_name', '').strip():
                failures.append(f'Manifest missing product_name for {path}')
    report['manifest'] = {
        'path': str(manifest_path),
        'rows': len(manifest_rows),
        'columns': required_columns,
    }
    total_bytes = sum(item['size_bytes'] for item in metadata.values())
    report['total_png_bytes'] = total_bytes
    report['total_png_mb'] = round(total_bytes / (1024 * 1024), 3)
    report['failures'] = failures
    report['passed'] = not failures
    text = json.dumps(report, ensure_ascii=False, indent=2)
    if args.json_out:
        Path(args.json_out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.json_out).write_text(text, encoding='utf-8')
    print(text)
    if failures:
        sys.exit(1)


if __name__ == '__main__':
    main()
