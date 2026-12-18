import 'package:get/get.dart';

import '../../core/api_exception.dart';
import '../auth/session_controller.dart';
import 'cart_models.dart';
import 'cart_repository.dart';

class _EmptyCartRepository implements CartRepository {
  const _EmptyCartRepository();

  static const CartView _empty = CartView(
    items: <CartItem>[],
    totalQuantity: 0,
    totalAmountCent: 0,
  );

  @override
  Future<CartView> fetchCart() async => _empty;

  @override
  Future<CartView> addItem({required int skuId, required int quantity}) async =>
      _empty;

  @override
  Future<CartView> updateQuantity(int itemId, int quantity) async => _empty;

  @override
  Future<CartView> deleteItem(int itemId) async => _empty;
}

class CartController extends GetxController {
  CartController({
    required this.repository,
    required this.sessionController,
  });

  factory CartController.guest() {
    return CartController(
      repository: const _EmptyCartRepository(),
      sessionController: SessionController.guest(),
    );
  }

  final CartRepository repository;
  final SessionController sessionController;

  final RxList<CartItem> items = <CartItem>[].obs;
  final RxList<int> selectedIds = <int>[].obs;
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnInt updatingItemId = RxnInt();

  int _generation = 0;
  Worker? _sessionWorker;

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  List<CartItem> get availableItems =>
      items.where((item) => item.available).toList(growable: false);

  int get selectedAmountCent => items
      .where((item) => item.available && selectedIds.contains(item.id))
      .fold(0, (sum, item) => sum + item.priceCent * item.quantity);

  int get selectedQuantity => items
      .where((item) => item.available && selectedIds.contains(item.id))
      .fold(0, (sum, item) => sum + item.quantity);

  bool get allSelected =>
      availableItems.isNotEmpty &&
      availableItems.every((item) => selectedIds.contains(item.id));

  @override
  void onInit() {
    super.onInit();
    _sessionWorker = ever(sessionController.status, (status) {
      if (status != SessionStatus.authenticated) {
        clearLocal();
      }
    });
  }

  @override
  void onClose() {
    _sessionWorker?.dispose();
    super.onClose();
  }

  Future<void> sync() async {
    if (!sessionController.isAuthenticated) {
      clearLocal();
      return;
    }
    final generation = ++_generation;
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final view = await repository.fetchCart();
      if (generation != _generation) return;
      _applyView(view);
    } on ApiException catch (error) {
      if (generation != _generation) return;
      errorMessage.value = error.message;
      if (error.statusCode == 401 || error.code == 'UNAUTHORIZED') {
        clearLocal();
      }
    } catch (_) {
      if (generation != _generation) return;
      errorMessage.value = '购物车加载失败，请稍后重试';
    } finally {
      if (generation == _generation) {
        isLoading.value = false;
      }
    }
  }

  Future<bool> addItem({required int skuId, required int quantity}) async {
    if (!sessionController.isAuthenticated) {
      errorMessage.value = '请先登录';
      return false;
    }
    if (quantity < 1) {
      errorMessage.value = '数量不能小于 1';
      return false;
    }
    final generation = _generation;
    errorMessage.value = null;
    try {
      final view = await repository.addItem(skuId: skuId, quantity: quantity);
      if (generation != _generation) return false;
      _applyView(view);
      final added = items.where((item) => item.skuId == skuId && item.available);
      if (added.isNotEmpty && !selectedIds.contains(added.first.id)) {
        selectedIds.add(added.first.id);
      }
      return true;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value = '加入购物车失败，请稍后重试';
      return false;
    }
  }

  Future<bool> updateQuantity(int itemId, int quantity) async {
    final index = items.indexWhere((item) => item.id == itemId);
    if (index < 0) return false;
    final item = items[index];
    if (!item.available) {
      errorMessage.value = item.unavailableLabel;
      return false;
    }
    if (quantity < 1) {
      errorMessage.value = '数量不能小于 1';
      return false;
    }
    if (quantity > item.stock) {
      errorMessage.value = '数量不能超过库存 ${item.stock}';
      return false;
    }
    final generation = _generation;
    updatingItemId.value = itemId;
    errorMessage.value = null;
    try {
      final view = await repository.updateQuantity(itemId, quantity);
      if (generation != _generation) return false;
      _applyView(view);
      return true;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value = '数量更新失败，请稍后重试';
      return false;
    } finally {
      if (updatingItemId.value == itemId) {
        updatingItemId.value = null;
      }
    }
  }

  Future<bool> deleteItem(int itemId) async {
    final generation = _generation;
    updatingItemId.value = itemId;
    errorMessage.value = null;
    try {
      final view = await repository.deleteItem(itemId);
      if (generation != _generation) return false;
      _applyView(view);
      return true;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value = '删除失败，请稍后重试';
      return false;
    } finally {
      if (updatingItemId.value == itemId) {
        updatingItemId.value = null;
      }
    }
  }

  void toggleSelected(int itemId, bool selected) {
    CartItem? item;
    for (final candidate in items) {
      if (candidate.id == itemId && candidate.available) {
        item = candidate;
        break;
      }
    }
    if (item == null) return;
    if (selected) {
      if (!selectedIds.contains(itemId)) selectedIds.add(itemId);
    } else {
      selectedIds.remove(itemId);
    }
  }

  void setAllSelected(bool selected) {
    if (selected) {
      for (final item in availableItems) {
        if (!selectedIds.contains(item.id)) selectedIds.add(item.id);
      }
    } else {
      selectedIds.clear();
    }
  }

  void clearLocal() {
    _generation++;
    items.clear();
    selectedIds.clear();
    errorMessage.value = null;
    isLoading.value = false;
    updatingItemId.value = null;
  }

  void _applyView(CartView view) {
    items.assignAll(view.items);
    final validIds = items
        .where((item) => item.available)
        .map((item) => item.id)
        .toSet();
    selectedIds.removeWhere((id) => !validIds.contains(id));
  }
}
