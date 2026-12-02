import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_scope.dart';
import '../logic/slideshow_playlist.dart';
import '../models/frame_settings.dart';
import '../models/photo.dart';
import '../services/photo_cache.dart';
import '../services/photo_repository.dart';
import '../state/session_controller.dart';
import '../theme/koi_colors.dart';

class FramePlayerScreen extends StatefulWidget {
  const FramePlayerScreen({super.key});

  @override
  State<FramePlayerScreen> createState() => _FramePlayerScreenState();
}

class _FramePlayerScreenState extends State<FramePlayerScreen> {
  SlideshowPlaylist? _playlist;
  FrameSettings? _settings;
  final Map<String, Uint8List> _memory = {};
  Timer? _advanceTimer;
  Timer? _pollTimer;
  Timer? _hideControlsTimer;
  RealtimeChannel? _channel;
  bool _booting = true;
  bool _online = true;
  bool _controls = false;
  bool _refreshing = false;
  String? _albumName;

  PhotoCache get _cache => AppScope.of(context).cache;
  PhotoRepository get _photos => AppScope.of(context).photos;
  SessionController get _session => AppScope.of(context).session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_playlist != null) return;
    final settings = _session.settings;
    _settings = settings;
    _playlist = SlideshowPlaylist(shuffle: settings.shuffle);
    if (settings.albumId == null) {
      _booting = false;
      return;
    }
    _boot(settings.albumId!);
  }

  Future<void> _boot(String albumId) async {
    final cache = _cache;
    final albums = AppScope.of(context).albums;
    await _keepAwake();
    try {
      final mine = await albums.listMine();
      if (!mounted) return;
      for (final album in mine) {
        if (album.id == albumId) {
          setState(() => _albumName = album.name);
        }
      }
    } catch (_) {}
    try {
      final cached = await cache.loadManifest(albumId);
      if (!mounted) return;
      if (cached.isNotEmpty) {
        _playlist!.merge(cached);
        setState(() => _booting = false);
        await _preloadAround();
        _armAdvance();
      }
    } catch (_) {}
    if (!mounted) return;
    await _refresh(albumId);
    if (!mounted) return;
    _listen(albumId);
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _refresh(albumId);
    });
    if (mounted && _booting) setState(() => _booting = false);
    if (mounted) _reveal();
  }

  Future<void> _keepAwake() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } catch (_) {}
  }

  Future<void> _refresh(String albumId) async {
    if (_refreshing || !mounted) return;
    final photos = _photos;
    final cache = _cache;
    _refreshing = true;
    try {
      final remote = await photos.list(albumId);
      if (!mounted) return;
      final added = _playlist!.merge(remote);
      _online = true;
      await cache.saveManifest(albumId, List<Photo>.from(_playlist!.photos));
      if (!mounted) return;
      if (added.isNotEmpty && _playlist!.photos.length != added.length) {
        await _showNewest(added.first);
      } else {
        await _preloadAround();
        _armAdvance();
      }
      unawaited(_cacheMissing(albumId));
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _online = false);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _cacheMissing(String albumId) async {
    if (!mounted) return;
    final cache = _cache;
    final photos = _photos;
    for (final photo in List<Photo>.from(_playlist!.photos)) {
      final existing = await cache.getBytes(photo.id);
      if (existing != null) continue;
      try {
        final bytes = await photos.download(photo.storagePath);
        await cache.putBytes(photo.id, bytes);
      } catch (_) {}
      if (!mounted) return;
    }
  }

  void _listen(String albumId) {
    _channel = Supabase.instance.client
        .channel('album-photos:$albumId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'photos',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'album_id',
            value: albumId,
          ),
          callback: (payload) {
            if (payload.eventType == PostgresChangeEvent.delete) {
              final id = payload.oldRecord['id']?.toString();
              if (id != null) unawaited(_removePhoto(albumId, id));
              return;
            }
            if (payload.eventType != PostgresChangeEvent.insert) return;
            final photo = Photo.tryParse(payload.newRecord);
            if (photo == null || photo.albumId != albumId) return;
            unawaited(_showNewest(photo.id, incoming: photo));
          },
        )
        .subscribe();
  }

  Future<void> _showNewest(String id, {Photo? incoming}) async {
    if (!mounted) return;
    final cache = _cache;
    final playlist = _playlist!;
    if (incoming != null) {
      final added = playlist.merge([...playlist.photos, incoming]);
      if (!added.contains(id) && playlist.current?.id == id) return;
    }
    Photo? target;
    for (final item in playlist.photos) {
      if (item.id == id) target = item;
    }
    if (target == null) return;
    final bytes = await _bytesFor(target);
    if (!mounted || bytes == null) return;
    final index = playlist.photos.indexWhere((item) => item.id == id);
    if (index == -1) return;
    setState(() => playlist.index = index);
    _remember(id, bytes);
    _armAdvance();
    final albumId = _settings?.albumId;
    if (albumId != null) {
      await cache.saveManifest(albumId, List<Photo>.from(playlist.photos));
    }
  }

  Future<void> _removePhoto(String albumId, String id) async {
    if (!mounted) return;
    final cache = _cache;
    _playlist!.remove(id);
    _memory.remove(id);
    await cache.remove(id);
    if (!mounted) return;
    await cache.saveManifest(albumId, List<Photo>.from(_playlist!.photos));
    if (!mounted) return;
    await _preloadAround();
    _armAdvance();
    if (mounted) setState(() {});
  }

  Future<void> _preloadAround() async {
    final current = _playlist?.current;
    final upcoming = _playlist?.upcoming;
    if (current != null) {
      final bytes = await _bytesFor(current);
      if (bytes != null) _remember(current.id, bytes);
    }
    if (!mounted) return;
    if (upcoming != null) {
      final bytes = await _bytesFor(upcoming);
      if (bytes != null) _remember(upcoming.id, bytes);
    }
    if (mounted) setState(() {});
  }

  Future<Uint8List?> _bytesFor(Photo photo) async {
    if (!mounted) return _memory[photo.id];
    final cache = _cache;
    final photos = _photos;
    final cached = _memory[photo.id] ?? await cache.getBytes(photo.id);
    if (cached != null) return cached;
    try {
      final downloaded = await photos.download(photo.storagePath);
      await cache.putBytes(photo.id, downloaded);
      if (mounted) setState(() => _online = true);
      return downloaded;
    } catch (_) {
      if (mounted) setState(() => _online = false);
      return null;
    }
  }

  void _remember(String id, Uint8List bytes) {
    _memory[id] = bytes;
    if (_memory.length <= 4) return;
    final keep = <String>{
      if (_playlist?.current != null) _playlist!.current!.id,
      if (_playlist?.upcoming != null) _playlist!.upcoming!.id,
      id,
    };
    _memory.removeWhere((key, _) => !keep.contains(key));
  }

  void _armAdvance() {
    _advanceTimer?.cancel();
    final count = _playlist?.photos.length ?? 0;
    final seconds = _settings?.secondsPerSlide ?? 10;
    if (count <= 1) return;
    _advanceTimer = Timer(Duration(seconds: seconds), () async {
      if (!mounted) return;
      setState(() => _playlist!.advance());
      await _preloadAround();
      _armAdvance();
    });
  }

  void _reveal() {
    setState(() => _controls = true);
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _controls = false);
    });
    unawaited(_keepAwake());
  }

  Future<void> _exit() async {
    _session.suppressAutoStart = true;
    await _release();
    if (!mounted) return;
    context.go('/frame');
  }

  Future<void> _release() async {
    _advanceTimer?.cancel();
    _pollTimer?.cancel();
    _hideControlsTimer?.cancel();
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      await Supabase.instance.client.removeChannel(channel);
    }
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (_) {}
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _pollTimer?.cancel();
    _hideControlsTimer?.cancel();
    final channel = _channel;
    if (channel != null) {
      Supabase.instance.client.removeChannel(channel);
    }
    unawaited(WakelockPlus.disable());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlist = _playlist;
    final albumId = _settings?.albumId;
    final current = playlist?.current;
    final bytes = current == null ? null : _memory[current.id];

    return Scaffold(
      backgroundColor: KoiColors.night,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _reveal,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (albumId == null)
              const _CenterMessage(
                title: 'Choose an album for this frame',
                body: 'Open the frame settings and pick which album to show.',
              )
            else if (_booting && (playlist == null || playlist.photos.isEmpty))
              const _CenterMessage(
                title: 'Getting the photos ready',
                body: 'This only takes a moment the first time.',
              )
            else if (playlist == null || playlist.photos.isEmpty)
              _CenterMessage(
                title: 'This album is empty',
                body: _online
                    ? 'Photos will show up here as soon as someone adds them.'
                    : 'Connect to Wi-Fi once so this frame can save the album.',
              )
            else if (bytes == null)
              const Center(
                child: CircularProgressIndicator(color: KoiColors.koi),
              )
            else
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: Image.memory(
                  bytes,
                  key: ValueKey(current!.id),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            if (!_online && playlist != null && playlist.photos.isNotEmpty)
              const Positioned(
                top: 28,
                left: 0,
                right: 0,
                child: Center(child: _OfflinePill()),
              ),
            if (_controls ||
                albumId == null ||
                (playlist != null && playlist.photos.isEmpty && !_booting))
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _albumName ?? 'Slideshow',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: KoiColors.paper,
                          foregroundColor: KoiColors.ink,
                          minimumSize: const Size(120, 52),
                          textStyle: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: _exit,
                        child: const Text('Exit'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OfflinePill extends StatelessWidget {
  const _OfflinePill();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: KoiColors.nightSoft.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          'Playing saved photos',
          style: TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
    );
  }
}

class _CenterMessage extends StatelessWidget {
  const _CenterMessage({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFE6D5C8),
                  fontSize: 18,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
