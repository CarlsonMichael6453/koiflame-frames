import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app_scope.dart';
import '../logic/friendly_error.dart';
import '../logic/pin.dart';
import '../models/album.dart';
import '../models/photo.dart';
import '../theme/koi_colors.dart';
import '../widgets/warm_button.dart';

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key, required this.albumId});

  final String albumId;

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  Album? _album;
  List<Photo> _photos = const [];
  bool _started = false;
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  String? _uploadStatus;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final scope = AppScope.of(context);
      final albums = await scope.albums.listMine();
      Album? album;
      for (final item in albums) {
        if (item.id == widget.albumId) album = item;
      }
      if (album == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'This album is not on your account.';
        });
        return;
      }
      final photos = await scope.photos.withSignedUrls(
        await scope.photos.list(widget.albumId),
      );
      if (!mounted) return;
      setState(() {
        _album = album;
        _photos = photos;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(error);
      });
    }
  }

  Future<void> _upload() async {
    final userId = AppScope.of(context).session.user?.id;
    if (userId == null) return;
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 1920,
      imageQuality: 82,
    );
    if (picked.isEmpty || !mounted) return;
    if (picked.length > 40) {
      _snack('Please add up to 40 photos at a time.');
      return;
    }

    var added = 0;
    var failed = 0;
    final photos = AppScope.of(context).photos;
    setState(() {
      _uploading = true;
      _uploadStatus = 'Preparing 1 of ${picked.length}';
    });
    for (var i = 0; i < picked.length; i++) {
      if (!mounted) return;
      setState(() => _uploadStatus = 'Adding ${i + 1} of ${picked.length}');
      try {
        final bytes = await picked[i].readAsBytes();
        await Future<void>.delayed(Duration.zero);
        await photos.upload(
          albumId: widget.albumId,
          userId: userId,
          bytes: bytes,
        );
        added += 1;
      } catch (_) {
        failed += 1;
      }
    }
    if (!mounted) return;
    setState(() {
      _uploading = false;
      _uploadStatus = null;
    });
    if (failed == 0) {
      _snack(added == 1 ? 'Added 1 photo.' : 'Added $added photos.');
    } else {
      _snack('Added $added. $failed could not be added.');
    }
    await _refresh();
  }

  Future<void> _deletePhoto(Photo photo) async {
    final album = _album;
    final userId = AppScope.of(context).session.user?.id;
    if (album == null || userId == null) return;
    final allowed = album.isOwner(userId) || photo.uploadedBy == userId;
    if (!allowed) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: KoiColors.paper,
        title: const Text('Remove this photo?'),
        content: const Text(
          'It will disappear from the album and from every frame.',
          style: TextStyle(fontSize: 18, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: KoiColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.of(context).photos.delete(photo);
      if (!mounted) return;
      setState(() {
        _photos = [
          for (final item in _photos)
            if (item.id != photo.id) item,
        ];
      });
    } catch (error) {
      if (!mounted) return;
      _snack(friendlyError(error));
    }
  }

  Future<void> _share() async {
    final album = _album;
    if (album == null) return;
    final text = inviteMessage(albumName: album.name, pin: album.pin);
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, title: 'Join ${album.name}'),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      _snack('Invite copied.');
    }
  }

  Future<void> _copyPin() async {
    final album = _album;
    if (album == null) return;
    await Clipboard.setData(ClipboardData(text: album.pin));
    if (!mounted) return;
    _snack('PIN copied.');
  }

  Future<void> _leaveOrDelete() async {
    final album = _album;
    final userId = AppScope.of(context).session.user?.id;
    if (album == null || userId == null) return;
    final owner = album.isOwner(userId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: KoiColors.paper,
        title: Text(owner ? 'Delete this album?' : 'Leave this album?'),
        content: Text(
          owner
              ? '“${album.name}” and its photos will be removed for everyone, including every frame.'
              : 'You will stop seeing “${album.name}”. Other people keep it.',
          style: const TextStyle(fontSize: 18, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              owner ? 'Delete album' : 'Leave album',
              style: const TextStyle(color: KoiColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final albums = AppScope.of(context).albums;
      if (owner) {
        await albums.deleteAlbum(album.id);
      } else {
        await albums.leave(albumId: album.id, userId: userId);
      }
      if (!mounted) return;
      context.go('/home');
    } catch (error) {
      if (!mounted) return;
      _snack(friendlyError(error));
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final album = _album;
    final userId = AppScope.of(context).session.user?.id;
    return Scaffold(
      appBar: AppBar(
        title: Text(album?.name ?? 'Album'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          if (album != null)
            IconButton(
              tooltip: album.isOwner(userId ?? '')
                  ? 'Delete album'
                  : 'Leave album',
              onPressed: _leaveOrDelete,
              icon: Icon(
                album.isOwner(userId ?? '')
                    ? Icons.delete_outline
                    : Icons.logout,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: _loading && album == null
                ? const Center(
                    child: CircularProgressIndicator(color: KoiColors.koi),
                  )
                : _error != null && album == null
                ? _Message(message: _error!, onRetry: _refresh)
                : Column(
                    children: [
                      if (album != null)
                        _PinBanner(
                          album: album,
                          onCopy: _copyPin,
                          onShare: _share,
                        ),
                      if (_uploadStatus != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Text(
                            _uploadStatus!,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      Expanded(
                        child: _photos.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'No photos yet. Add the first one from this phone.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 18, height: 1.4),
                                  ),
                                ),
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final cols = constraints.maxWidth >= 800
                                      ? 4
                                      : constraints.maxWidth >= 520
                                      ? 3
                                      : 2;
                                  return GridView.builder(
                                    padding: const EdgeInsets.all(16),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: cols,
                                          crossAxisSpacing: 10,
                                          mainAxisSpacing: 10,
                                        ),
                                    itemCount: _photos.length,
                                    itemBuilder: (context, index) {
                                      final photo = _photos[index];
                                      final canDelete =
                                          userId != null &&
                                          (album?.isOwner(userId) == true ||
                                              photo.uploadedBy == userId);
                                      return _PhotoTile(
                                        photo: photo,
                                        canDelete: canDelete,
                                        onDelete: () => _deletePhoto(photo),
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: WarmButton(
                          label: 'Add photos',
                          busy: _uploading,
                          onPressed: _upload,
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

class _PinBanner extends StatelessWidget {
  const _PinBanner({
    required this.album,
    required this.onCopy,
    required this.onShare,
  });

  final Album album;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Family PIN',
                style: TextStyle(fontSize: 16, color: KoiColors.muted),
              ),
              const SizedBox(height: 4),
              Text(
                formatPin(album.pin),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Anyone with this PIN can add photos.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(onPressed: onCopy, child: const Text('Copy PIN')),
                  TextButton(
                    onPressed: onShare,
                    child: const Text('Share invite'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.canDelete,
    required this.onDelete,
  });

  final Photo photo;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final url = photo.signedUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: KoiColors.line,
            child: url == null
                ? const Icon(Icons.image_outlined, color: KoiColors.muted)
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => const Icon(
                      Icons.broken_image_outlined,
                      color: KoiColors.muted,
                    ),
                  ),
          ),
          if (canDelete)
            Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: KoiColors.paper.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Remove photo',
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: KoiColors.danger,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
