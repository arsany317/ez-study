import 'package:shared_preferences/shared_preferences.dart';

/// Where the app keeps its data.
///
/// Today it is the device itself (shared_preferences). A Firebase version can
/// be dropped in later: write another class that implements AppStorage and
/// pass it to useStorage(). No screen touches this file.
abstract class AppStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

/// Keeps the data in the phone's own preferences.
class PrefsStorage implements AppStorage {
  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<String?> read(String key) async {
    final prefs = await _instance();
    return prefs.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await _instance();
    await prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    final prefs = await _instance();
    await prefs.remove(key);
  }
}

/// The storage the app uses right now.
AppStorage appStorage = PrefsStorage();

/// Swaps the storage, for example to move the app to Firebase later.
void useStorage(AppStorage storage) {
  appStorage = storage;
}
