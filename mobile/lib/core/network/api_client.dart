// API client for network requests.
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';
import '../config/app_config.dart';


class ApiClient {
  late final Dio _dio;
  final FlutterSecureStorage _storage;
  final Logger _logger = Logger();
  
  ApiClient(this._storage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    
    // Add interceptors
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onResponse: _onResponse,
        onError: _onError,
      ),
    );
  }
  
  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Add access token to headers
    final token = await _storage.read(key: AppConfig.accessTokenKey);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    
    _logger.d('REQUEST[${options.method}] => PATH: ${options.path}');
    handler.next(options);
  }
  
  void _onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) {
    _logger.d(
      'RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}',
    );
    handler.next(response);
  }
  
  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    _logger.e(
      'ERROR[${error.response?.statusCode}] => PATH: ${error.requestOptions.path}',
    );
    
    // Handle 401 Unauthorized - try to refresh token
    if (error.response?.statusCode == 401) {
      try {
        await _refreshToken();
        
        // Retry the original request
        final options = error.requestOptions;
        final token = await _storage.read(key: AppConfig.accessTokenKey);
        options.headers['Authorization'] = 'Bearer $token';
        
        final response = await _dio.fetch(options);
        return handler.resolve(response);
      } catch (e) {
        // Refresh failed, clear tokens and redirect to login
        await _storage.deleteAll();
        handler.next(error);
      }
    } else {
      handler.next(error);
    }
  }

  String _readableError(DioException error) {
    final data = error.response?.data;

    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is List) {
        final messages = detail
            .map((item) {
              if (item is Map<String, dynamic>) {
                return item['msg']?.toString();
              }
              return item?.toString();
            })
            .whereType<String>()
            .where((item) => item.trim().isNotEmpty)
            .toList();
        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }

      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }

    if (error.response?.statusCode == 422) {
      return 'Girilen bilgiler gecersiz. Lutfen formu kontrol edin.';
    }

    if (error.response?.statusCode == 500) {
      return 'Sunucuda bir hata olustu. Lutfen tekrar deneyin.';
    }

    return error.message ?? 'Beklenmeyen bir ag hatasi olustu.';
  }

  Exception _asException(DioException error) {
    return Exception(_readableError(error));
  }
  
  Future<void> _refreshToken() async {
    final refreshToken = await _storage.read(key: AppConfig.refreshTokenKey);
    if (refreshToken == null) {
      throw Exception('No refresh token available');
    }
    
    final response = await _dio.post(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
    );
    
    final accessToken = response.data['access_token'];
    final newRefreshToken = response.data['refresh_token'];
    
    await _storage.write(key: AppConfig.accessTokenKey, value: accessToken);
    await _storage.write(key: AppConfig.refreshTokenKey, value: newRefreshToken);
  }
  
  // HTTP Methods
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (error) {
      throw _asException(error);
    }
  }
  
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (error) {
      throw _asException(error);
    }
  }
  
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (error) {
      throw _asException(error);
    }
  }
  
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (error) {
      throw _asException(error);
    }
  }
}
