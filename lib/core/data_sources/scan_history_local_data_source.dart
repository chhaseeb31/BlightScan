import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/history/domain/models/scan_history_record.dart';

class ScanHistoryLocalDataSource {
  static const String _baseKey = 'scan_history';

  Future<void> _pending = Future.value();

  Future<T> _write<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  String _userKey(String userId) => '$_baseKey.$userId';

  Future<List<ScanHistoryRecord>> getScans(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey(userId));
    if (raw == null || raw.isEmpty) return [];

    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ScanHistoryRecord.fromLocalJson)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveScan(String userId, ScanHistoryRecord record) =>
      _write(() async {
        final scans = await getScans(userId);
        scans.removeWhere((e) => e.id == record.id);
        scans.insert(0, record);
        await _store(userId, scans);
      });

  Future<List<ScanHistoryRecord>> mergeRemote(
    String userId,
    List<ScanHistoryRecord> remote,
  ) => _write(() async {
    final local = {for (final row in await getScans(userId)) row.id: row};
    for (final row in remote) {
      final cached = local[row.id];
      if (cached == null) {
        local[row.id] = row;
      } else if (cached.synced) {
        local[row.id] = ScanHistoryRecord.fromLocalJson({
          ...row.toLocalJson(),
          'imagePath': cached.imagePath,
          'modelScores': cached.modelScores.isNotEmpty
              ? cached.modelScores
              : row.modelScores,
          'photoQuality': cached.photoQuality.isNotEmpty
              ? cached.photoQuality
              : row.photoQuality,
          if (cached.modelScores.isNotEmpty) ...{
            'diseaseName': cached.diseaseName,
            'confidenceScore': cached.confidenceScore,
            'status': cached.status,
            'description': cached.description,
          },
          'createdAt': cached.createdAt.toUtc().toIso8601String(),
          'modelVersion': cached.modelVersion.isEmpty
              ? row.modelVersion
              : cached.modelVersion,
        });
      }
    }
    final merged = local.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _store(userId, merged);
    return merged;
  });

  Future<void> _store(String userId, List<ScanHistoryRecord> scans) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = scans.map((e) => e.toLocalJson()).toList();
    if (!await prefs.setString(_userKey(userId), jsonEncode(payload))) {
      throw StateError('Could not save history');
    }
  }

  Future<void> deleteScan(String userId, String scanId) => _write(() async {
    final scans = await getScans(userId);
    scans.removeWhere((e) => e.id == scanId);
    await _store(userId, scans);
  });
}
