import argparse
import csv
import hashlib
import re
from pathlib import Path

from PIL import Image

PROJECT_ROOT = Path(__file__).resolve().parents[2]
CATALOG = PROJECT_ROOT / 'fixtures' / 'catalog.sql'

COLUMNS = [
    'path',
    'type',
    'related_id',
    'description',
    'source',
    'license',
    'product_name',
    'usage',
    'source_url',
    'acquisition_method',
    'width',
    'height',
    'size_bytes',
    'sha256',
]

RENDER_SOURCE = '原创 3D 渲染（Blender Cycles） fixtures/asset_pipeline/render_assets.py'
RENDER_BANNER_SOURCE = '原创 3D 渲染 + Pillow 排版 fixtures/asset_pipeline/render_assets.py + fixtures/asset_pipeline/compose_assets.py'
LICENSE = '项目原创生成，仅用于 Amall 课程演示；非实拍照片，无第三方版权素材'
METHOD_3D = 'Blender 5.2.3 LTS Cycles 3D 建模与摄影棚灯光渲染（原创生成）'
METHOD_ICON = 'Blender 5.2.3 LTS Cycles 3D 图标渲染 + Pillow LANCZOS 缩放（原创生成）'
METHOD_BANNER = 'Blender 5.2.3 LTS Cycles 3D 场景渲染 + Pillow 微软雅黑中文排版合成（原创生成）'


def load_catalog():
    text = CATALOG.read_text(encoding='utf-8')
    categories = {}
    for match in re.finditer(r"^\((\d+),\s*'([^']+)',\s*'/images/categories/([^']+)\.png'", text, re.M):
        categories[int(match.group(1))] = {'name': match.group(2), 'slug': match.group(3)}
    products = {}
    for match in re.finditer(
        r"^\((\d+),\s*(\d+),\s*'([^']+)',\s*'[^']*',\s*'/images/products/\1-1\.png'",
        text,
        re.M,
    ):
        products[int(match.group(1))] = {'name': match.group(3), 'category_id': int(match.group(2))}
    banners = {}
    for match in re.finditer(
        r"^\((\d+),\s*'/images/banners/(banner-\d+)\.png',\s*'(\w+)',\s*(\d+),",
        text,
        re.M,
    ):
        banners[int(match.group(1))] = {
            'file': match.group(2),
            'target_type': match.group(3),
            'target_id': int(match.group(4)),
        }
    return categories, products, banners


def image_metadata(path):
    raw = path.read_bytes()
    image = Image.open(path)
    image.load()
    return {
        'width': image.width,
        'height': image.height,
        'size_bytes': len(raw),
        'sha256': hashlib.sha256(raw).hexdigest(),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--images-root', required=True)
    args = parser.parse_args()
    images_root = Path(args.images_root)
    categories, products, banners = load_catalog()

    rows = []
    for category_id in sorted(categories):
        info = categories[category_id]
        relative = f'/images/categories/{info["slug"]}.png'
        path = images_root / 'categories' / f'{info["slug"]}.png'
        meta = image_metadata(path)
        rows.append({
            'path': relative,
            'type': 'category',
            'related_id': category_id,
            'description': f'{info["name"]}分类图标',
            'source': RENDER_SOURCE,
            'license': LICENSE,
            'product_name': '',
            'usage': '分类图标',
            'source_url': '',
            'acquisition_method': METHOD_ICON,
            **meta,
        })
    for product_id in sorted(products):
        info = products[product_id]
        for variant, label, usage in ((1, '封面', '商品封面'), (2, '细节图', '商品详情')):
            relative = f'/images/products/{product_id}-{variant}.png'
            path = images_root / 'products' / f'{product_id}-{variant}.png'
            meta = image_metadata(path)
            rows.append({
                'path': relative,
                'type': 'product',
                'related_id': product_id,
                'description': f'{info["name"]} {label}',
                'source': RENDER_SOURCE,
                'license': LICENSE,
                'product_name': info['name'],
                'usage': usage,
                'source_url': '',
                'acquisition_method': METHOD_3D,
                **meta,
            })
    banner_titles = {1: '拾光优选 · 新客特惠', 2: '特惠推荐', 3: '一站买全'}
    for banner_id in sorted(banners):
        info = banners[banner_id]
        relative = f'/images/banners/{info["file"]}.png'
        path = images_root / 'banners' / f'{info["file"]}.png'
        meta = image_metadata(path)
        rows.append({
            'path': relative,
            'type': 'banner',
            'related_id': info['target_id'],
            'description': f'{banner_titles[banner_id]} 轮播图',
            'source': RENDER_BANNER_SOURCE,
            'license': LICENSE,
            'product_name': '',
            'usage': '首页轮播',
            'source_url': '',
            'acquisition_method': METHOD_BANNER,
            **meta,
        })

    manifest_path = images_root / 'manifest.csv'
    with manifest_path.open('w', encoding='utf-8-sig', newline='') as handle:
        writer = csv.DictWriter(handle, fieldnames=COLUMNS, quoting=csv.QUOTE_ALL)
        writer.writeheader()
        writer.writerows(rows)
    print(f'MANIFEST_WRITTEN={manifest_path} ROWS={len(rows)}')


if __name__ == '__main__':
    main()
