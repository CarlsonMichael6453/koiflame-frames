import 'package:flutter/foundation.dart';

import '../config/supabase_config.dart';

/// Letters and numbers on an album PIN. I, O, 0, and 1 are left out on purpose.
const pinAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

String normalizePin(String raw) {
  final cleaned = raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  return cleaned.length <= 6 ? cleaned : cleaned.substring(0, 6);
}

bool isCompletePin(String pin) =>
    pin.length == 6 && pin.split('').every(pinAlphabet.contains);

String formatPin(String pin) {
  final normalized = normalizePin(pin);
  if (normalized.length <= 3) return normalized;
  return '${normalized.substring(0, 3)} ${normalized.substring(3)}';
}

/// A link someone can open in a browser. Null on a phone unless a public
/// web address was provided with PUBLIC_WEB_ORIGIN.
String? inviteLink(String pin) {
  final normalized = normalizePin(pin);
  final configured = SupabaseConfig.webOrigin;
  if (configured != null) return '$configured/#/join/$normalized';
  if (!kIsWeb) return null;
  final base = Uri.base;
  var path = base.path;
  if (!path.endsWith('/')) path = '$path/';
  return '${base.origin}$path#/join/$normalized';
}

String inviteMessage({required String albumName, required String pin}) {
  final pretty = formatPin(pin);
  final link = inviteLink(pin);
  final sentence =
      'Join our KoiFlame Frames album "$albumName" with PIN $pretty.';
  if (link == null) {
    return '$sentence Open KoiFlame Frames and tap Join with a PIN.';
  }
  return '$sentence\n$link';
}
