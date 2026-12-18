import 'package:get/get.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/session_store.dart';
import 'features/auth/auth_http_client.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/session_controller.dart';
import 'features/cart/cart_controller.dart';
import 'features/cart/cart_repository.dart';
import 'features/orders/order_controller.dart';
import 'features/orders/order_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final sessionController = SessionController(
    repository: DioAuthRepository(),
    store: createPlatformSessionStore(),
  );
  Get.put(sessionController, permanent: true);
  final cartController = CartController(
    repository: DioCartRepository(
      AuthHttpClient(sessionController: sessionController),
    ),
    sessionController: sessionController,
  );
  Get.put(cartController, permanent: true);
  final orderController = OrderController(
    repository: DioOrderRepository(
      AuthHttpClient(sessionController: sessionController),
    ),
    sessionController: sessionController,
  );
  Get.put(orderController, permanent: true);
  runApp(
    AmallApp(
      sessionController: sessionController,
      cartController: cartController,
      orderController: orderController,
    ),
  );
}
