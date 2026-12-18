import argparse
import importlib
import os
import sys
import time

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import studio as S


CATEGORY_MODULES = {
    range(101, 107): 'products_stationery',
    range(107, 113): 'products_digital',
    range(113, 119): 'products_apparel',
    range(119, 125): 'products_home',
    range(125, 131): 'products_food',
    range(131, 137): 'products_beauty',
}


def parse_args():
    argv = sys.argv
    if '--' in argv:
        argv = argv[argv.index('--') + 1:]
    else:
        argv = []
    parser = argparse.ArgumentParser()
    parser.add_argument('--kind', required=True, choices=['products', 'categories', 'banners'])
    parser.add_argument('--ids', default='')
    parser.add_argument('--variants', default='1,2')
    parser.add_argument('--out', required=True)
    parser.add_argument('--samples', type=int, default=40)
    return parser.parse_args(argv)


def module_for_product(product_id):
    for id_range, module_name in CATEGORY_MODULES.items():
        if product_id in id_range:
            return module_name
    raise ValueError(f'Unknown product id: {product_id}')


def render_products(args):
    ids = [int(item) for item in args.ids.split(',') if item.strip()] if args.ids else list(range(101, 137))
    variants = [int(item) for item in args.variants.split(',') if item.strip()]
    output_dir = os.path.join(args.out, 'products')
    os.makedirs(output_dir, exist_ok=True)
    loaded_modules = {}
    for product_id in ids:
        module_name = module_for_product(product_id)
        if module_name not in loaded_modules:
            loaded_modules[module_name] = importlib.import_module(module_name)
        module = loaded_modules[module_name]
        builder = module.BUILDERS.get(product_id)
        if builder is None:
            raise RuntimeError(f'No builder for product {product_id} in {module_name}')
        for variant in variants:
            started = time.time()
            S.reset_scene()
            S.setup_studio(res=(640, 640), samples=args.samples)
            camera_config = builder(variant) or {}
            S.set_camera(
                direction=camera_config.get('direction', (0.55, -1.0, 0.72)),
                target=camera_config.get('target'),
                lens=camera_config.get('lens', 66.0),
                margin=camera_config.get('margin', 0.84),
                zoom=camera_config.get('zoom', 1.0),
            )
            output_path = os.path.join(output_dir, f'{product_id}-{variant}.png')
            S.render_to(output_path)
            elapsed = time.time() - started
            print(f'RENDERED products {product_id}-{variant} {elapsed:.2f}s -> {output_path}', flush=True)


def main():
    args = parse_args()
    if args.kind == 'products':
        render_products(args)
    elif args.kind == 'categories':
        import categories_banners
        categories_banners.render_categories(args)
    else:
        import categories_banners
        categories_banners.render_banners(args)


if __name__ == '__main__':
    main()
