import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/koi_colors.dart';
import '../widgets/warm_button.dart';

class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final who = email.isEmpty ? 'your inbox' : email;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 24),
                Text(
                  'Check your email',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'We sent a confirmation link to $who. Open it, then come back and sign in.',
                  style: const TextStyle(fontSize: 18, height: 1.45),
                ),
                const SizedBox(height: 12),
                const Text(
                  'If nothing arrives, check the spam folder. A brand-new Supabase project only sends mail to the people on the project until you add your own email service. The README explains how.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    color: KoiColors.muted,
                  ),
                ),
                const SizedBox(height: 28),
                WarmButton(
                  label: 'I confirmed it. Sign in',
                  onPressed: () => context.go('/sign-in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
