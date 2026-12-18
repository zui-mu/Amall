import '../../core/api_exception.dart';

class Address {
  const Address({
    required this.id,
    required this.recipient,
    required this.phone,
    required this.province,
    required this.city,
    required this.district,
    required this.detailAddress,
    required this.isDefault,
  });

  factory Address.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('地址数据必须是对象');
    }
    final map = Map<String, dynamic>.from(json);
    return Address(
      id: _readInt(map, 'id'),
      recipient: _readString(map, 'recipient'),
      phone: _readString(map, 'phone'),
      province: _readString(map, 'province'),
      city: _readString(map, 'city'),
      district: _readString(map, 'district'),
      detailAddress: _readString(map, 'detailAddress'),
      isDefault: _readBool(map, 'isDefault'),
    );
  }

  final int id;
  final String recipient;
  final String phone;
  final String province;
  final String city;
  final String district;
  final String detailAddress;
  final bool isDefault;

  String get fullAddress => '$province$city$district$detailAddress';
}

class AddressDraft {
  const AddressDraft({
    required this.recipient,
    required this.phone,
    required this.province,
    required this.city,
    required this.district,
    required this.detailAddress,
    this.isDefault = false,
  });

  factory AddressDraft.fromAddress(Address address, {bool? isDefault}) {
    return AddressDraft(
      recipient: address.recipient,
      phone: address.phone,
      province: address.province,
      city: address.city,
      district: address.district,
      detailAddress: address.detailAddress,
      isDefault: isDefault ?? address.isDefault,
    );
  }

  final String recipient;
  final String phone;
  final String province;
  final String city;
  final String district;
  final String detailAddress;
  final bool isDefault;

  Map<String, dynamic> toJson() => {
    'recipient': recipient,
    'phone': phone,
    'province': province,
    'city': city,
    'district': district,
    'detailAddress': detailAddress,
    'isDefault': isDefault,
  };
}

int _readInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is int) return value;
  throw ApiException.parsing('字段 $field 必须是整数');
}

String _readString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is String) return value;
  throw ApiException.parsing('字段 $field 必须是字符串');
}

bool _readBool(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is bool) return value;
  throw ApiException.parsing('字段 $field 必须是布尔值');
}
