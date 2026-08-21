import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class LocalStore {
  bool get onboardingComplete;
  bool get adultConfirmed;
  String get goal;
  int get weeklyMinutes;
  String get readerText;
  String get writingDraft;
  bool get cloudSharingEnabled;
  List<Map<String, Object?>> readList(String key);
  Map<String, Object?> readMap(String key);
  Future<void> setProfile({
    required bool adultConfirmed,
    required String goal,
    required int weeklyMinutes,
  });
  Future<void> setReaderText(String value);
  Future<void> setWritingDraft(String value);
  Future<void> setCloudSharingEnabled(bool value);
  Future<void> writeList(String key, List<Map<String, Object?>> value);
  Future<void> writeMap(String key, Map<String, Object?> value);
  Future<void> clear();
}

class SharedPreferencesLocalStore implements LocalStore {
  SharedPreferencesLocalStore._(this._preferences);

  final SharedPreferences _preferences;

  static Future<SharedPreferencesLocalStore> create() async =>
      SharedPreferencesLocalStore._(await SharedPreferences.getInstance());

  @override
  bool get onboardingComplete =>
      _preferences.getBool('onboardingComplete') ?? false;
  @override
  bool get adultConfirmed => _preferences.getBool('adultConfirmed') ?? false;
  @override
  String get goal => _preferences.getString('goal') ?? 'everyday';
  @override
  int get weeklyMinutes => _preferences.getInt('weeklyMinutes') ?? 70;
  @override
  String get readerText => _preferences.getString('readerText') ?? '';
  @override
  String get writingDraft => _preferences.getString('writingDraft') ?? '';
  @override
  bool get cloudSharingEnabled =>
      _preferences.getBool('cloudSharingEnabled') ?? false;

  @override
  List<Map<String, Object?>> readList(String key) {
    final source = _preferences.getString(key);
    if (source == null) return [];
    try {
      return (jsonDecode(source) as List<Object?>)
          .map(
            (item) => (item! as Map<Object?, Object?>).cast<String, Object?>(),
          )
          .toList();
    } on Object {
      return [];
    }
  }

  @override
  Map<String, Object?> readMap(String key) {
    final source = _preferences.getString(key);
    if (source == null) return {};
    try {
      return (jsonDecode(source) as Map<Object?, Object?>)
          .cast<String, Object?>();
    } on Object {
      return {};
    }
  }

  @override
  Future<void> setProfile({
    required bool adultConfirmed,
    required String goal,
    required int weeklyMinutes,
  }) async {
    await _preferences.setBool('adultConfirmed', adultConfirmed);
    await _preferences.setString('goal', goal);
    await _preferences.setInt('weeklyMinutes', weeklyMinutes);
    await _preferences.setBool('onboardingComplete', true);
  }

  @override
  Future<void> setReaderText(String value) =>
      _preferences.setString('readerText', value);
  @override
  Future<void> setWritingDraft(String value) =>
      _preferences.setString('writingDraft', value);
  @override
  Future<void> setCloudSharingEnabled(bool value) =>
      _preferences.setBool('cloudSharingEnabled', value);
  @override
  Future<void> writeList(String key, List<Map<String, Object?>> value) =>
      _preferences.setString(key, jsonEncode(value));
  @override
  Future<void> writeMap(String key, Map<String, Object?> value) =>
      _preferences.setString(key, jsonEncode(value));
  @override
  Future<void> clear() => _preferences.clear();
}

class SecureSessionStore {
  const SecureSessionStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  Future<void> write({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: 'accessToken', value: accessToken);
    await _storage.write(key: 'refreshToken', value: refreshToken);
  }

  Future<String?> readAccessToken() => _storage.read(key: 'accessToken');
  Future<String?> readRefreshToken() => _storage.read(key: 'refreshToken');
  Future<void> clear() => _storage.deleteAll();
}

/// Safe fallback for restricted webviews/private browsing where browser
/// storage is unavailable. It keeps the current session usable without
/// pretending the data is durable across a reload.
class InMemoryLocalStore implements LocalStore {
  bool _onboardingComplete = false;
  bool _adultConfirmed = false;
  String _goal = 'everyday';
  int _weeklyMinutes = 70;
  String _readerText = '';
  String _writingDraft = '';
  bool _cloudSharingEnabled = false;
  final Map<String, String> _json = {};

  @override
  bool get onboardingComplete => _onboardingComplete;
  @override
  bool get adultConfirmed => _adultConfirmed;
  @override
  String get goal => _goal;
  @override
  int get weeklyMinutes => _weeklyMinutes;
  @override
  String get readerText => _readerText;
  @override
  String get writingDraft => _writingDraft;
  @override
  bool get cloudSharingEnabled => _cloudSharingEnabled;

  @override
  List<Map<String, Object?>> readList(String key) {
    final value = _json[key];
    if (value == null) return [];
    try {
      return (jsonDecode(value) as List<Object?>)
          .map(
            (item) => (item! as Map<Object?, Object?>).cast<String, Object?>(),
          )
          .toList();
    } on Object {
      return [];
    }
  }

  @override
  Map<String, Object?> readMap(String key) {
    final value = _json[key];
    if (value == null) return {};
    try {
      return (jsonDecode(value) as Map<Object?, Object?>)
          .cast<String, Object?>();
    } on Object {
      return {};
    }
  }

  @override
  Future<void> setProfile({
    required bool adultConfirmed,
    required String goal,
    required int weeklyMinutes,
  }) async {
    _adultConfirmed = adultConfirmed;
    _goal = goal;
    _weeklyMinutes = weeklyMinutes;
    _onboardingComplete = true;
  }

  @override
  Future<void> setReaderText(String value) async => _readerText = value;
  @override
  Future<void> setWritingDraft(String value) async => _writingDraft = value;
  @override
  Future<void> setCloudSharingEnabled(bool value) async =>
      _cloudSharingEnabled = value;
  @override
  Future<void> writeList(String key, List<Map<String, Object?>> value) async =>
      _json[key] = jsonEncode(value);
  @override
  Future<void> writeMap(String key, Map<String, Object?> value) async =>
      _json[key] = jsonEncode(value);
  @override
  Future<void> clear() async {
    _onboardingComplete = false;
    _adultConfirmed = false;
    _goal = 'everyday';
    _weeklyMinutes = 70;
    _readerText = '';
    _writingDraft = '';
    _cloudSharingEnabled = false;
    _json.clear();
  }
}
