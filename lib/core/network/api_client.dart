import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';
import '../storage/secure_storage_service.dart';
import 'rate_limiter.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return ApiClient(secureStorage);
});

class ApiClient {
  final SecureStorageService _secureStorage;
  late final Dio _dio;

  ApiClient(this._secureStorage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.anilistGraphqlUrl,
        connectTimeout: ApiConstants.requestTimeout,
        receiveTimeout: ApiConstants.requestTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.addAll([
      RateLimitInterceptor(_dio),
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _secureStorage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) {
          // Wrap with clear error diagnostics
          handler.next(err);
        },
      ),
    ]);
  }

  /// Sends a GraphQL query or mutation to AniList.
  Future<Map<String, dynamic>> postGraphQL({
    required String query,
    Map<String, dynamic>? variables,
  }) async {
    try {
      final Map<String, dynamic> requestBody = {'query': query};
      if (variables != null && variables.isNotEmpty) {
        requestBody['variables'] = variables;
      }

      final response = await _dio.post(
        '',
        data: requestBody,
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('errors') && data['errors'] != null) {
          final errors = data['errors'] as List<dynamic>;
          final firstError = errors.isNotEmpty ? errors.first['message'] : 'Unknown GraphQL error';
          throw ApiException(
            firstError.toString(),
            statusCode: response.statusCode,
          );
        }
        return (data['data'] as Map<String, dynamic>?) ?? {};
      }
      throw ApiException(
        'Invalid response format received from AniList API',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final isNet = e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.response == null;
      if (e.response?.data != null && e.response?.data is Map) {
        final errorMsg = e.response?.data['errors']?[0]?['message'];
        if (errorMsg != null) {
          throw ApiException(
            errorMsg.toString(),
            statusCode: code,
            isNetworkError: isNet,
          );
        }
      }
      throw ApiException(
        e.message ?? 'Network error occurred while contacting AniList',
        statusCode: code,
        isNetworkError: isNet,
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(e.toString());
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  bool get isUnauthorized {
    if (statusCode == 401) return true;
    final lower = message.toLowerCase();
    return lower.contains('invalid token') || lower.contains('unauthorized');
  }

  @override
  String toString() => message;
}
