import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../logic/friendly_error.dart';
import '../theme/koi_colors.dart';
import '../widgets/warm_button.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    if (name.isEmpty) {
      setState(() => _error = 'What should we call you?');
      return;
    }
    if (name.length > 40) {
      setState(() => _error = 'Please use a shorter name.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a real email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Use a password of at least 6 characters.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final redirect = kIsWeb ? Uri.base.origin : SupabaseConfig.webOrigin;
      final response = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': name},
        emailRedirectTo: redirect,
      );
      if (!mounted) return;
      if (response.session == null) {
        context.go('/check-email?email=${Uri.encodeQueryComponent(email)}');
        return;
      }
      // A session means the project is not asking people to confirm email.
      // The router sends them home.
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = friendlyError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create an account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Use the name your family will recognize.',
                  style: TextStyle(fontSize: 18, height: 1.4),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Your name'),
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Email'),
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: !_showPassword,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _signUp(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: _showPassword
                          ? 'Hide password'
                          : 'Show password',
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      icon: Icon(
                        _showPassword ? Icons.visibility_off : Icons.visibility,
                      ),
                    ),
                  ),
                  style: const TextStyle(fontSize: 18),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: KoiColors.danger,
                      fontSize: 16,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                WarmButton(
                  label: 'Create account',
                  busy: _busy,
                  onPressed: _signUp,
                ),
                TextButton(
                  onPressed: _busy ? null : () => context.go('/sign-in'),
                  child: const Text(
                    'I already have an account',
                    style: TextStyle(fontSize: 16, color: KoiColors.koiDeep),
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
