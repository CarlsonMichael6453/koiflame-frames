import 'package:material_ui/material_ui.dart';

import 'services/album_repository.dart';
import 'services/photo_cache.dart';
import 'services/photo_repository.dart';
import 'state/session_controller.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.session,
    required this.cache,
    required this.albums,
    required this.photos,
    required super.child,
  });

  final SessionController session;
  final PhotoCache cache;
  final AlbumRepository albums;
  final PhotoRepository photos;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      session != oldWidget.session || cache != oldWidget.cache;
}
