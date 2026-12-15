import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validation/validators.dart';
import '../../viewmodels/session_view_model.dart';
import 'login_screen.dart';

/// Sends a Firebase password-reset email.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sending = false;
  String? _result;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    final error = await context.read<SessionViewModel>().sendPasswordReset(
      _email.text,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = error == null;
      _result = error ?? 'Check your inbox for a link to reset your password.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AuthLayout(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              'Reset your password',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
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
            if (_result != null)
              Text(
                _result!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: _sent
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
              ),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: const Text('Send reset link'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to sign in'),
            ),
          ],
        ),
      ),
    );
  }
}
