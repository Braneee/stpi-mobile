import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HiveService {
  static const String sessionBoxName = 'screening_sessions_box';
  static const String resultBoxName = 'screening_results_box';
  static const String wargaBoxName = 'wargas_box';

  late final Box _sessionBox;
  late final Box _resultBox;
  late final Box _wargaBox;

  Future<void> initialize() async {
    await Hive.initFlutter();
    _sessionBox = await Hive.openBox(sessionBoxName);
    _resultBox = await Hive.openBox(resultBoxName);
    _wargaBox = await Hive.openBox(wargaBoxName);
  }

  // Session operations
  List<Map<String, dynamic>> getSessions() {
    return _sessionBox.values.map((val) => Map<String, dynamic>.from(val as Map)).toList();
  }

  Future<void> saveSession(String id, Map<String, dynamic> data) async {
    await _sessionBox.put(id, data);
  }

  Future<void> deleteSession(String id) async {
    await _sessionBox.delete(id);
  }

  Future<void> clearSessions() async {
    await _sessionBox.clear();
  }

  // Result operations
  List<Map<String, dynamic>> getResults() {
    return _resultBox.values.map((val) => Map<String, dynamic>.from(val as Map)).toList();
  }

  Future<void> saveResult(String id, Map<String, dynamic> data) async {
    await _resultBox.put(id, data);
  }

  Future<void> deleteResult(String id) async {
    await _resultBox.delete(id);
  }

  Future<void> clearResults() async {
    await _resultBox.clear();
  }

  // Warga operations
  List<Map<String, dynamic>> getWargas() {
    return _wargaBox.values.map((val) => Map<String, dynamic>.from(val as Map)).toList();
  }

  Future<void> saveWarga(String nik, Map<String, dynamic> data) async {
    await _wargaBox.put(nik, data);
  }

  Future<void> deleteWarga(String nik) async {
    await _wargaBox.delete(nik);
  }

  Future<void> clearWargas() async {
    await _wargaBox.clear();
  }
}

final hiveServiceProvider = Provider<HiveService>((ref) {
  return HiveService();
});
