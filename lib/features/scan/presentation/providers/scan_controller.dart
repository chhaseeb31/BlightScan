import 'dart:async';

import '../../../../core/exceptions/app_exceptions.dart';

import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/services/image_quality_classifier.dart';
import '../../../../core/services/image_quality_config.dart';
import '../../../../core/repositories/plant_disease_repository.dart';
import '../../../../core/services/scan_history_service.dart';
import '../../../../core/services/v4_model_contract.dart';
import '../../../../core/services/v4_scan_service.dart';
import '../../domain/models/scan_result.dart';

enum ScanUIState { idle, preview, analyzing, qualityCheck }

class ScanController extends ChangeNotifier with WidgetsBindingObserver {
  final ScanHistoryService historyService;

  ScanController({required this.historyService}) {
    WidgetsBinding.instance.addObserver(this);
  }

  CameraController? _cameraController;
  bool _isInitialized = false;
  XFile? _capturedImage;
  Uint8List? _checkedBytes;
  ScanUIState _currentState = ScanUIState.idle;
  String? _initError;

  final ImageQualityClassifier _qualityClassifier = ImageQualityClassifier(
    config: ImageQualityConfig.plantAnalysis,
    checkLowInformation: useExperimentalV4,
  );

  ImageQualityClassification? _qualityClassification;
  bool _isBusy = false;

  String _statusMessage = 'Preparing image...';
  String _statusSubtitle = 'Running the model on your device';
  FlashMode _flashMode = FlashMode.off;

  bool _disposed = false;
  bool _isInitializing = false;
  bool _analysisInProgress = false;
  bool _pickingImage = false;
  bool _foreground = true;
  int _cameraGeneration = 0;
  Future<void> _cameraRelease = Future.value();
  int _operationId = 0;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _isActive(int operationId) => !_disposed && operationId == _operationId;

  // Getters
  CameraController? get cameraController => _cameraController;
  bool get isInitialized => _isInitialized;
  XFile? get capturedImage => _capturedImage;
  ScanUIState get currentState => _currentState;
  String? get initError => _initError;
  ImageQualityClassification? get qualityClassification =>
      _qualityClassification;
  bool get isBusy => _isBusy;
  String get statusMessage => _statusMessage;
  String get statusSubtitle => _statusSubtitle;
  FlashMode get flashMode => _flashMode;

  Future<void> openScanner() async {
    if (!kIsWeb && Platform.isAndroid) {
      final operation = _operationId;
      _isBusy = true;
      try {
        final lost = await ImagePicker().retrieveLostData();
        final files = lost.files;
        if (!_isActive(operation)) return;
        if (files != null && files.isNotEmpty) {
          _capturedImage = files.first;
          _currentState = ScanUIState.qualityCheck;
          _notify();
          await _classifyImageQuality(files.first.path, operation);
          return;
        }
      } catch (_) {
        // The gallery remains available when Android has no recoverable file.
      } finally {
        _isBusy = false;
        _notify();
      }
    }
    await initializeCamera();
  }

  bool get _canOpenCamera =>
      !_disposed &&
      _foreground &&
      !_pickingImage &&
      _currentState == ScanUIState.idle;

  Future<void> initializeCamera() async {
    if (!_canOpenCamera || _isInitialized || _isInitializing) return;
    _isInitializing = true;
    final generation = _cameraGeneration;
    CameraController? candidate;
    bool current() => _canOpenCamera && generation == _cameraGeneration;
    try {
      await _cameraRelease;
      if (!current()) return;
      final cameras = await availableCameras();
      if (!current()) return;
      if (cameras.isEmpty) {
        _initError = 'No cameras available on this device';
        _notify();
        return;
      }
      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      candidate = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await candidate.initialize();
      if (!current()) return;
      _cameraController = candidate;
      candidate = null; // Ownership transferred to the screen.
      _flashMode = FlashMode.off;
      _isInitialized = true;
      _initError = null;
      _notify();
    } catch (_) {
      if (current()) {
        _initError = 'Camera permission denied or camera unavailable';
        _isInitialized = false;
        _notify();
      }
    } finally {
      if (candidate != null) await _releaseCamera(candidate);
      _isInitializing = false;
      // A resume may have happened while the old initialization was pending.
      if (generation != _cameraGeneration && _canOpenCamera) {
        unawaited(initializeCamera());
      }
    }
  }

  Future<void> _releaseCamera(CameraController controller) async {
    try {
      await controller.dispose();
    } catch (_) {
      if (kDebugMode) debugPrint('Camera release failed');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _foreground = false;
        // The native gallery temporarily backgrounds this screen. Its result
        // still belongs to the current operation when the picker returns.
        if (!_pickingImage) {
          _operationId++;
          if (_currentState == ScanUIState.analyzing) {
            _currentState = ScanUIState.preview;
          }
          if (_currentState == ScanUIState.qualityCheck) {
            _currentState = ScanUIState.idle;
            _capturedImage = null;
            _checkedBytes = null;
          }
        }
        _disposeCameraForLifecycle();
        break;
      case AppLifecycleState.resumed:
        _foreground = true;
        unawaited(initializeCamera());
        break;
      case AppLifecycleState.detached:
        _foreground = false;
        _operationId++;
        _disposeCameraForLifecycle();
        break;
    }
  }

  void _disposeCameraForLifecycle() {
    _cameraGeneration++;
    final controller = _cameraController;
    _cameraController = null;
    _isInitialized = false;
    _flashMode = FlashMode.off;
    if (controller != null) {
      _cameraRelease = _cameraRelease.then((_) => _releaseCamera(controller));
    }
    _notify();
  }

  Future<void> toggleFlash() async {
    final controller = _cameraController;
    if (_disposed || controller == null || !_isInitialized) return;
    try {
      final newMode = _flashMode == FlashMode.off
          ? FlashMode.torch
          : FlashMode.off;
      await controller.setFlashMode(newMode);
      if (_disposed || controller != _cameraController) return;
      _flashMode = newMode;
      await HapticFeedback.lightImpact();
      _notify();
    } catch (e) {
      if (kDebugMode) debugPrint('Flash failed: ${e.runtimeType}');
    }
  }

  Future<void> takePicture() async {
    final controller = _cameraController;
    if (_disposed || _isBusy || controller == null || !_isInitialized) return;
    final operationId = ++_operationId;
    try {
      _isBusy = true;
      _notify();
      await HapticFeedback.mediumImpact();

      final image = await controller.takePicture();
      if (!_isActive(operationId)) return;
      _capturedImage = image;
      _currentState = ScanUIState.qualityCheck;
      _notify();

      await _classifyImageQuality(image.path, operationId);
    } catch (e) {
      if (!_isActive(operationId)) return;
      if (kDebugMode) debugPrint('Capture failed: ${e.runtimeType}');
      _isBusy = false;
      _notify();
      rethrow;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  Future<void> pickFromGallery() async {
    if (_disposed || _isBusy) return;
    final operationId = ++_operationId;
    _isBusy = true;
    _pickingImage = true;
    _notify();
    try {
      await HapticFeedback.lightImpact();
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );
      if (pickedFile == null || !_isActive(operationId)) return;

      _capturedImage = XFile(pickedFile.path);
      _currentState = ScanUIState.qualityCheck;
      _notify();

      await _classifyImageQuality(pickedFile.path, operationId);
    } finally {
      _pickingImage = false;
      _isBusy = false;
      if (!_disposed && _currentState == ScanUIState.idle) {
        unawaited(initializeCamera());
      }
      _notify();
    }
  }

  void retake() {
    if (_disposed || _isBusy) return;
    _operationId++;
    _analysisInProgress = false;
    _capturedImage = null;
    _checkedBytes = null;
    _qualityClassification = null;
    _currentState = ScanUIState.idle;
    _statusMessage = 'Preparing image...';
    _statusSubtitle = 'Running the model on your device';
    if (!_isInitialized) unawaited(initializeCamera());
    _notify();
  }

  Future<void> _classifyImageQuality(String imagePath, int operationId) async {
    _checkedBytes = null;
    try {
      late final ImageQualityClassification quality;
      if (kIsWeb) {
        quality = const ImageQualityClassification(
          level: ImageQualityLevel.poor,
          metrics: [],
          suggestions: ['Web does not support quality analysis.'],
          processingTime: Duration.zero,
          isAcceptable: false,
        );
      } else {
        final bytes = await _readPhoto(imagePath);
        quality = await _qualityClassifier.classify(
          bytes,
          fileName: imagePath.split('/').last,
        );
        if (_isActive(operationId) && quality.isAcceptable) {
          _checkedBytes = bytes;
        }
      }
      if (!_isActive(operationId)) return;
      _qualityClassification = quality;
      _currentState = ScanUIState.preview;
      _notify();
    } catch (e) {
      if (!_isActive(operationId)) return;
      _currentState = ScanUIState.preview;
      _qualityClassification = ImageQualityClassification(
        level: ImageQualityLevel.poor,
        metrics: [],
        suggestions: [
          e is FormatException ? e.message : 'Error analyzing image.',
        ],
        processingTime: Duration.zero,
        isAcceptable: false,
        error: e.runtimeType.toString(),
      );
      _notify();
    }
  }

  Future<ScanResult?> startAnalysis() async {
    if (_disposed ||
        _isBusy ||
        _analysisInProgress ||
        _capturedImage == null ||
        _checkedBytes == null ||
        _qualityClassification?.isAcceptable != true) {
      return null;
    }
    final operationId = ++_operationId;
    _analysisInProgress = true;
    _isBusy = true;

    _currentState = ScanUIState.analyzing;

    final photo = _capturedImage!;
    final owner = historyService.authSession.currentUser?.uid;
    final quality = _qualityClassification!;
    _statusMessage = 'Analyzing leaf photo';
    _statusSubtitle = 'Running the model on your device';
    _notify();
    try {
      final bytes = _checkedBytes!;
      if (!_isActive(operationId)) return null;
      final analysis = await PlantDiseaseRepository().analyzeImage(
        bytes,
        acceptedQuality: quality,
      );

      if (!_isActive(operationId)) return null;
      final gate = analysis.retakeDecision;
      if (gate != null) {
        _checkedBytes = null;
        _qualityClassification = ImageQualityClassification(
          level: ImageQualityLevel.poor,
          metrics: quality.metrics,
          suggestions: [
            gate == TomatoGateDecision.retake ? v4GateRetake : v4GateUncertain,
          ],
          processingTime: quality.processingTime,
          isAcceptable: false,
        );
        _currentState = ScanUIState.preview;
        return null;
      }

      if (!analysis.success ||
          analysis.prediction == null ||
          analysis.details == null) {
        throw MLException(message: analysis.errorMessage ?? 'Analysis failed.');
      }

      final prediction = analysis.prediction!;
      final details = analysis.details!;
      final label = prediction.diseaseType;
      final isHealthy = label == 'Healthy';
      final needsReview =
          label == 'Uncertain Result' ||
          (!useExperimentalV4 && !isHealthy && label != 'Late Blight');

      final result = ScanResult(
        imagePath: photo.path,
        diseaseName: isHealthy
            ? 'Healthy pattern'
            : needsReview
            ? label
            : 'Possible $label',
        cropName: 'Tomato',
        confidenceScore: prediction.confidence,
        modelScores: {
          for (final p in prediction.allPredictions) p.label: p.confidence,
        },
        photoQuality: {
          for (final metric in quality.metrics)
            if (metric.name == 'brightness' && metric.value != null)
              'brightness': metric.value!,
        },
        severity: 'not assessed',
        modelVersion: useExperimentalV4 ? 'V4' : null,
        status: needsReview ? 'review' : (isHealthy ? 'healthy' : 'diseased'),
        description: details.description,
      );

      if (owner != historyService.authSession.currentUser?.uid) {
        throw StateError('Account changed during scan');
      }
      if (useExperimentalV4 && needsReview) return result;
      _statusMessage = 'Saving scan';
      _statusSubtitle = 'Storing this result on your device';
      _notify();
      final record = await historyService
          .saveScan(result, treatmentPlan: details.treatment, photoBytes: bytes)
          .catchError((Object e, StackTrace _) {
            if (kDebugMode) debugPrint('History save failed: ${e.runtimeType}');
            throw RepositoryException(
              message: 'Analysis finished, but the result could not be saved to History. Check available storage and retry.',
            );
          });
      if (!_isActive(operationId) ||
          owner != historyService.authSession.currentUser?.uid) {
        // A completed record stays in History. Do not navigate or rerun it.
        if (!_disposed) {
          _capturedImage = null;
          _checkedBytes = null;
          _qualityClassification = null;
          _currentState = ScanUIState.idle;
          unawaited(initializeCamera());
        }
        return null;
      }
      // Use the persistent copy, not the camera/picker cache path.
      return result.copyWith(imagePath: record.imagePath);
    } catch (e) {
      if (!_isActive(operationId)) return null;
      _currentState = ScanUIState.preview;
      _notify();
      rethrow;
    } finally {
      _analysisInProgress = false;
      _isBusy = false;
      _notify();
    }
  }

  Future<Uint8List> _readPhoto(String path) async {
    final file = File(path);
    if (await file.length() > 16 * 1024 * 1024) {
      throw const FormatException('Select a photo smaller than 16 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > 16 * 1024 * 1024) {
      throw const FormatException('Select a photo smaller than 16 MB.');
    }
    return bytes;
  }

  @override
  void dispose() {
    _disposed = true;
    _operationId++;
    WidgetsBinding.instance.removeObserver(this);

    _disposeCameraForLifecycle();

    _capturedImage = null;
    _checkedBytes = null;
    _qualityClassification = null;

    _isInitialized = false;
    _isBusy = false;

    super.dispose();
  }
}
