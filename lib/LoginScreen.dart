import 'package:flutter/material.dart';
import 'package:animate_gradient/animate_gradient.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Loginscreen extends StatefulWidget {
  const Loginscreen({super.key});

  @override
  State<Loginscreen> createState() => _LoginscreenState();
}

class _LoginscreenState extends State<Loginscreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Login(),
    );
  }
}

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _formKey = GlobalKey();


  @override
  Widget build(BuildContext context) {

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    //sfinal isDark = false;

    final primaryColors = isDark
        ? [
      colorScheme.onPrimaryFixed,
      colorScheme.primaryContainer,
      colorScheme.surfaceContainerLowest,
      colorScheme.surfaceContainerHigh,
      ] : [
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
      ] : [
      colorScheme.surfaceContainerLowest,
      colorScheme.primaryContainer,
      colorScheme.secondaryContainer,
      colorScheme.primary,
      ];

    return AnimateGradient(
      primaryBeginGeometry: const AlignmentDirectional(0, 1),
      primaryEndGeometry: const AlignmentDirectional(0, 2),
      secondaryBeginGeometry: const AlignmentDirectional(2, 0),
      secondaryEndGeometry: const AlignmentDirectional(0, -0.8),
      primaryColors: primaryColors,
      secondaryColors: secondaryColors,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const double wideLayoutBreakpoint = 600.0;
          bool useWideLayout = constraints.maxWidth > wideLayoutBreakpoint;

          return useWideLayout
              ? _buildWideLayout(constraints,isDark)
              : _buildNarrowLayout(constraints, isDark);
        },
      ),
    );
  }
/*
Container(
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blueAccent, Colors.deepPurpleAccent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter
              )
          ),
          child:
 */
  // A wide layout, typically for tablets or landscape mode.
  Widget _buildWideLayout(BoxConstraints constraints, bool isDark) {
    return SizedBox.expand(
      child: Padding(
          padding: const EdgeInsets.all(64.0),
          child: SingleChildScrollView(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Image.asset("assets/images/logo.gif"),
                Expanded(
                  child: Card(
                    elevation: 6,
                    color: isDark
                        ? const Color(0xFF1F1A24).withValues(alpha: 0.9)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: LoginForm(key: _formKey),
                  ),
                )
              ],
                    ),
          ),
      ),
    );
  }
  // A narrow layout, typically for phones in portrait mode.
  Widget _buildNarrowLayout(BoxConstraints constraints, bool isDark) {
    return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset("assets/images/logo.gif", height: 160),
              const SizedBox(height: 24),
              Card(
                elevation: 6,
                color: isDark
                    ? const Color(0xFF1F1A24).withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: LoginForm(key: _formKey),
              ),
            ],
          ),
        ),
    );
  }
}

class LoginForm extends StatefulWidget {
  const LoginForm({super.key, this.auth});

  /// Signs the player in. It can be replaced in tests.
  final FirebaseAuth? auth;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

enum _AuthMode { signIn, register, resetPassword }

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  _AuthMode _mode = _AuthMode.signIn;
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  bool _resetRequested = false;

  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;

  String get _title => switch (_mode) {
    _AuthMode.signIn => 'Welcome Back',
    _AuthMode.register => 'Create an account',
    _AuthMode.resetPassword => 'Reset your password',
  };

  String get _buttonLabel => switch (_mode) {
    _AuthMode.signIn => 'Sign in',
    _AuthMode.register => 'Register',
    _AuthMode.resetPassword => 'Send reset link',
  };

  void _clearFeedback(String _) {
    if (_error == null && !_resetRequested) return;
    setState(() {
      _error = null;
      _resetRequested = false;
    });
  }

  void _showMode(_AuthMode mode) {
    final email = _email.text;
    _formKey.currentState?.reset();
    _email.text = email;
    _password.clear();
    _confirm.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _mode = mode;
      _obscure = true;
      _error = null;
      _resetRequested = false;
    });
  }

  void _submit() {
    if (_loading || !_formKey.currentState!.validate()) return;
    final auth = _auth;
    final email = _email.text.trim();
    final password = _password.text;
    _runAuth(() async {
      switch (_mode) {
        case _AuthMode.signIn:
          await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        case _AuthMode.register:
          await auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        case _AuthMode.resetPassword:
          try {
            await auth.sendPasswordResetEmail(email: email);
          } on FirebaseAuthException catch (error) {
            if (error.code != 'user-not-found') rethrow;
          }
          if (!mounted) return;
          _showMode(_AuthMode.signIn);
          setState(() => _resetRequested = true);
      }
    });
  }

  Future<void> _runAuth(Future<void> Function() action) async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _resetRequested = false;
    });
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'invalid-credential' ||
        'invalid-login-credentials' ||
        'user-not-found' ||
        'wrong-password' => 'Email or password is incorrect.',
        'invalid-email' => 'Enter a valid email.',
        'email-already-in-use' =>
          'That email is already registered. Sign in instead.',
        'weak-password' => 'Choose a stronger password.',
        'network-request-failed' => 'Check your connection and try again.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'user-disabled' => 'This account is disabled.',
        'operation-not-allowed' => 'This sign-in option is unavailable.',
        _ => 'Could not complete the request. Try again.',
      };
      setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    final inputFillColor = isDark
        ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.6)
        : colorScheme.surface.withValues(alpha: 0.9);

    final inputTextStyle = TextStyle(
      color: colorScheme.onSurface,
      fontSize: 16,
    );
    /*
    final theme = Theme.of(context);
final colorScheme = theme.colorScheme;
final isDark = colorScheme.brightness == Brightness.dark;

final cardColor = isDark
    ? colorScheme.surfaceContainerLow.withValues(alpha: 0.92)
    : colorScheme.surfaceContainerLowest.withValues(alpha: 0.95);

final inputFillColor = isDark
    ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.65)
    : colorScheme.surfaceContainerHigh.withValues(alpha: 0.9);
     */

    final inputDecorationTheme = InputDecoration(
      filled: true,
      fillColor: inputFillColor,
      labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      hintStyle: TextStyle(color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.error),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              _title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            TextFormField(
              controller: _email,
              readOnly: _loading,
              onChanged: _clearFeedback,
              keyboardType: TextInputType.emailAddress,
              textInputAction: _mode == _AuthMode.resetPassword
                  ? TextInputAction.done
                  : TextInputAction.next,
              onFieldSubmitted: _mode == _AuthMode.resetPassword
                  ? (_) => _submit()
                  : null,
              style: inputTextStyle,
              validator: validateEmail,
              decoration: inputDecorationTheme.copyWith(
                labelText: 'Email',
                prefixIcon: Icon(
                  Icons.email_outlined,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (_mode != _AuthMode.resetPassword)
              TextFormField(
                controller: _password,
                readOnly: _loading,
                onChanged: _clearFeedback,
                textInputAction: _mode == _AuthMode.register
                    ? TextInputAction.next
                    : TextInputAction.done,
                onFieldSubmitted: _mode == _AuthMode.signIn
                    ? (_) => _submit()
                    : null,
                obscureText: _obscure,
                style: inputTextStyle,
                validator: _validatePassword,
                decoration: inputDecorationTheme.copyWith(
                  labelText: 'Password',
                  prefixIcon: Icon(
                    Icons.lock_outline,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
            if (_mode == _AuthMode.register)
              TextFormField(
                controller: _confirm,
                readOnly: _loading,
                onChanged: _clearFeedback,
                onFieldSubmitted: (_) => _submit(),
                obscureText: _obscure,
                style: inputTextStyle,
                validator: (value) => value == _password.text
                    ? null
                    : 'Passwords do not match',
                decoration: inputDecorationTheme.copyWith(
                  labelText: 'Confirm password',
                ),
              ),
            if (_resetRequested)
              Semantics(
                liveRegion: true,
                child: const Text(
                  'If an account uses this email, a reset link is on its way.',
                ),
              ),
            if (_error case final String message)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_buttonLabel),
              ),
            ),
            if (_mode == _AuthMode.signIn) ...[
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _showMode(_AuthMode.register),
                    child: const Text('Create account'),
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _showMode(_AuthMode.resetPassword),
                    child: const Text('Forgot password?'),
                  ),
                ],
              ),
              OutlinedButton(
                onPressed: _loading
                    ? null
                    : () => _runAuth(() async {
                        await _auth.signInAnonymously();
                      }),
                child: const Text('Continue as guest'),
              ),
            ] else
              TextButton(
                onPressed: _loading ? null : () => _showMode(_AuthMode.signIn),
                child: const Text('Back to sign in'),
              ),
          ],
        ),
      ),
    );
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (_mode == _AuthMode.register && value.length < 8) {
      return 'Use at least 8 characters';
    }
    return null;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }
}

String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) {
    return 'Email is required';
  }
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
      .hasMatch(v.trim());
  return ok ? null : 'Enter a valid email';
}
