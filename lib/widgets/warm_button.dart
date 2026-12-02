import 'package:material_ui/material_ui.dart';

import '../theme/koi_colors.dart';

class WarmButton extends StatelessWidget {
  const WarmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.secondary = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool secondary;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final background = destructive
        ? KoiColors.danger
        : secondary
        ? KoiColors.paper
        : KoiColors.koi;
    final foreground = secondary ? KoiColors.ink : Colors.white;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background.withValues(alpha: 0.5),
          disabledForegroundColor: foreground.withValues(alpha: 0.8),
          side: secondary
              ? const BorderSide(color: KoiColors.line)
              : BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        child: busy
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: foreground,
                ),
              )
            : Text(label),
      ),
    );
  }
}
