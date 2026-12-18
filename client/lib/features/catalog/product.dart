import '../../core/api_exception.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.minPriceCent,
    required this.coverUrl,
    required this.inStock,
  });

  factory Product.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('商品数据必须是对象，实际为 ${json.runtimeType}');
    }
    final map = Map<String, dynamic>.from(json);
    return Product(
      id: _readInt(map, 'id'),
      name: _readString(map, 'name'),
      minPriceCent: _readInt(map, 'minPriceCent'),
      coverUrl: _readOptionalString(map, 'coverUrl'),
      inStock: _readBool(map, 'inStock'),
    );
  }

  final int id;
  final String name;
  final int minPriceCent;
  final String coverUrl;
  final bool inStock;
}

int _readInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is int) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是整数，实际为 ${value.runtimeType}');
}

String _readString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is String) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是字符串，实际为 ${value.runtimeType}');
}

String _readOptionalString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) {
    return '';
  }
  if (value is String) {
    return value.trim();
  }
  throw ApiException.parsing('字段 $field 必须是字符串，实际为 ${value.runtimeType}');
}

bool _readBool(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is bool) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是布尔值，实际为 ${value.runtimeType}');
}

class ProductSku {
  const ProductSku({
    required this.id,
    required this.specName,
    required this.priceCent,
    required this.stock,
    required this.inStock,
  });

  factory ProductSku.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('规格数据必须是对象，实际为 ${json.runtimeType}');
    }
    final map = Map<String, dynamic>.from(json);
    final priceCent = _readInt(map, 'priceCent');
    final stock = _readInt(map, 'stock');
    if (priceCent < 0) {
      throw ApiException.parsing('字段 priceCent 不能为负数');
    }
    if (stock < 0) {
      throw ApiException.parsing('字段 stock 不能为负数');
    }
    return ProductSku(
      id: _readInt(map, 'id'),
      specName: _readString(map, 'specName'),
      priceCent: priceCent,
      stock: stock,
      inStock: _readBool(map, 'inStock'),
    );
  }

  final int id;
  final String specName;
  final int priceCent;
  final int stock;
  final bool inStock;
}

class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    required this.description,
    required this.coverUrl,
    required this.images,
    required this.minPriceCent,
    required this.inStock,
    required this.skus,
  });

  factory ProductDetail.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('商品详情数据必须是对象，实际为 ${json.runtimeType}');
    }
    final map = Map<String, dynamic>.from(json);
    final rawImages = map['images'];
    if (rawImages is! List) {
      throw ApiException.parsing(
        '字段 images 必须是数组，实际为 ${rawImages.runtimeType}',
      );
    }
    final images = <String>[];
    for (var index = 0; index < rawImages.length; index++) {
      final image = rawImages[index];
      if (image is! String) {
        throw ApiException.parsing(
          '字段 images[$index] 必须是字符串，实际为 ${image.runtimeType}',
        );
      }
      final trimmed = image.trim();
      if (trimmed.isNotEmpty) {
        images.add(trimmed);
      }
    }
    final coverUrl = _readOptionalString(map, 'coverUrl');
    if (images.isEmpty && coverUrl.isNotEmpty) {
      images.add(coverUrl);
    }
    final rawSkus = map['skus'];
    if (rawSkus is! List) {
      throw ApiException.parsing('字段 skus 必须是数组，实际为 ${rawSkus.runtimeType}');
    }
    final skus = <ProductSku>[];
    for (var index = 0; index < rawSkus.length; index++) {
      skus.add(ProductSku.fromJson(rawSkus[index]));
    }
    return ProductDetail(
      id: _readInt(map, 'id'),
      categoryId: _readInt(map, 'categoryId'),
      categoryName: _readString(map, 'categoryName'),
      name: _readString(map, 'name'),
      description: _readOptionalString(map, 'description'),
      coverUrl: coverUrl,
      images: List<String>.unmodifiable(images),
      minPriceCent: _readInt(map, 'minPriceCent'),
      inStock: _readBool(map, 'inStock'),
      skus: List<ProductSku>.unmodifiable(skus),
    );
  }

  final int id;
  final int categoryId;
  final String categoryName;
  final String name;
  final String description;
  final String coverUrl;
  final List<String> images;
  final int minPriceCent;
  final bool inStock;
  final List<ProductSku> skus;
}
