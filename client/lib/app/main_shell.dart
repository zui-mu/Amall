import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../features/auth/session_controller.dart';
import '../features/cart/cart_controller.dart';
import '../features/cart/cart_page.dart';
import '../features/catalog/category_page.dart';
import '../features/catalog/product_repository.dart';
import '../features/home/home_page.dart';
import '../features/home/home_repository.dart';
import '../features/home/models/category_item.dart';
import '../features/mine/mine_page.dart';
import '../features/orders/checkout_page.dart';
import '../features/orders/order_controller.dart';
import '../shared/cart_tab_icon.dart';
import 'theme.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    this.productRepository,
    this.homeRepository,
    this.sessionController,
    this.cartController,
    this.orderController,
  });

  final ProductRepository? productRepository;
  final HomeRepository? homeRepository;
  final SessionController? sessionController;
  final CartController? cartController;
  final OrderController? orderController;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const double _maxContentWidth = 1180;

  int _currentIndex = 0;
  int? _selectedCategoryId;
  late final List<Widget?> _tabPages;
  late final SessionController _fallbackSessionController;
  CartController? _fallbackCartController;
  OrderController? _fallbackOrderController;

  CartController get _cartController =>
      widget.cartController ?? _fallbackCartController!;

  OrderController get _orderController =>
      widget.orderController ?? _fallbackOrderController!;

  SessionController get _sessionController =>
      widget.sessionController ?? _fallbackSessionController;

  @override
  void initState() {
    super.initState();
    _tabPages = List<Widget?>.filled(4, null, growable: false);
    _fallbackSessionController =
        widget.sessionController ?? SessionController.guest();
    if (widget.cartController == null) {
      _fallbackCartController = CartController.guest();
    }
    if (widget.orderController == null) {
      _fallbackOrderController = OrderController.guest();
    }
  }

  @override
  void dispose() {
    if (widget.sessionController == null) {
      _fallbackSessionController.dispose();
    }
    if (widget.cartController == null) {
      _fallbackCartController?.dispose();
    }
    if (widget.orderController == null) {
      _fallbackOrderController?.dispose();
    }
    super.dispose();
  }

  Widget _buildHomeTab() {
    return HomePage(
      key: const Key('home-tab'),
      homeRepository: widget.homeRepository,
      productRepository: widget.productRepository,
      active: _currentIndex == 0,
      onSelectCategory: _openCategoryFromHome,
    );
  }

  Widget _buildTab(int index) {
    switch (index) {
      case 1:
        return CategoryPage(
          key: const Key('category-tab'),
          selectedCategoryId: _selectedCategoryId,
          homeRepository: widget.homeRepository,
          productRepository: widget.productRepository,
          onCategorySelected: _handleCategorySelectedInPage,
        );
      case 2:
        return CartPage(
          key: const Key('cart-tab'),
          onBrowse: () => _selectTab(0),
          cartController: _cartController,
          sessionController: _sessionController,
          onCheckout: _openCheckout,
        );
      default:
        return MinePage(
          key: const Key('mine-tab'),
          sessionController: _sessionController,
          cartController: _cartController,
          orderController: _orderController,
        );
    }
  }

  Future<void> _openCheckout() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CheckoutPage(
          sessionController: _sessionController,
          cartController: _cartController,
          orderController: _orderController,
        ),
      ),
    );
    if (mounted) {
      unawaited(_cartController.sync());
    }
  }

  void _selectTab(int index) {
    if (index == _currentIndex) {
      if (index == 2) {
        unawaited(_cartController.sync());
      }
      return;
    }
    setState(() {
      if (index != 0 && _tabPages[index] == null) {
        _tabPages[index] = _buildTab(index);
      }
      _currentIndex = index;
    });
    if (index == 2) {
      unawaited(_cartController.sync());
    }
  }

  void _openCategoryFromHome(CategoryItem category) {
    setState(() {
      _selectedCategoryId = category.id;
      _tabPages[1] = _buildTab(1);
      _currentIndex = 1;
    });
  }

  void _handleCategorySelectedInPage(int id) {
    if (_selectedCategoryId == id) {
      return;
    }
    setState(() {
      _selectedCategoryId = id;
      if (_tabPages[1] != null) {
        _tabPages[1] = _buildTab(1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = <Widget>[
      _buildHomeTab(),
      _tabPages[1] ?? const SizedBox.shrink(),
      _tabPages[2] ?? const SizedBox.shrink(),
      _tabPages[3] ?? const SizedBox.shrink(),
    ];
    return Scaffold(
      key: const Key('main-shell-scaffold'),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('拾光优选', key: Key('app-bar-title')),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth > _maxContentWidth
              ? _maxContentWidth
              : constraints.maxWidth;
          return Center(
            child: SizedBox(
              key: const Key('main-content-area'),
              width: width,
              height: constraints.maxHeight,
              child: IndexedStack(index: _currentIndex, children: children),
            ),
          );
        },
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color:
              theme.navigationBarTheme.backgroundColor ??
              theme.colorScheme.surface,
          border: const Border(top: BorderSide(color: Color(0x14000000))),
        ),
        child: SafeArea(
          top: false,
          child: Obx(() {
            final count = _cartController.totalQuantity;
            return NavigationBar(
              key: const Key('main-navigation'),
              selectedIndex: _currentIndex,
              onDestinationSelected: _selectTab,
              destinations: [
                NavigationDestination(
                  key: const Key('tab-home'),
                  icon: const Icon(
                    Icons.home_outlined,
                    color: AppTheme.unselectedNavigationColor,
                  ),
                  selectedIcon: const Icon(
                    Icons.home_rounded,
                    color: AppTheme.brandColor,
                  ),
                  label: '首页',
                ),
                NavigationDestination(
                  key: const Key('tab-category'),
                  icon: const Icon(
                    Icons.category_outlined,
                    color: AppTheme.unselectedNavigationColor,
                  ),
                  selectedIcon: const Icon(
                    Icons.category_rounded,
                    color: AppTheme.brandColor,
                  ),
                  label: '分类',
                ),
                NavigationDestination(
                  key: const Key('tab-cart'),
                  icon: CartTabIcon(
                    selected: false,
                    itemCount: count,
                    color: AppTheme.unselectedNavigationColor,
                  ),
                  selectedIcon: CartTabIcon(
                    selected: true,
                    itemCount: count,
                    color: AppTheme.brandColor,
                  ),
                  label: '购物车',
                ),
                NavigationDestination(
                  key: const Key('tab-mine'),
                  icon: const Icon(
                    Icons.person_outline_rounded,
                    color: AppTheme.unselectedNavigationColor,
                  ),
                  selectedIcon: const Icon(
                    Icons.person_rounded,
                    color: AppTheme.brandColor,
                  ),
                  label: '我的',
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
