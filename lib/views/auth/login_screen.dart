import 'package:animate_gradient/animate_gradient.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validation/validators.dart';
import '../../viewmodels/session_view_model.dart';
import '../routes.dart';

/// Animated gradient background with the logo and a card. Used by the
/// login, registration and password-recovery screens. On wide screens the
/// logo and the card sit side by side.
class AuthLayout extends StatefulWidget {
  const AuthLayout({super.key, required this.child});

  final Widget child;

  @override
  State<AuthLayout> createState() => _AuthLayoutState();
}

class _AuthLayoutState extends State<AuthLayout> {
  /// Keeps the form's state (typed text) when rotation moves the card
  /// between the phone and the tablet/landscape layout.
  final _cardKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    final primaryColors = isDark
        ? [
            colorScheme.onPrimaryFixed,
            colorScheme.primaryContainer,
            colorScheme.surfaceContainerLowest,
            colorScheme.surfaceContainerHigh,
          ]
        : [
            colorScheme.primary,
            colorScheme.tertiary,
            colorScheme.secondary,
            colorScheme.onPrimaryFixedVariant,
          ];
    final secondaryColors = isDark
        ? [
            colorScheme.surface,
            colorScheme.secondaryContainer,
            colorScheme.surfaceContainerLowest,
            colorScheme.surfaceContainerHighest,
          ]
        : [
            colorScheme.surfaceContainerLowest,
            colorScheme.primaryContainer,
            colorScheme.secondaryContainer,
            colorScheme.primary,
          ];

    final card = Card(
      key: _cardKey,
      elevation: 6,
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );

    return Scaffold(
      body: AnimateGradient(
        primaryBeginGeometry: const AlignmentDirectional(0, 1),
        primaryEndGeometry: const AlignmentDirectional(0, 2),
        secondaryBeginGeometry: const AlignmentDirectional(2, 0),
        secondaryEndGeometry: const AlignmentDirectional(0, -0.8),
        primaryColors: primaryColors,
        secondaryColors: secondaryColors,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 600) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(48),
                  child: Row(
                    spacing: 32,
                    children: [
                      Expanded(child: Image.asset('assets/images/logo.gif')),
                      Expanded(child: card),
                    ],
                  ),
                );
              }
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    spacing: 24,
                    children: [
                      Image.asset('assets/images/logo.gif', height: 160),
                      card,
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => const AuthLayout(child: LoginForm());
}

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _goHome() {
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<SessionViewModel>().signIn(
      _email.text,
      _password.text,
    );
    if (ok && mounted) _goHome();
  }

  Future<void> _guest() async {
    final ok = await context.read<SessionViewModel>().continueAsGuest();
    if (ok && mounted) _goHome();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.watch<SessionViewModel>();
    final online = session.onlineAccountsAvailable;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            'Welcome back',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          if (!online)
            Text(
              'Online accounts are not set up in this build. '
              'You can still play as a guest.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: Validators.email,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.password],
            validator: Validators.password,
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          if (session.error != null)
            Text(
              session.error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          FilledButton(
            onPressed: session.busy || !online ? null : _submit,
            child: session.busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Sign in'),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: online
                    ? () => Navigator.of(context).pushNamed(AppRoutes.register)
                    : null,
                child: const Text('Create account'),
              ),
              TextButton(
                onPressed: online
                    ? () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.forgotPassword)
                    : null,
                child: const Text('Forgot password?'),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: session.busy ? null : _guest,
            icon: const Icon(Icons.person_outline),
            label: const Text('Continue as guest'),
          ),
        ],
      ),
    );
  }
}
