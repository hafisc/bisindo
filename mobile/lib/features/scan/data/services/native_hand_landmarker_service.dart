import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/detected_hand.dart';

export '../models/detected_hand.dart';

class NativeHandLandmarkerService {
  static const MethodChannel _channel =
      MethodChannel('com.bisindo.mediapipe/hand_landmark');

  final _handsController = StreamController<List<DetectedHand>>.broadcast();
  final _errorsController = StreamController<String>.broadcast();

  Stream<List<DetectedHand>> get handsStream => _handsController.stream;
  Stream<String> get errorsStream => _errorsController.stream;

  bool _isProcessing = false;
  bool _isDisposed = false;

  NativeHandLandmarkerService() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  /// Pastikan MediaPipe di sisi native siap dipakai. Mengembalikan `null`
  /// bila tersedia, atau pesan galat bila gagal diinisialisasi.
  Future<String?> ensureAvailable() async {
    if (_isDisposed) return null;
    try {
      final result = await _channel.invokeMethod<dynamic>('ensureAvailable');
      if (result is Map) {
        final available = result['available'] == true;
        if (available) return null;
        final error = (result['error'] as String?)?.trim();
        return (error != null && error.isNotEmpty)
            ? error
            : 'Deteksi tangan tidak tersedia di perangkat ini.';
      }
      return null;
    } on MissingPluginException {
      return 'Deteksi tangan tidak didukung di platform ini.';
    } catch (e) {
      debugPrint('[NativeHandLandmarker] ensureAvailable error: $e');
      return 'Gagal menyiapkan deteksi tangan.';
    }
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (_isDisposed) return;

    if (call.method == 'onHandLandmarks') {
      try {
        final raw = call.arguments as List<dynamic>? ?? [];
        final hands = raw
            .map((h) => DetectedHand.fromMap(h as Map<dynamic, dynamic>))
            .toList();
        if (!_handsController.isClosed) _handsController.add(hands);
      } catch (e) {
        debugPrint('[NativeHandLandmarker] Parse error: $e');
      }
    } else if (call.method == 'onLandmarkError') {
      final message = call.arguments?.toString().trim();
      if (message != null && message.isNotEmpty && !_errorsController.isClosed) {
        _errorsController.add(message);
      }
    }
  }

  Future<void> processCameraImage(
    CameraImage image, {
    int sensorOrientation = 0,
  }) async {
    if (_isDisposed || _isProcessing) return;
    _isProcessing = true;

    try {
      if (image.format.group == ImageFormatGroup.jpeg && image.planes.isNotEmpty) {
        await _channel.invokeMethod('processJpegFrame', {
          'bytes': image.planes[0].bytes,
          'rotation': sensorOrientation,
        });
      } else if (image.planes.length >= 3) {
        await _channel.invokeMethod('processYuvFrame', {
          'y': image.planes[0].bytes,
          'u': image.planes[1].bytes,
          'v': image.planes[2].bytes,
          'width': image.width,
          'height': image.height,
          'yRowStride': image.planes[0].bytesPerRow,
          'uvRowStride': image.planes[1].bytesPerRow,
          'uRowStride': image.planes[1].bytesPerRow,
          'vRowStride': image.planes[2].bytesPerRow,
          'uvPixelStride': image.planes[1].bytesPerPixel ?? 1,
          'uPixelStride': image.planes[1].bytesPerPixel ?? 1,
          'vPixelStride': image.planes[2].bytesPerPixel ?? 1,
          'rotation': sensorOrientation,
        });
      }
    } catch (e) {
      debugPrint('[NativeHandLandmarker] Send frame error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _channel.setMethodCallHandler(null);
    try {
      await _channel.invokeMethod('close');
    } catch (_) {}
    await _handsController.close();
    await _errorsController.close();
  }
}
