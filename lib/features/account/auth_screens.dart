import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/routing/route_names.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/coming_soon.dart';
import '../../state/auth_notifier.dart';

enum AuthMode { signIn, signUp, forgotPassword }

/// Sign in / sign up / forgot password (spec §27). The forms are complete and
/// validated, but submitting shows the "coming soon" message from the auth
/// service — it never fakes a successful login.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode});
  final AuthMode mode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _title => switch (widget.mode) {
    AuthMode.signIn => 'Sign in',
    AuthMode.signUp => 'Create account',
    AuthMode.forgotPassword => 'Reset password',
  };

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = context.read<AuthNotifier>().service;
    try {
      switch (widget.mode) {
        case AuthMode.signIn:
          await auth.signIn(email: _email.text, password: _password.text);
        case AuthMode.signUp:
          await auth.signUp(
            email: _email.text,
            password: _password.text,
            name: _name.text,
          );
        case AuthMode.forgotPassword:
          await auth.sendPasswordReset(_email.text);
      }
    } on FeatureUnavailableException catch (e) {
      if (mounted) {
        await showComingSoonDialog(context, title: _title, message: e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ComingSoonBadge(),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      widget.mode == AuthMode.forgotPassword
                          ? 'Enter your email and we will send a reset link once '
                                'account services are enabled.'
                          : 'Account sync is coming soon. You can keep using every '
                                'tool in guest mode in the meantime.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (widget.mode == AuthMode.signUp) ...[
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Name'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Enter your email';
                        }
                        if (!v.contains('@') || !v.contains('.')) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    if (widget.mode != AuthMode.forgotPassword) ...[
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_rounded,
                            ),
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6)
                            ? 'At least 6 characters'
                            : null,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? 'Please wait…' : _title),
                    ),
                    if (widget.mode == AuthMode.signIn)
                      TextButton(
                        onPressed: () => context.push(Routes.forgotPassword),
                        child: const Text('Forgot password?'),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () {
                        context.read<AuthNotifier>().continueAsGuest();
                        context.go(Routes.home);
                      },
                      child: const Text('Continue as guest'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
