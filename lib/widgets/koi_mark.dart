import 'package:material_ui/material_ui.dart';

import '../theme/koi_colors.dart';

class KoiMark extends StatelessWidget {
  const KoiMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: KoiColors.koi,
        shape: BoxShape.circle,
      ),
      child: Text(
        'K',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.46,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
