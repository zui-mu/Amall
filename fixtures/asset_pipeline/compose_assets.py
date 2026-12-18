import argparse
import os
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PROJECT_ROOT = Path(__file__).resolve().parents[2]
CATALOG = PROJECT_ROOT / 'fixtures' / 'catalog.sql'
FONT_REGULAR = r'C:\Windows\Fonts\msyh.ttc'
FONT_BOLD = r'C:\Windows\Fonts\msyhbd.ttc'


def load_catalog_metadata():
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
        product_id = int(match.group(1))
        products[product_id] = {
            'name': match.group(3),
            'category_id': int(match.group(2)),
        }
    return categories, products


def font(path, size):
    return ImageFont.truetype(path, size)


def fit_font(draw, text, path, max_size, max_width, min_size=24):
    size = max_size
    while size > min_size:
        candidate = font(path, size)
        box = draw.textbbox((0, 0), text, font=candidate)
        if box[2] - box[0] <= max_width:
            return candidate
        size -= 2
    return font(path, min_size)


def optimize_products(staging):
    product_dir = Path(staging) / 'products'
    for path in sorted(product_dir.glob('*.png')):
        image = Image.open(path)
        image.load()
        if image.mode != 'RGB':
            image = image.convert('RGB')
        temp_path = path.with_name(path.stem + '.optimized.png')
        image.save(temp_path, format='PNG', optimize=True, compress_level=9)
        os.replace(temp_path, path)


def resize_categories(staging):
    raw_dir = Path(staging) / '_raw_categories'
    out_dir = Path(staging) / 'categories'
    out_dir.mkdir(parents=True, exist_ok=True)
    for name in ('digital', 'apparel', 'home', 'food', 'beauty', 'stationery'):
        raw_path = raw_dir / f'{name}.png'
        if not raw_path.exists():
            raise FileNotFoundError(raw_path)
        image = Image.open(raw_path).convert('RGB').resize((240, 240), Image.Resampling.LANCZOS)
        image.save(out_dir / f'{name}.png', format='PNG', optimize=True)


def draw_banners(staging):
    raw_dir = Path(staging) / '_raw_banners'
    out_dir = Path(staging) / 'banners'
    out_dir.mkdir(parents=True, exist_ok=True)
    designs = [
        {
            'file': 'banner-1.png',
            'eyebrow': 'SHIGUANG SELECT  ·  拾光优选',
            'title': '拾光优选 · 新客特惠',
            'subtitle': '横线笔记本 · 记录每一页日常',
            'caption': '文具办公  ·  精选推荐',
            'title_color': (96, 52, 43),
            'subtitle_color': (91, 66, 56),
            'eyebrow_color': (157, 98, 76),
            'accent': (168, 73, 56),
            'caption_color': (145, 101, 80),
        },
        {
            'file': 'banner-2.png',
            'eyebrow': 'SHIGUANG SELECT  ·  拾光优选',
            'title': '特惠推荐',
            'subtitle': '认真挑选 · 日常好物',
            'caption': '精选好物  ·  温暖日常',
            'title_color': (252, 244, 231),
            'subtitle_color': (250, 236, 218),
            'eyebrow_color': (250, 223, 196),
            'accent': (244, 208, 161),
            'caption_color': (248, 224, 201),
        },
        {
            'file': 'banner-3.png',
            'eyebrow': 'SHIGUANG SELECT  ·  拾光优选',
            'title': '一站买全',
            'subtitle': '成套搭配 · 省心选购',
            'caption': '文具收纳  ·  居家日用',
            'title_color': (251, 246, 236),
            'subtitle_color': (241, 235, 219),
            'eyebrow_color': (230, 225, 202),
            'accent': (225, 195, 137),
            'caption_color': (232, 226, 206),
        },
    ]
    for design in designs:
        raw_path = raw_dir / design['file']
        if not raw_path.exists():
            raise FileNotFoundError(raw_path)
        image = Image.open(raw_path).convert('RGB')
        if image.size != (1200, 420):
            raise ValueError(f'Unexpected banner size {image.size} for {raw_path}')
        draw = ImageDraw.Draw(image)
        left = 70
        max_text_width = 610
        accent = design['accent']
        draw.rounded_rectangle((left, 66, left + 46, 70), radius=2, fill=accent)
        eyebrow_font = font(FONT_REGULAR, 18)
        draw.text((left, 82), design['eyebrow'], font=eyebrow_font, fill=design['eyebrow_color'])
        title_font = fit_font(draw, design['title'], FONT_BOLD, 60, max_text_width, min_size=42)
        draw.text((left - 2, 112), design['title'], font=title_font, fill=design['title_color'])
        subtitle_font = fit_font(draw, design['subtitle'], FONT_REGULAR, 28, max_text_width, min_size=22)
        draw.text((left, 212), design['subtitle'], font=subtitle_font, fill=design['subtitle_color'])
        draw.line((left, 274, left + 72, 274), fill=accent, width=3)
        caption_font = font(FONT_REGULAR, 18)
        draw.text((left + 86, 263), design['caption'], font=caption_font, fill=design['caption_color'])
        # Soft readability band is intentionally avoided; text sits on the clean left safe area.
        image.save(out_dir / design['file'], format='PNG', optimize=True)


def paste_thumb(canvas, image_path, x, y, size):
    image = Image.open(image_path).convert('RGB').resize((size, size), Image.Resampling.LANCZOS)
    canvas.paste(image, (x, y))


def build_product_overview(staging, name, variant, title_text, categories, products, output_path):
    cols = 6
    cell_w = 244
    gap = 14
    margin = 32
    thumb = 236
    label_h = 48
    row_h = thumb + label_h + 12
    width = 1600
    header_h = 86
    rows = 6
    height = header_h + rows * row_h + 24
    canvas = Image.new('RGB', (width, height), (247, 242, 233))
    draw = ImageDraw.Draw(canvas)
    title_font = font(FONT_BOLD, 30)
    sub_font = font(FONT_REGULAR, 17)
    label_font = font(FONT_REGULAR, 17)
    draw.text((margin, 22), title_text, font=title_font, fill=(59, 44, 36))
    draw.text((margin, 58), '拾光优选 · 原创 3D 渲染素材审核总览（仅审核图含编号与名称，正式商品图不含文字）', font=sub_font, fill=(132, 105, 86))
    for index, product_id in enumerate(range(101, 137)):
        row = index // cols
        col = index % cols
        x = margin + col * (cell_w + gap)
        y = header_h + row * row_h
        image_path = Path(staging) / 'products' / f'{product_id}-{variant}.png'
        paste_thumb(canvas, image_path, x + (cell_w - thumb) // 2, y, thumb)
        label = f'{product_id}  {products[product_id]["name"]}'
        draw.text((x + 4, y + thumb + 10), label, font=label_font, fill=(70, 52, 43))
        category_name = categories[products[product_id]['category_id']]['name']
        draw.text((x + 4, y + thumb + 31), category_name, font=font(FONT_REGULAR, 13), fill=(155, 128, 107))
    canvas.save(output_path, format='PNG', optimize=True)


def build_category_overview(staging, categories, output_path):
    width = 1600
    height = 410
    canvas = Image.new('RGB', (width, height), (247, 242, 233))
    draw = ImageDraw.Draw(canvas)
    draw.text((32, 22), '拾光优选 · 分类图标审核总览', font=font(FONT_BOLD, 30), fill=(59, 44, 36))
    draw.text((32, 58), '统一 3D 棚拍风格，240×240，不嵌入分类文字', font=font(FONT_REGULAR, 17), fill=(132, 105, 86))
    order = [1, 2, 3, 4, 5, 6]
    cell_w = 244
    gap = 14
    margin = 32
    for index, category_id in enumerate(order):
        info = categories[category_id]
        x = margin + index * (cell_w + gap)
        y = 92
        image_path = Path(staging) / 'categories' / f'{info["slug"]}.png'
        image = Image.open(image_path).convert('RGB').resize((230, 230), Image.Resampling.LANCZOS)
        canvas.paste(image, (x + 6, y))
        draw.text((x + 6, y + 240), info['name'], font=font(FONT_BOLD, 20), fill=(70, 52, 43))
        draw.text((x + 6, y + 270), f'{info["slug"]}.png · 240×240', font=font(FONT_REGULAR, 15), fill=(155, 128, 107))
    canvas.save(output_path, format='PNG', optimize=True)


def build_banner_overview(staging, output_path):
    labels = [
        ('banner-1.png', '拾光优选 · 新客特惠  →  PRODUCT 101 横线笔记本'),
        ('banner-2.png', '特惠推荐  →  SECTION special'),
        ('banner-3.png', '一站买全  →  SECTION bundle'),
    ]
    width = 1280
    margin = 40
    header_h = 78
    item_label_h = 34
    banner_h = 420
    gap = 22
    height = header_h + len(labels) * (item_label_h + banner_h + gap) + 20
    canvas = Image.new('RGB', (width, height), (247, 242, 233))
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 20), '拾光优选 · 首页轮播图审核总览', font=font(FONT_BOLD, 30), fill=(59, 44, 36))
    draw.text((margin, 56), '1200×420；文字由 Pillow 使用微软雅黑排版，左对齐安全区，不写死价格', font=font(FONT_REGULAR, 17), fill=(132, 105, 86))
    y = header_h
    for filename, label in labels:
        draw.text((margin, y), label, font=font(FONT_REGULAR, 18), fill=(70, 52, 43))
        y += item_label_h
        image = Image.open(Path(staging) / 'banners' / filename).convert('RGB')
        canvas.paste(image, (margin, y))
        y += banner_h + gap
    canvas.save(output_path, format='PNG', optimize=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--staging', required=True)
    parser.add_argument('--overviews', default='')
    args = parser.parse_args()
    staging = Path(args.staging)
    overviews = Path(args.overviews) if args.overviews else staging / 'overviews'
    overviews.mkdir(parents=True, exist_ok=True)
    categories, products = load_catalog_metadata()
    optimize_products(staging)
    resize_categories(staging)
    draw_banners(staging)
    build_product_overview(
        staging,
        'm0-061-products-overview.png',
        1,
        '拾光优选 · 36 件商品封面图总览',
        categories,
        products,
        overviews / 'm0-061-products-overview.png',
    )
    build_product_overview(
        staging,
        'm0-061-details-overview.png',
        2,
        '拾光优选 · 36 件商品详情图总览',
        categories,
        products,
        overviews / 'm0-061-details-overview.png',
    )
    build_category_overview(staging, categories, overviews / 'm0-061-categories-overview.png')
    build_banner_overview(staging, overviews / 'm0-061-banners-overview.png')
    print('COMPOSED_CATEGORIES=6 COMPOSED_BANNERS=3 OVERVIEWS=4')


if __name__ == '__main__':
    main()
