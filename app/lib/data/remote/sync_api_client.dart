import 'package:dio/dio.dart';

import 'sync_dtos.dart';

class SyncApiClient {
  SyncApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 15),
                sendTimeout: const Duration(seconds: 15),
              ),
            );

  final Dio _dio;

  Future<bool> checkHealth(String baseUrl) async {
    final resp = await _dio.get<Map<String, dynamic>>('$baseUrl/health');
    return resp.statusCode == 200 && resp.data?['status'] == 'ok';
  }

  Future<SyncPushResponseDto> push({
    required String baseUrl,
    required List<CycleDto> cycles,
    required List<ExpenseDto> expenses,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '$baseUrl/sync/push',
      data: {
        'cycles': cycles.map((c) => c.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
      },
    );
    return SyncPushResponseDto.fromJson(resp.data!);
  }

  Future<SyncPullResponseDto> pull({
    required String baseUrl,
    DateTime? since,
  }) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '$baseUrl/sync/pull',
      queryParameters: since != null
          ? {'since': since.toUtc().toIso8601String()}
          : null,
    );
    return SyncPullResponseDto.fromJson(resp.data!);
  }
}
