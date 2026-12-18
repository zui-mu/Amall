import 'package:get/get.dart';

import '../../core/api_exception.dart';
import '../../core/page_result.dart';
import '../auth/session_controller.dart';
import 'order_models.dart';
import 'order_repository.dart';

class _NoopOrderRepository implements OrderRepository {
  const _NoopOrderRepository();

  @override
  Future<PageResult<OrderModel>> fetchOrders({String? status, int page = 1, int size = 10}) async {
    return const PageResult<OrderModel>(
      items: <OrderModel>[],
      page: 1,
      size: 10,
      total: 0,
      hasMore: false,
    );
  }

  @override
  Future<OrderModel> fetchOrder(int id) => _fail<OrderModel>();

  @override
  Future<OrderModel> mockPay(int id) => _fail<OrderModel>();

  @override
  Future<OrderModel> cancelOrder(int id) => _fail<OrderModel>();

  @override
  Future<OrderModel> confirmOrder(int id) => _fail<OrderModel>();

  @override
  Future<OrderPreview> previewOrder({required int addressId, required List<int> cartItemIds}) =>
      _fail<OrderPreview>();

  @override
  Future<OrderModel> createOrder({
    required String idempotencyKey,
    required int addressId,
    required List<OrderSubmitItem> items,
  }) => _fail<OrderModel>();

  Future<T> _fail<T>() => throw const ApiException(ApiErrorType.network, '当前会话不可用');
}

class OrderController extends GetxController {
  OrderController({required this.repository, required this.sessionController});

  factory OrderController.guest() {
    return OrderController(
      repository: const _NoopOrderRepository(),
      sessionController: SessionController.guest(),
    );
  }

  static const int pageSize = 10;

  final OrderRepository repository;
  final SessionController sessionController;

  final RxList<OrderModel> orders = <OrderModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString currentStatus = RxnString();
  final RxInt total = 0.obs;
  final RxBool hasMore = false.obs;
  final RxList<int> busyIds = <int>[].obs;

  final Map<int, OrderModel> _cache = <int, OrderModel>{};
  Worker? _userWorker;
  int? _userId;
  int _generation = 0;
  int _page = 1;

  @override
  void onInit() {
    super.onInit();
    _userId = sessionController.user.value?.id;
    _userWorker = ever(sessionController.user, (user) {
      if (user?.id != _userId) {
        _userId = user?.id;
        clearLocal();
      }
    });
  }

  @override
  void onClose() {
    _userWorker?.dispose();
    super.onClose();
  }

  bool isBusy(int orderId) => busyIds.contains(orderId);

  OrderModel? cachedOrder(int orderId) => _cache[orderId];

  void rememberOrder(OrderModel order) {
    _cache[order.id] = order;
    final index = orders.indexWhere((item) => item.id == order.id);
    if (index >= 0) {
      orders[index] = order;
    }
  }

  Future<void> loadOrders({String? status, bool updateStatus = true}) async {
    if (updateStatus) {
      final normalized = status?.trim();
      currentStatus.value = normalized == null || normalized.isEmpty ? null : normalized;
    }
    final generation = ++_generation;
    _page = 1;
    isLoading.value = true;
    isLoadingMore.value = false;
    errorMessage.value = null;
    try {
      final result = await repository.fetchOrders(
        status: currentStatus.value,
        page: 1,
        size: pageSize,
      );
      if (generation != _generation) return;
      orders.assignAll(result.items);
      for (final order in result.items) {
        _cache[order.id] = order;
      }
      total.value = result.total;
      hasMore.value = result.hasMore;
    } on ApiException catch (error) {
      if (generation != _generation) return;
      orders.clear();
      total.value = 0;
      hasMore.value = false;
      errorMessage.value = error.message;
    } catch (_) {
      if (generation != _generation) return;
      orders.clear();
      total.value = 0;
      hasMore.value = false;
      errorMessage.value = '订单加载失败，请稍后重试';
    } finally {
      if (generation == _generation) {
        isLoading.value = false;
      }
    }
  }

  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    final generation = _generation;
    final nextPage = _page + 1;
    isLoadingMore.value = true;
    try {
      final result = await repository.fetchOrders(
        status: currentStatus.value,
        page: nextPage,
        size: pageSize,
      );
      if (generation != _generation) return;
      final seen = orders.map((item) => item.id).toSet();
      for (final order in result.items) {
        if (seen.add(order.id)) {
          orders.add(order);
        }
        _cache[order.id] = order;
      }
      _page = nextPage;
      total.value = result.total;
      hasMore.value = result.hasMore;
    } on ApiException catch (error) {
      if (generation != _generation) return;
      errorMessage.value = error.message;
    } catch (_) {
      if (generation != _generation) return;
      errorMessage.value = '加载更多订单失败，请稍后重试';
    } finally {
      if (generation == _generation) {
        isLoadingMore.value = false;
      }
    }
  }

  Future<OrderModel?> fetchDetail(int id, {bool refresh = false}) async {
    if (!refresh && _cache.containsKey(id)) {
      return _cache[id];
    }
    errorMessage.value = null;
    try {
      final order = await repository.fetchOrder(id);
      rememberOrder(order);
      return order;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return null;
    } catch (_) {
      errorMessage.value = '订单加载失败，请稍后重试';
      return null;
    }
  }

  Future<OrderModel?> mockPay(int id) =>
      _runAction(id, () => repository.mockPay(id));

  Future<OrderModel?> cancelOrder(int id) =>
      _runAction(id, () => repository.cancelOrder(id));

  Future<OrderModel?> confirmOrder(int id) =>
      _runAction(id, () => repository.confirmOrder(id));

  Future<OrderModel?> _runAction(int id, Future<OrderModel> Function() action) async {
    if (busyIds.contains(id)) return null;
    busyIds.add(id);
    errorMessage.value = null;
    try {
      final updated = await action();
      rememberOrder(updated);
      return updated;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return null;
    } catch (_) {
      errorMessage.value = '订单操作失败，请稍后重试';
      return null;
    } finally {
      busyIds.remove(id);
    }
  }

  void clearLocal() {
    _generation++;
    orders.clear();
    _cache.clear();
    currentStatus.value = null;
    errorMessage.value = null;
    isLoading.value = false;
    isLoadingMore.value = false;
    busyIds.clear();
    total.value = 0;
    hasMore.value = false;
    _page = 1;
  }
}
