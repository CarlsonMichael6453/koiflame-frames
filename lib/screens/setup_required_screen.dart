import 'package:material_ui/material_ui.dart';

import '../theme/koi_colors.dart';
import '../widgets/koi_mark.dart';

class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(28),
              children: const [
                SizedBox(height: 24),
                KoiMark(),
                SizedBox(height: 24),
                Text(
                  'KoiFlame Frames needs a Supabase project',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: KoiColors.ink,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'This copy is ready to run, and it is not connected to a database yet. Create a Supabase project, run the SQL migration, then start the app with your project URL and anon key.',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.45,
                    color: KoiColors.ink,
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  'Copy config/supabase.json.example to config/supabase.json, fill in the values, then run:',
                  style: TextStyle(fontSize: 18, height: 1.45),
                ),
                SizedBox(height: 12),
                _Command(
                  'flutter run --dart-define-from-file=config/supabase.json',
                ),
                SizedBox(height: 16),
                Text(
                  'The full steps, including the Raspberry Pi frame, are in the README. Use the anon or publishable key. Never put the service role key in the app.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    color: KoiColors.muted,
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

class _Command extends StatelessWidget {
  const _Command(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: KoiColors.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KoiColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: SelectableText(
          text,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 14,
            height: 1.4,
            color: KoiColors.ink,
          ),
        ),
      ),
    );
  }
}
