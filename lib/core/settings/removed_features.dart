import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Deletes what removed features left on the phone.
///
/// Spotify sync (1.1.0 only, removed in 1.1.1) stored its settings and
/// song matches in preferences and its sign-in token in secure storage.
abstract final class RemovedFeatures {
  /// Preference keys of removed features.
  static const preferenceKeys = ['spotify.settings', 'spotify.matches'];

  /// Secure storage keys of removed features.
  static const secureKeys = ['spotify.token'];

  /// Removes the leftovers; never throws, so startup is not blocked.
  static Future<void> cleanUp(
    SharedPreferences preferences, [
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  ]) async {
    try {
      for (final key in preferenceKeys) {
        if (preferences.containsKey(key)) await preferences.remove(key);
      }
      for (final key in secureKeys) {
        await storage.delete(key: key);
      }
    } on Object {
      // Leftovers are harmless; try again on the next start.
    }
  }
}
