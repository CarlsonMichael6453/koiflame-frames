import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../logic/friendly_error.dart';
import '../logic/pin.dart';
import '../models/album.dart';
import '../theme/koi_colors.dart';
import '../widgets/warm_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<List<Album>>? _albums;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _albums ??= _load();
  }

  Future<List<Album>> _load() {
    return AppScope.of(context).albums.listMine();
  }

  Future<void> _reload() async {
    setState(() => _albums = _load());
    await _albums;
  }

  Future<void> _createAlbum() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _NameAlbumDialog(),
    );
    if (name == null || !mounted) return;
    try {
      final album = await AppScope.of(context).albums.create(name);
      if (!mounted) return;
      context.go('/albums/${album.id}');
    } catch (error) {
      if (!mounted) return;
      _showMessage(friendlyError(error));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RefreshIndicator(
              color: KoiColors.koi,
              onRefresh: _reload,
              child: FutureBuilder<List<Album>>(
                future: _albums,
                builder: (context, snapshot) {
                  final albums = snapshot.data;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Hello, ${session.displayName}',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: () => session.signOut(),
                            child: const Text(
                              'Sign out',
                              style: TextStyle(
                                fontSize: 16,
                                color: KoiColors.koiDeep,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Albums you share with family.',
                        style: TextStyle(fontSize: 18, color: KoiColors.muted),
                      ),
                      const SizedBox(height: 18),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: KoiColors.koi,
                            ),
                          ),
                        )
                      else if (snapshot.hasError)
                        _ErrorBlock(
                          message: friendlyError(snapshot.error!),
                          onRetry: _reload,
                        )
                      else if (albums == null || albums.isEmpty)
                        const _EmptyAlbums()
                      else
                        for (final album in albums) ...[
                          _AlbumCard(
                            album: album,
                            isOwner: album.isOwner(session.user!.id),
                            onOpen: () => context.go('/albums/${album.id}'),
                          ),
                          const SizedBox(height: 12),
                        ],
                      const SizedBox(height: 8),
                      WarmButton(
                        label: 'Create an album',
                        onPressed: _createAlbum,
                      ),
                      const SizedBox(height: 12),
                      WarmButton(
                        label: 'Join with a PIN',
                        secondary: true,
                        onPressed: () {
                          session.clearPendingPin();
                          context.go('/join');
                        },
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'This device',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Fill the screen with an album. It keeps playing if the Wi-Fi drops, and new photos show up on their own.',
                        style: TextStyle(fontSize: 18, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      WarmButton(
                        label: 'Use as a picture frame',
                        secondary: true,
                        onPressed: () {
                          session.suppressAutoStart = true;
                          context.go('/frame');
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({
    required this.album,
    required this.isOwner,
    required this.onOpen,
  });

  final Album album;
  final bool isOwner;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final count = album.photoCount;
    final photos = count == 1 ? '1 photo' : '$count photos';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      album.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isOwner ? '$photos · You made this' : photos,
                      style: const TextStyle(
                        fontSize: 16,
                        color: KoiColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'PIN ${formatPin(album.pin)}',
                      style: const TextStyle(
                        fontSize: 16,
                        letterSpacing: 1,
                        color: KoiColors.koiDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: KoiColors.muted, size: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyAlbums extends StatelessWidget {
  const _EmptyAlbums();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Text(
        'No albums yet. Start one for your family, or join one with a PIN.',
        style: TextStyle(fontSize: 18, height: 1.4),
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(fontSize: 18, color: KoiColors.danger),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Try again',
              style: TextStyle(fontSize: 16, color: KoiColors.koiDeep),
            ),
          ),
        ],
      ),
    );
  }
}

class _NameAlbumDialog extends StatefulWidget {
  const _NameAlbumDialog();

  @override
  State<_NameAlbumDialog> createState() => _NameAlbumDialogState();
}

class _NameAlbumDialogState extends State<_NameAlbumDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: KoiColors.paper,
      title: const Text('Name the album'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          hintText: 'Family, Grandkids, Kitchen',
        ),
        style: const TextStyle(fontSize: 18),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Create')),
      ],
    );
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty || name.length > 60) return;
    Navigator.pop(context, name);
  }
}
