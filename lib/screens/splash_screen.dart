import 'package:material_ui/material_ui.dart';

import '../theme/koi_colors.dart';
import '../widgets/koi_mark.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KoiMark(),
            SizedBox(height: 20),
            Text(
              'KoiFlame Frames',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: KoiColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
