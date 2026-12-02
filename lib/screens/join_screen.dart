import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../logic/friendly_error.dart';
import '../logic/pin.dart';
import '../theme/koi_colors.dart';
import '../widgets/warm_button.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, required this.initialPin});

  final String initialPin;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late final TextEditingController _pin;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pin = TextEditingController(text: normalizePin(widget.initialPin));
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final pin = normalizePin(_pin.text);
    if (!isCompletePin(pin)) {
      setState(() => _error = 'A PIN is 6 letters and numbers.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final album = await AppScope.of(context).albums.join(pin);
      if (!mounted) return;
      AppScope.of(context).session.clearPendingPin();
      context.go('/albums/${album.id}');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = friendlyError(error);
      });
    }
  }

  void _back() {
    AppScope.of(context).session.clearPendingPin();
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join an album'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _busy ? null : _back,
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Ask the person who created the album for the 6-character PIN.',
                  style: TextStyle(fontSize: 18, height: 1.4),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _pin,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    letterSpacing: 8,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: 'ABC123',
                  ),
                  onChanged: (value) {
                    final normalized = normalizePin(value);
                    if (normalized != value) {
                      _pin.value = TextEditingValue(
                        text: normalized,
                        selection: TextSelection.collapsed(
                          offset: normalized.length,
                        ),
                      );
                    }
                  },
                  onSubmitted: (_) => _join(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: KoiColors.danger,
                      fontSize: 16,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                WarmButton(label: 'Join', busy: _busy, onPressed: _join),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
