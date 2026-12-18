import '../../../core/api_exception.dart';
import 'home_json_utils.dart';

enum BannerTargetType {
  product('PRODUCT'),
  section('SECTION');

  const BannerTargetType(this.wireValue);

  final String wireValue;

  static BannerTargetType fromWire(String value) {
    return switch (value) {
      'PRODUCT' => product,
      'SECTION' => section,
      _ => throw ApiException.parsing('字段 targetType 不支持的取值：$value'),
    };
  }
}

class BannerItem {
  const BannerItem({
    required this.id,
    required this.imageUrl,
    required this.targetType,
    required this.targetId,
    required this.sortOrder,
  });

  factory BannerItem.fromJson(dynamic json) {
    final map = readJsonObject(json, '轮播');
    return BannerItem(
      id: readRequiredPositiveInt(map, 'id'),
      imageUrl: readOptionalString(map, 'imageUrl'),
      targetType: BannerTargetType.fromWire(
        readRequiredString(map, 'targetType'),
      ),
      targetId: readRequiredPositiveInt(map, 'targetId'),
      sortOrder: readRequiredInt(map, 'sortOrder'),
    );
  }

  final int id;
  final String imageUrl;
  final BannerTargetType targetType;
  final int targetId;
  final int sortOrder;
}
