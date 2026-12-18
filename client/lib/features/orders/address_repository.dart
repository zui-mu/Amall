import '../../core/api_exception.dart';
import '../auth/auth_http_client.dart';
import 'address.dart';

abstract interface class AddressRepository {
  Future<List<Address>> fetchAddresses();

  Future<Address> createAddress(AddressDraft draft);

  Future<Address> updateAddress(int id, AddressDraft draft);

  Future<void> deleteAddress(int id);
}

class DioAddressRepository implements AddressRepository {
  DioAddressRepository(this._client);

  final AuthHttpClient _client;

  @override
  Future<List<Address>> fetchAddresses() async {
    final data = await _client.getData('/addresses');
    if (data is! List) {
      throw ApiException.parsing('地址列表必须是数组');
    }
    return List<Address>.unmodifiable(data.map(Address.fromJson));
  }

  @override
  Future<Address> createAddress(AddressDraft draft) async {
    final data = await _client.postData('/addresses', data: draft.toJson());
    return Address.fromJson(data);
  }

  @override
  Future<Address> updateAddress(int id, AddressDraft draft) async {
    final data = await _client.patchData(
      '/addresses/$id',
      data: draft.toJson(),
    );
    return Address.fromJson(data);
  }

  @override
  Future<void> deleteAddress(int id) async {
    await _client.deleteData('/addresses/$id');
  }
}
