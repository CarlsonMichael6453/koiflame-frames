import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config/supabase_config.dart';
import 'services/photo_cache.dart';
import 'services/photo_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  PhotoCache? cache;
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      // The dashboard still calls this the anon key. Newer projects label
      // the same client key "publishable". Either value belongs here.
      publishableKey: SupabaseConfig.anonKey,
    );
    cache = PhotoCache(await openPhotoDatabase());
  }

  runApp(KoiFlameApp(cache: cache));
}
