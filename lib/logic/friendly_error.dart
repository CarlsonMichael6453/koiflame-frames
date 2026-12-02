import 'package:supabase_flutter/supabase_flutter.dart';

import 'photo_prepare.dart';

String friendlyError(Object error) {
  if (error is PhotoTooLargeException) {
    return 'That photo is too large. Try a smaller one.';
  }
  if (error is UnsupportedPhotoException) {
    return 'That photo format is not supported. Use a JPG or PNG.';
  }
  if (error is AuthException) {
    return _authMessage(error.message);
  }
  if (error is PostgrestException) {
    return _postgrestMessage(error);
  }
  if (error is StorageException) {
    return 'The photo could not be saved. Check the Wi-Fi and try again.';
  }

  final text = error.toString();
  if (_isOffline(text)) {
    return 'We could not reach KoiFlame Frames. Check the Wi-Fi and try again.';
  }
  return 'Something went wrong. Please try again.';
}

String _authMessage(String message) {
  final lower = message.toLowerCase();
  if (lower.contains('invalid login')) {
    return 'That email or password did not match. Try again.';
  }
  if (lower.contains('already registered') ||
      lower.contains('already been registered')) {
    return 'An account with that email already exists. Sign in instead.';
  }
  if (lower.contains('email not confirmed')) {
    return 'Confirm your email first, then sign in. Check your inbox.';
  }
  if (lower.contains('password')) {
    return 'Use a password of at least 6 characters.';
  }
  if (_isOffline(lower)) {
    return 'We could not reach KoiFlame Frames. Check the Wi-Fi and try again.';
  }
  return 'Sign-in did not work. Please try again.';
}

String _postgrestMessage(PostgrestException error) {
  final text = '${error.message} ${error.code ?? ''}'.toLowerCase();
  if (text.contains('album not found') || error.code == 'P0002') {
    return 'That PIN did not match an album. Ask the person who made it to read it again.';
  }
  if (text.contains('album name')) {
    return 'Give the album a name, up to 60 characters.';
  }
  if (text.contains('not authenticated') || error.code == '28000') {
    return 'Please sign in again.';
  }
  if (_isOffline(text)) {
    return 'We could not reach KoiFlame Frames. Check the Wi-Fi and try again.';
  }
  return 'That did not work. Please try again.';
}

bool _isOffline(String text) {
  final lower = text.toLowerCase();
  return lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('network') ||
      lower.contains('connection') ||
      lower.contains('offline') ||
      lower.contains('xmlhttprequest');
}
