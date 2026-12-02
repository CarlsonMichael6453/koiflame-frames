import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'config/supabase_config.dart';
import 'routing/app_router.dart';
import 'screens/setup_required_screen.dart';
import 'screens/splash_screen.dart';
import 'services/album_repository.dart';
import 'services/photo_cache.dart';
import 'services/photo_repository.dart';
import 'state/session_controller.dart';
import 'theme/koi_colors.dart';

class KoiFlameApp extends StatefulWidget {
  const KoiFlameApp({super.key, required this.cache});

  final PhotoCache? cache;

  @override
  State<KoiFlameApp> createState() => _KoiFlameAppState();
}

class _KoiFlameAppState extends State<KoiFlameApp> {
  SessionController? _session;
  GoRouter? _router;
  AlbumRepository? _albums;
  PhotoRepository? _photos;

  @override
  void initState() {
    super.initState();
    final cache = widget.cache;
    if (!SupabaseConfig.isConfigured || cache == null) return;
    _albums = AlbumRepository();
    _photos = PhotoRepository();
    final session = SessionController();
    _session = session;
    session.loadSettings().then((_) {
      if (!mounted) return;
      setState(() => _router = buildRouter(session));
    });
  }

  @override
  void dispose() {
    _router?.dispose();
    _session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final cache = widget.cache;
    final router = _router;
    final albums = _albums;
    final photos = _photos;
    if (!SupabaseConfig.isConfigured ||
        cache == null ||
        session == null ||
        albums == null ||
        photos == null) {
      return MaterialApp(
        title: 'KoiFlame Frames',
        theme: buildKoiTheme(),
        home: const SetupRequiredScreen(),
      );
    }
    if (router == null) {
      return MaterialApp(
        title: 'KoiFlame Frames',
        theme: buildKoiTheme(),
        home: const SplashScreen(),
      );
    }
    return AppScope(
      session: session,
      cache: cache,
      albums: albums,
      photos: photos,
      child: MaterialApp.router(
        title: 'KoiFlame Frames',
        theme: buildKoiTheme(),
        routerConfig: router,
      ),
    );
  }
}
