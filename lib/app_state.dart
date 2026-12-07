import 'dart:async';
import 'dart:convert';
import 'app_json.dart';
import 'data_store.dart';
import 'storage.dart';
import 'study_tools_store.dart';
import 'user_store.dart';

const _usersKey = 'ez.users.v2';
const _dataKey = 'ez.data.v2';
const _toolsKey = 'ez.tools';

/// Reads what was saved on the device. Called once at startup, before the
/// first screen is built.
Future<void> loadAppState() async {
  await _load(_usersKey, userStoreFromJson);
  await _load(_dataKey, dataStoreFromJson);
  await _load(_toolsKey, studyToolsFromJson);
}

Future<void> _load(
  String key,
  void Function(Map<String, dynamic> json) apply,
) async {
  try {
    final text = await appStorage.read(key);
    if (text == null || text.isEmpty) return;
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) apply(decoded);
  } catch (_) {
    // Old or broken data: keep the built-in demo data instead of crashing.
  }
}

// Saving after every change, with a short delay so a burst of changes
// (typing, the stopwatch ticking) does not write the file over and over.
const _saveDelay = Duration(milliseconds: 800);

final Map<String, Timer> _timers = {};
final Map<String, String> _lastSaved = {};

void _schedule(String key, Map<String, dynamic> Function() build) {
  _timers[key]?.cancel();
  _timers[key] = Timer(_saveDelay, () => _write(key, build));
}

Future<void> _write(String key, Map<String, dynamic> Function() build) async {
  try {
    final text = jsonEncode(build());
    if (_lastSaved[key] == text) return; // nothing changed, nothing to write
    _lastSaved[key] = text;
    await appStorage.write(key, text);
  } catch (_) {
    // Saving must never crash the app.
  }
}

/// Saves everything now (used when the app goes to the background).
Future<void> flushAppState() async {
  for (final timer in _timers.values) {
    timer.cancel();
  }
  _timers.clear();
  await _write(_usersKey, userStoreToJson);
  await _write(_dataKey, dataStoreToJson);
  await _write(_toolsKey, studyToolsToJson);
}

/// Saves whenever one of the three stores changes.
void startAutoSave() {
  userStore.addListener(() => _schedule(_usersKey, userStoreToJson));
  store.addListener(() => _schedule(_dataKey, dataStoreToJson));
  studyTools.addListener(() => _schedule(_toolsKey, studyToolsToJson));
}
