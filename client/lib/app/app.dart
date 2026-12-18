import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../features/auth/session_controller.dart';
import '../features/cart/cart_controller.dart';
import '../features/catalog/product_repository.dart';
import '../features/home/home_repository.dart';
import '../features/orders/order_controller.dart';
import 'routes.dart';
import 'theme.dart';

class AmallApp extends StatefulWidget {
  const AmallApp({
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
  State<AmallApp> createState() => _AmallAppState();
}

class _AmallAppState extends State<AmallApp> {
  late final SessionController _sessionController;
  late final bool _ownsSessionController;

  @override
  void initState() {
    super.initState();
    if (widget.sessionController != null) {
      _sessionController = widget.sessionController!;
      _ownsSessionController = false;
      if (_sessionController.status.value == SessionStatus.restoring) {
        unawaited(_sessionController.restoreSession());
      }
    } else {
      _sessionController = SessionController.guest();
      _ownsSessionController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsSessionController) {
      _sessionController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '拾光优选',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      onGenerateInitialRoutes: (initialRoute) {
        final routeName = initialRoute.isEmpty ? AppRoutes.home : initialRoute;
        return [
          AppRoutes.onGenerateRoute(
            RouteSettings(name: routeName),
            productRepository: widget.productRepository,
            homeRepository: widget.homeRepository,
            sessionController: _sessionController,
            cartController: widget.cartController,
            orderController: widget.orderController,
          ),
        ];
      },
      onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
        settings,
        productRepository: widget.productRepository,
        homeRepository: widget.homeRepository,
        sessionController: _sessionController,
        cartController: widget.cartController,
        orderController: widget.orderController,
      ),
    );
  }
}
