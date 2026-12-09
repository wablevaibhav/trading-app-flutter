import 'package:shared_preferences/shared_preferences.dart';

/// Minimal persistence seam so controllers can be tested with [MemoryStore].
abstract class KeyValueStore {
  String? getString(String key);
  Future<void> setString(String key, String value);
}

class PrefsStore implements KeyValueStore {
  PrefsStore(this._prefs);
  final SharedPreferences _prefs;

  static Future<PrefsStore> create() async =>
      PrefsStore(await SharedPreferences.getInstance());

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) => _prefs.setString(key, value);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};

  @override
  String? getString(String key) => data[key];

  @override
  Future<void> setString(String key, String value) async => data[key] = value;
}
