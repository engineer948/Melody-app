import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/core/settings/removed_features.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('removes Spotify leftovers and keeps other settings', () async {
    SharedPreferences.setMockInitialValues({
      'spotify.settings': '{"enabled":true}',
      'spotify.matches': '{}',
      'player.volume': 0.5,
    });
    FlutterSecureStorage.setMockInitialValues({
      'spotify.token': 'secret',
      'tailnet.key': 'keep',
    });
    final prefs = await SharedPreferences.getInstance();

    await RemovedFeatures.cleanUp(prefs);

    expect(prefs.getKeys(), {'player.volume'});
    expect(
      await const FlutterSecureStorage().read(key: 'spotify.token'),
      isNull,
    );
    expect(await const FlutterSecureStorage().read(key: 'tailnet.key'), 'keep');
  });
}
