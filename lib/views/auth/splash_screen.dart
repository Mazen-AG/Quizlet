import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/session_view_model.dart';
import '../routes.dart';
import '../widgets/app_brand.dart';

/// Logo with a loading bar. While it animates, the saved session is
/// restored; then the player goes to Home (signed in) or Login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Future<void> _restore = context.read<SessionViewModel>().restore();

  Future<void> _continue() async {
    await _restore;
    if (!mounted) return;
    final signedIn =
        context.read<SessionViewModel>().status == SessionStatus.signedIn;
    Navigator.of(
      context,
    ).pushReplacementNamed(signedIn ? AppRoutes.home : AppRoutes.login);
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
                AppBrand(size: wide ? 144 : 116),
                SizedBox(
                  width: 116,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1400),
                    onEnd: _continue,
                    builder: (_, progress, _) => LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                      semanticsLabel: 'Loading Quiz Arena',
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
