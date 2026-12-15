import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validation/validators.dart';
import '../../viewmodels/session_view_model.dart';
import '../routes.dart';
import 'login_screen.dart';

/// Create an account with email, password and a unique nickname.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nickname = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<SessionViewModel>().clearError(),
    );
  }

  @override
  void dispose() {
    for (final controller in [_nickname, _email, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context.read<SessionViewModel>().register(
      _email.text,
      _password.text,
      _nickname.text,
    );
    if (ok && mounted) {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.watch<SessionViewModel>();

    return AuthLayout(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              'Create your account',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            TextFormField(
              controller: _nickname,
              validator: Validators.nickname,
              maxLength: 15,
              decoration: const InputDecoration(
                labelText: 'Nickname',
                helperText: 'Shown on leaderboards. 3–15 characters.',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            TextFormField(
              controller: _password,
              obscureText: true,
              validator: Validators.password,
              decoration: const InputDecoration(
                labelText: 'Password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              validator: (value) =>
                  value == _password.text ? null : 'Passwords do not match',
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_outline),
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
              onPressed: session.busy ? null : _submit,
              child: session.busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create account'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('I already have an account'),
            ),
          ],
        ),
      ),
    );
  }
}
