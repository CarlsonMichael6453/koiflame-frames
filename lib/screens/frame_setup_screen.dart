import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../logic/friendly_error.dart';
import '../models/album.dart';
import '../models/frame_settings.dart';
import '../theme/koi_colors.dart';
import '../widgets/warm_button.dart';

class FrameSetupScreen extends StatefulWidget {
  const FrameSetupScreen({super.key});

  @override
  State<FrameSetupScreen> createState() => _FrameSetupScreenState();
}

class _FrameSetupScreenState extends State<FrameSetupScreen> {
  List<Album>? _albums;
  String? _error;
  bool _started = false;
  bool _loading = true;
  bool _saving = false;
  late FrameSettings _draft;
  late final TextEditingController _nameController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _draft = AppScope.of(context).session.settings;
    _nameController = TextEditingController(text: _draft.frameName);
    _load();
  }

  @override
  void dispose() {
    if (_started) _nameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final albums = await AppScope.of(context).albums.listMine();
      if (!mounted) return;
      setState(() {
        _albums = albums;
        _loading = false;
        if (_draft.albumId == null && albums.isNotEmpty) {
          _draft = _draft.copyWith(albumId: albums.first.id);
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(error);
      });
    }
  }

  Future<void> _start() async {
    final albumId = _draft.albumId;
    final userId = AppScope.of(context).session.user?.id;
    if (albumId == null || userId == null) {
      setState(() => _error = 'Choose an album first.');
      return;
    }
    final name = _draft.frameName.trim().isEmpty
        ? 'Frame'
        : _draft.frameName.trim();
    final next = _draft.copyWith(frameName: name, albumId: albumId);
    setState(() => _saving = true);
    final session = AppScope.of(context).session;
    final albums = AppScope.of(context).albums;
    await session.updateSettings(next);
    try {
      await albums.saveFrame(
        frameId: next.frameId,
        userId: userId,
        albumId: albumId,
        name: next.frameName,
        secondsPerSlide: next.secondsPerSlide,
        shuffle: next.shuffle,
      );
    } catch (_) {
      // The frame still starts from the settings saved on this device.
    }
    if (!mounted) return;
    session.suppressAutoStart = false;
    context.go('/frame/play');
  }

  @override
  Widget build(BuildContext context) {
    final albums = _albums ?? const <Album>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Set up this frame'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () {
            AppScope.of(context).session.suppressAutoStart = true;
            context.go('/home');
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: KoiColors.koi),
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: KoiColors.danger,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (albums.isEmpty)
                        const Text(
                          'Join or create an album on this account first. Then come back and choose it here.',
                          style: TextStyle(fontSize: 18, height: 1.4),
                        )
                      else ...[
                        const Text(
                          'Which album should this frame show?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final album in albums) ...[
                          _AlbumChoice(
                            name: album.name,
                            selected: album.id == _draft.albumId,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(albumId: album.id),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                      const SizedBox(height: 18),
                      const Text(
                        'How long each photo stays',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final seconds in FrameSettings.secondChoices)
                            ChoiceChip(
                              label: Text(
                                seconds == 60 ? '1 min' : '$seconds sec',
                                style: const TextStyle(fontSize: 16),
                              ),
                              selected: _draft.secondsPerSlide == seconds,
                              selectedColor: KoiColors.koi,
                              labelStyle: TextStyle(
                                color: _draft.secondsPerSlide == seconds
                                    ? Colors.white
                                    : KoiColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) => setState(
                                () => _draft = _draft.copyWith(
                                  secondsPerSlide: seconds,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _SwitchRow(
                        title: 'Mix up the order',
                        subtitle:
                            'Otherwise photos play from oldest to newest.',
                        value: _draft.shuffle,
                        onChanged: (value) => setState(
                          () => _draft = _draft.copyWith(shuffle: value),
                        ),
                      ),
                      _SwitchRow(
                        title: 'Start the slideshow when this device opens',
                        subtitle: 'Turn this on for a frame that should come back after a restart.',
                        value: _draft.autoStart,
                        onChanged: (value) => setState(
                          () => _draft = _draft.copyWith(autoStart: value),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name this frame',
                          hintText: 'Living room',
                        ),
                        style: const TextStyle(fontSize: 18),
                        onChanged: (value) =>
                            _draft = _draft.copyWith(frameName: value),
                      ),
                      const SizedBox(height: 20),
                      WarmButton(
                        label: 'Start slideshow',
                        busy: _saving,
                        onPressed: albums.isEmpty ? null : _start,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _AlbumChoice extends StatelessWidget {
  const _AlbumChoice({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? KoiColors.koi : KoiColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? KoiColors.koi : KoiColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? Colors.white : KoiColors.muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : KoiColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 15, color: KoiColors.muted),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: KoiColors.sage,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
