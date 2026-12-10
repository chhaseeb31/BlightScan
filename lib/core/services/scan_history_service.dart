import '../config/app_config.dart';

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'cloudinary_service.dart';

import 'package:flutter/foundation.dart';

import '../../features/history/domain/models/scan_history_record.dart';
import '../../features/scan/domain/models/scan_result.dart';
import '../repositories/scan_history_repository.dart';
import 'auth_session_service.dart';

/// Manage scan history state and coordinate between UI and Repository.
class ScanHistoryService extends ChangeNotifier {
  final AuthSessionService authSession;
  final ScanHistoryRepository repository;

  final CloudinaryService _cloudinary = CloudinaryService();
  final _syncing = <String>{};
  bool syncing(String id) => _syncing.contains(id);
  final List<ScanHistoryRecord> _scans = [];
  bool _isLoading = false;
  String? _lastLoadedUid;
  Future<void>? _loadFuture;

  ScanHistoryService({required this.authSession, required this.repository}) {
    authSession.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (_lastLoadedUid != _currentUid) clearInMemory();
  }

  @override
  void dispose() {
    authSession.removeListener(_onAuthChanged);
    super.dispose();
  }

  List<ScanHistoryRecord> get scans => List.unmodifiable(_scans);
  bool get isLoading => _isLoading;

  String get _currentUid => authSession.currentUser?.uid ?? 'guest';

  Future<void> loadScans() {
    final activeLoad = _loadFuture;
    if (activeLoad != null && _lastLoadedUid == _currentUid) return activeLoad;

    late final Future<void> task;
    task = _loadScans().whenComplete(() {
      if (identical(_loadFuture, task)) _loadFuture = null;
    });
    _loadFuture = task;
    return task;
  }

  Future<void> _loadScans() async {
    final uid = _currentUid;
    if (_lastLoadedUid != null && _lastLoadedUid != uid) {
      _scans.clear();
      notifyListeners();
    }
    _lastLoadedUid = uid;

    _setLoading(true);
    try {
      final pending = await repository.localDataSource.getScans(uid);
      if (uid != _currentUid) return;
      _scans
        ..clear()
        ..addAll(pending);
      notifyListeners();
      final records = await repository.getScans(
        userId: uid,
        token: await authSession.getValidIdToken(),
      );
      if (uid != _currentUid) return;
      _scans.clear();
      _scans.addAll(records);
      notifyListeners();
    } finally {
      if (uid == _currentUid) _setLoading(false);
    }
  }

  Future<ScanHistoryRecord> saveScan(
    ScanResult result, {
    List<String> treatmentPlan = const [],
    Uint8List? photoBytes,
  }) async {
    final now = DateTime.now();
    final uid = _currentUid;
    final directory = await getApplicationDocumentsDirectory();
    final imageDirectory = Directory('${directory.path}/scan_images/$uid');
    await imageDirectory.create(recursive: true);
    final sourceBytes =
        photoBytes ?? await File(result.imagePath).readAsBytes();
    final extension = sourceBytes.isNotEmpty && sourceBytes.first == 137
        ? 'png'
        : sourceBytes.isNotEmpty && sourceBytes.first == 82
        ? 'webp'
        : 'jpg';
    final savedImage = await File(
      '${imageDirectory.path}/scan_${now.microsecondsSinceEpoch}.$extension',
    ).writeAsBytes(sourceBytes, flush: true);
    final record = ScanHistoryRecord(
      modelVersion: result.isDemo
          ? ''
          : (result.modelVersion ?? AppConfig.mlModelName),
      isDemo: result.isDemo,
      synced: false,
      treatmentPlan: treatmentPlan,
      id: 'scan_${now.microsecondsSinceEpoch}',
      userId: uid,
      imagePath: savedImage.path,
      diseaseName: result.diseaseName,
      cropName: result.cropName,
      confidenceScore: result.confidenceScore,
      modelScores: result.modelScores,
      photoQuality: result.photoQuality,
      severity: result.severity,
      status: result.status,
      description: result.description,
      createdAt: now,
    );

    try {
      await repository.localDataSource.saveScan(uid, record);
    } catch (_) {
      if (await savedImage.exists()) await savedImage.delete();
      rethrow;
    }
    if (uid == _currentUid) {
      _scans.insert(0, record);
      notifyListeners();
    }

    return record;
  }

  Future<bool> uploadScan(ScanHistoryRecord record) async {
    if (record.userId != _currentUid ||
        record.userId == 'guest' ||
        record.isDemo ||
        !_syncing.add(record.id)) {
      return false;
    }
    notifyListeners();
    try {
      final updated = await _sync(record);
      if (record.userId != _currentUid) return false;
      final index = _scans.indexWhere((r) => r.id == record.id);
      if (index >= 0) _scans[index] = updated;
      return updated.synced;
    } finally {
      _syncing.remove(record.id);
      notifyListeners();
    }
  }

  Future<ScanHistoryRecord> _sync(ScanHistoryRecord record) async {
    // Samples stay on-device and never become production diagnoses in Firestore.
    if (record.isDemo) return record;
    final uid = record.userId;
    final token = await authSession.getValidIdToken();
    if (token == null || uid != _currentUid) {
      return record;
    }
    final url = record.imageUrl.isNotEmpty
        ? record.imageUrl
        : await _cloudinary.uploadImage(File(record.imagePath));
    if (url == null) {
      return record;
    }
    final uploaded = ScanHistoryRecord.fromLocalJson({
      ...record.toLocalJson(),
      'imageUrl': url,
    });
    await repository.localDataSource.saveScan(uid, uploaded);
    if (uid != _currentUid) return uploaded;
    final success = await repository.saveScan(
      userId: uid,
      record: uploaded,
      token: token,
    );
    return ScanHistoryRecord.fromLocalJson({
      ...uploaded.toLocalJson(),
      'synced': success,
    });
  }

  Future<void> deleteScan(String scanId) async {
    final uid = _currentUid;
    if (_syncing.contains(scanId)) throw StateError('Upload in progress');
    if (_scans.any(
      (r) => r.id == scanId && (r.isDemo || (!r.synced && r.imageUrl.isEmpty)),
    )) {
      await repository.localDataSource.deleteScan(uid, scanId);
      if (uid != _currentUid) return;
      _scans.removeWhere((r) => r.id == scanId);
      notifyListeners();
      return;
    }
    await repository.deleteScan(
      userId: uid,
      scanId: scanId,
      token: await authSession.getValidIdToken(),
    );
    if (uid != _currentUid) return;
    _scans.removeWhere((e) => e.id == scanId);
    notifyListeners();
  }

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    _isLoading = value;
    notifyListeners();
  }

  void clearInMemory() {
    _scans.clear();
    _lastLoadedUid = null;
    _isLoading = false;
    notifyListeners();
  }
}
