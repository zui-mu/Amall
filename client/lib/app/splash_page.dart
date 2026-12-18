// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text('拾光优选', style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}
