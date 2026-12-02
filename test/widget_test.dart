import 'package:flutter_test/flutter_test.dart';
import 'package:koiflame_frames/app.dart';

void main() {
  testWidgets('explains how to connect Supabase when it is not configured', (
    tester,
  ) async {
    await tester.pumpWidget(const KoiFlameApp(cache: null));
    expect(
      find.text('KoiFlame Frames needs a Supabase project'),
      findsOneWidget,
    );
  });
}
