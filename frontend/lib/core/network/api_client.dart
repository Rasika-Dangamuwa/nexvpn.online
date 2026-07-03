import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../constants/api_endpoints.dart';
import '../storage/secure_storage.dart';
import '_doh_adapter_stub.dart' if (dart.library.io) '_doh_adapter_io.dart';

class ApiClient {
  ApiClient._();
  static final Dio _dio = _createDio();

  static Dio get instance => _dio;

  static Dio _createDio() {
    final dio = Dio(BaseOptions(
      baseUrl: ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ));

    dio.interceptors.add(_AuthInterceptor(dio));
    dio.interceptors.add(_DohFallbackInterceptor());
    return dio;
  }
}

class _AuthInterceptor extends Interceptor {
  final Dio _dio;
  _AuthInterceptor(this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken != null) {
        try {
          final response = await _dio.post(
            ApiEndpoints.refresh,
            data: {'refresh_token': refreshToken},
          );
          final newAccess = response.data['data']['access_token'] as String;
          final newRefresh = response.data['data']['refresh_token'] as String;
          await SecureStorage.setAccessToken(newAccess);
          await SecureStorage.setRefreshToken(newRefresh);

          // Retry original request
          err.requestOptions.headers['Authorization'] = 'Bearer $newAccess';
          final retried = await _dio.fetch(err.requestOptions);
          return handler.resolve(retried);
        } catch (_) {
          await SecureStorage.clear();
        }
      }
    }
    handler.next(err);
  }
}

class _DohFallbackInterceptor extends Interceptor {
  static const _hostname = 'nexvpn.online';
  static String? _cachedIp;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // Only attempt fallback on connection-level failures (no server response)
    final isNetworkError = err.response == null &&
        (err.type == DioExceptionType.connectionError ||
            err.type == DioExceptionType.unknown);

    if (!isNetworkError ||
        kIsWeb ||
        err.requestOptions.extra['_doh_retried'] == true) {
      return handler.next(err);
    }

    try {
      final ip = _cachedIp ?? await _resolveViaDoH();
      if (ip == null) return handler.next(err);
      _cachedIp = ip;

      final opts = err.requestOptions;
      final token = await SecureStorage.getAccessToken();

      final fallbackDio = Dio(BaseOptions(
        baseUrl: 'https://$ip',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ));

      final adapter = createIpFallbackAdapter(ip);
      if (adapter != null) fallbackDio.httpClientAdapter = adapter;

      final uri = opts.uri;
      final path = uri.path + (uri.query.isNotEmpty ? '?${uri.query}' : '');

      final response = await fallbackDio.request(
        path,
        data: opts.data,
        options: Options(
          method: opts.method,
          headers: {
            ...opts.headers,
            'Host': _hostname,
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          extra: {...opts.extra, '_doh_retried': true},
        ),
      );
      handler.resolve(response);
    } catch (_) {
      handler.next(err);
    }
  }

  static Future<String?> _resolveViaDoH() async {
    try {
      final doh = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ));
      final res = await doh.get(
        'https://1.1.1.1/dns-query',
        queryParameters: {'name': _hostname, 'type': 'A'},
        options: Options(headers: {'Accept': 'application/dns-json'}),
      );
      final answers = res.data['Answer'] as List?;
      if (answers == null) return null;
      for (final a in answers) {
        if ((a as Map)['type'] == 1) return a['data'] as String;
      }
    } catch (_) {}
    return null;
  }
}
