// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const Color brandColor = Color(0xFFB34A3C);
  static const Color unselectedNavigationColor = Color(0xFF8A8178);
  static const Color pageBackgroundColor = Color(0xFFFFF9F5);
  static const Color navigationBackgroundColor = Color(0xFFFFFDFB);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(seedColor: brandColor)
        .copyWith(primary: brandColor, onPrimary: Colors.white);
    final base = ThemeData(colorScheme: colorScheme, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: pageBackgroundColor,
      appBarTheme: AppBarTheme(
        backgroundColor: pageBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navigationBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: const Color(0x1FB34A3C),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? brandColor : unselectedNavigationColor,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? brandColor : unselectedNavigationColor,
          );
        }),
      ),
    );
  }
}
