import 'package:amall/app/theme.dart';
import 'package:amall/features/auth/auth_models.dart';
import 'package:amall/features/auth/session_controller.dart';
import 'package:amall/features/mine/mine_page.dart';
import 'package:amall/features/orders/address.dart';
import 'package:amall/features/orders/address_page.dart';
import 'package:amall/features/orders/address_repository.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAddressRepository implements AddressRepository {
  final List<Address> addresses = [];
  int _nextId = 1;

  @override
  Future<List<Address>> fetchAddresses() async => List.unmodifiable(addresses);

  @override
  Future<Address> createAddress(AddressDraft draft) async {
    final isDefault = draft.isDefault || addresses.isEmpty;
    if (isDefault) {
      for (var i = 0; i < addresses.length; i++) {
        addresses[i] = _copy(addresses[i], isDefault: false);
      }
    }
    final created = Address(
      id: _nextId++,
      recipient: draft.recipient,
      phone: draft.phone,
      province: draft.province,
      city: draft.city,
      district: draft.district,
      detailAddress: draft.detailAddress,
      isDefault: isDefault,
    );
    addresses.add(created);
    return created;
  }

  @override
  Future<Address> updateAddress(int id, AddressDraft draft) async {
    final index = addresses.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('not found');
    if (draft.isDefault) {
      for (var i = 0; i < addresses.length; i++) {
        addresses[i] = _copy(addresses[i], isDefault: false);
      }
    }
    final updated = Address(
      id: id,
      recipient: draft.recipient,
      phone: draft.phone,
      province: draft.province,
      city: draft.city,
      district: draft.district,
      detailAddress: draft.detailAddress,
      isDefault: draft.isDefault,
    );
    addresses[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteAddress(int id) async {
    final index = addresses.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final wasDefault = addresses[index].isDefault;
    addresses.removeAt(index);
    if (wasDefault && addresses.isNotEmpty) {
      addresses[0] = _copy(addresses[0], isDefault: true);
    }
  }

  Address _copy(Address address, {required bool isDefault}) {
    return Address(
      id: address.id,
      recipient: address.recipient,
      phone: address.phone,
      province: address.province,
      city: address.city,
      district: address.district,
      detailAddress: address.detailAddress,
      isDefault: isDefault,
    );
  }
}

SessionController _authenticatedSession() {
  final session = SessionController.guest();
  session.status.value = SessionStatus.authenticated;
  session.user.value = const AuthUser(
    id: 1,
    account: 'demo_a',
    nickname: '拾光用户A',
    avatarUrl: '',
  );
  return session;
}

Future<void> _fillAddressForm(
  WidgetTester tester, {
  required String recipient,
  required String phone,
  String detail = '演示大道 1 号',
  bool defaultEnabled = false,
}) async {
  await tester.enterText(find.byKey(const Key('address-recipient')), recipient);
  await tester.enterText(find.byKey(const Key('address-phone')), phone);
  await tester.enterText(find.byKey(const Key('address-province')), '演示省');
  await tester.enterText(find.byKey(const Key('address-city')), '演示市');
  await tester.enterText(find.byKey(const Key('address-district')), '演示区');
  await tester.enterText(find.byKey(const Key('address-detail')), detail);
  final switchFinder = find.byKey(const Key('address-default-switch'));
  final current = tester.widget<SwitchListTile>(switchFinder).value;
  if (current != defaultEnabled) {
    await tester.tap(switchFinder);
    await tester.pump();
  }
  await tester.ensureVisible(find.byKey(const Key('address-save')));
  await tester.tap(find.byKey(const Key('address-save')));
  await tester.pumpAndSettle();
}

void main() {
  group('AddressPage management', () {
    testWidgets('empty, add, edit, set default, delete flow works', (tester) async {
      final repo = _FakeAddressRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AddressPage(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('address-empty')), findsOneWidget);
      expect(find.text('暂无收货地址'), findsOneWidget);

      await tester.tap(find.byKey(const Key('address-add')));
      await tester.pumpAndSettle();
      await _fillAddressForm(
        tester,
        recipient: '张三',
        phone: '13800000001',
      );
      expect(find.byKey(const Key('address-item-1')), findsOneWidget);
      expect(find.text('张三'), findsOneWidget);
      expect(find.byKey(const Key('address-default-badge-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('address-add')));
      await tester.pumpAndSettle();
      await _fillAddressForm(
        tester,
        recipient: '李四',
        phone: '13800000002',
        detail: '演示路 2 号',
      );
      expect(find.byKey(const Key('address-item-2')), findsOneWidget);
      expect(find.byKey(const Key('address-default-badge-2')), findsNothing);

      await tester.tap(find.byKey(const Key('address-set-default-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('address-default-badge-2')), findsOneWidget);
      expect(find.byKey(const Key('address-default-badge-1')), findsNothing);

      await tester.tap(find.byKey(const Key('address-edit-2')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('address-recipient')), '李四改');
      await tester.ensureVisible(find.byKey(const Key('address-save')));
      await tester.tap(find.byKey(const Key('address-save')));
      await tester.pumpAndSettle();
      expect(find.text('李四改'), findsOneWidget);

      await tester.tap(find.byKey(const Key('address-delete-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('address-delete-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('address-delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('address-item-1')), findsNothing);
      expect(find.byKey(const Key('address-item-2')), findsOneWidget);

      await tester.tap(find.byKey(const Key('address-delete-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('address-delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('address-empty')), findsOneWidget);
      expect(repo.addresses, isEmpty);
    });

    testWidgets('form validates required fields and phone format', (tester) async {
      final repo = _FakeAddressRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AddressEditPage(repository: repo),
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('address-save')));
      await tester.tap(find.byKey(const Key('address-save')));
      await tester.pumpAndSettle();
      expect(find.text('请输入收货人'), findsOneWidget);
      expect(find.text('请输入手机号码'), findsOneWidget);
      expect(repo.addresses, isEmpty);

      await tester.enterText(find.byKey(const Key('address-phone')), '12345');
      await tester.ensureVisible(find.byKey(const Key('address-save')));
      await tester.tap(find.byKey(const Key('address-save')));
      await tester.pumpAndSettle();
      expect(find.text('请输入 11 位有效手机号码'), findsOneWidget);
      expect(repo.addresses, isEmpty);
    });
  });

  group('Mine address selection retention', () {
    testWidgets('selected address stays when re-entering and cancelling selection', (
      tester,
    ) async {
      final repo = _FakeAddressRepository();
      await repo.createAddress(
        const AddressDraft(
          recipient: '张三',
          phone: '13800000001',
          province: '演示省',
          city: '演示市',
          district: '演示区',
          detailAddress: '演示大道 1 号',
          isDefault: true,
        ),
      );
      final session = _authenticatedSession();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MinePage(
              sessionController: session,
              addressRepository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('暂未选择收货地址'), findsOneWidget);

      await tester.tap(find.byKey(const Key('mine-address-select')));
      await tester.pumpAndSettle();
      expect(find.text('选择收货地址'), findsOneWidget);
      expect(find.byKey(const Key('address-choose-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('address-choose-1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('演示省演示市演示区演示大道 1 号'), findsOneWidget);

      await tester.tap(find.byKey(const Key('mine-address-select')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('address-selected-1')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining('演示省演示市演示区演示大道 1 号'), findsOneWidget);
      expect(find.text('暂未选择收货地址'), findsNothing);
    });
  });
}
