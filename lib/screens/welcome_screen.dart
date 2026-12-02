import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/koi_colors.dart';
import '../widgets/koi_mark.dart';
import '../widgets/warm_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
              children: [
                const KoiMark(size: 84),
                const SizedBox(height: 28),
                Text(
                  'KoiFlame Frames',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'A shared photo album for the people you love, and a frame that keeps showing them.',
                  style: TextStyle(
                    fontSize: 20,
                    height: 1.4,
                    color: KoiColors.ink,
                  ),
                ),
                const SizedBox(height: 36),
                WarmButton(
                  label: 'Create an account',
                  onPressed: () => context.go('/sign-up'),
                ),
                const SizedBox(height: 12),
                WarmButton(
                  label: 'I already have an account',
                  secondary: true,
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
