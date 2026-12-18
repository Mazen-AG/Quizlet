import 'package:flutter/material.dart';

import '../../core/app_brand.dart';
import 'auth_gate.dart';

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  void _openApp(BuildContext context) {
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const AuthGate(),
        transitionDuration: const Duration(milliseconds: 220),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 26,
              children: [
                //this switches us from the nimated gif logo to another more simple logo (reminds me of firefox getting modernized, and while i do prefer the ugly one
                //we will go with this for now and discuss it later as there are other important pages in this pull request atm
                AppBrand(size: wide ? 144 : 116), 
                SizedBox(
                  width: 116,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1400),
                    onEnd: () => _openApp(context),
                    builder: (_, progress, _) => LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                      semanticsLabel: 'Loading Quizlet',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
