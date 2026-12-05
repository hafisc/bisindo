import 'package:dio/dio.dart';

import '../../../../core/config/api_config.dart';
import '../landmark_payload.dart';
import '../models/detected_hand.dart';
import '../models/prediction_result.dart';

/// Client HTTP ke server prediksi BISINDO.
///
/// Alamat server diambil dari [ApiConfig]. Pesan galat ditulis untuk
/// pengguna biasa, tanpa alamat server atau istilah teknis.
class PredictionApiClient {
  PredictionApiClient({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrlOverride = baseUrl {
    // Server online diakses lewat jaringan seluler, jadi diberi waktu lebih
    // longgar daripada server di laptop.
    _dio.options.connectTimeout ??= const Duration(seconds: 8);
    _dio.options.receiveTimeout ??= const Duration(seconds: 8);
  }

  final Dio _dio;
  final String? _baseUrlOverride;

  String get baseUrl => _baseUrlOverride ?? ApiConfig.baseUrl;

  /// Pastikan server hidup dan modelnya termuat.
  ///
  /// Melempar [PredictionException] dengan pesan yang bisa ditampilkan ke
  /// pengguna bila server tidak bisa dihubungi.
  Future<void> checkHealth() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$baseUrl/api/status',
        options: Options(receiveTimeout: const Duration(seconds: 8)),
      );

      final data = response.data ?? const <String, dynamic>{};
      if (data['model_loaded'] != true) {
        throw const PredictionException(
          'Layanan penerjemah sedang disiapkan. Coba lagi sebentar lagi.',
        );
      }
    } on DioException catch (error) {
      throw PredictionException(_messageFor(error));
    }
  }

  /// Kirim landmark dan kembalikan huruf hasil prediksi.
  Future<PredictionResult> predict({
    required List<DetectedHand> hands,
    String? userId,
  }) async {
    final landmarks = buildLandmarkPayload(hands);
    if (landmarks.isEmpty) {
      throw const PredictionException('Tangan belum terdeteksi.');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$baseUrl/api/predict',
        data: {
          'landmarks': landmarks,
          if (userId != null && userId.isNotEmpty) 'user_id': userId,
        },
        options: Options(
          contentType: Headers.jsonContentType,
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );

      final data = response.data;
      if (data == null || (data['prediction'] as String?) == null) {
        throw const PredictionException('Server mengirim jawaban yang tidak dikenali.');
      }

      return PredictionResult.fromJson(data);
    } on DioException catch (error) {
      throw PredictionException(
        _messageFor(error),
        statusCode: error.response?.statusCode,
      );
    }
  }

  String _messageFor(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi lambat. Periksa internet kamu lalu coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak ada koneksi internet. Periksa jaringan kamu lalu coba lagi.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final body = error.response?.data;
        if (body is Map && body['error'] is String) {
          return body['error'] as String;
        }
        if (status != null && status >= 500) {
          return 'Layanan penerjemah sedang bermasalah. Coba lagi nanti.';
        }
        return 'Layanan penerjemah sedang tidak tersedia. Coba lagi nanti.';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      case DioExceptionType.badCertificate:
        return 'Koneksi ke layanan penerjemah tidak aman. Coba jaringan lain.';
      case DioExceptionType.transformTimeout:
        return 'Koneksi lambat. Coba lagi.';
      case DioExceptionType.unknown:
        return 'Gagal terhubung ke layanan penerjemah. Coba lagi.';
    }
  }
}
