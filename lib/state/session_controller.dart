import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/pin.dart';
import '../models/frame_settings.dart';
import '../services/frame_settings_store.dart';

class SessionController extends ChangeNotifier {
  SessionController({FrameSettingsStore? settingsStore})
    : _settingsStore = settingsStore ?? FrameSettingsStore() {
    _subscription = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      if (!_disposed) notifyListeners();
    });
  }

  final FrameSettingsStore _settingsStore;
  late final StreamSubscription<AuthState> _subscription;
  bool _disposed = false;

  FrameSettings settings = FrameSettings.fresh();
  String? pendingPin;

  /// Set when someone leaves the slideshow, so this visit does not jump
  /// straight back into it. A fresh launch starts false.
  bool suppressAutoStart = false;

  Session? get session => Supabase.instance.client.auth.currentSession;
  User? get user => session?.user;
  bool get isSignedIn => session != null;

  bool get shouldAutoStart =>
      !suppressAutoStart &&
      settings.autoStart &&
      settings.albumId != null &&
      settings.albumId!.isNotEmpty;

  String get displayName {
    final meta = user?.userMetadata?['display_name'];
    if (meta is String && meta.trim().isNotEmpty) return meta.trim();
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'there';
  }

  Future<void> loadSettings() async {
    settings = await _settingsStore.load();
    if (!_disposed) notifyListeners();
  }

  Future<void> updateSettings(FrameSettings next) async {
    settings = next;
    await _settingsStore.save(next);
    if (!_disposed) notifyListeners();
  }

  void rememberPin(String pin) {
    final normalized = normalizePin(pin);
    if (normalized.isEmpty) return;
    pendingPin = normalized;
  }

  void clearPendingPin() {
    pendingPin = null;
  }

  Future<void> signOut() {
    suppressAutoStart = true;
    return Supabase.instance.client.auth.signOut();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
