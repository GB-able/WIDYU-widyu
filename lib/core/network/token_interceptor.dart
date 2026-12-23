import 'dart:async';

import 'package:dio/dio.dart';
import 'package:widyu/core/log/log.dart';
import 'package:widyu/core/model/token/token_pair.dart';
import 'package:widyu/core/network/api_client.dart';
import 'package:widyu/core/network/token_manager.dart';

class TokenInterceptor extends Interceptor {
  final TokenManager _tokenManager;

  late final Dio _dio;
  Future<String>? _reissuing;

  TokenInterceptor({required TokenManager tokenManager})
      : _tokenManager = tokenManager {
    _dio = Dio(BaseOptions(
      baseUrl: '${ApiClient.baseUrl}${ApiClient.apiPrefix}',
      headers: {'Content-Type': 'application/json'},
    ));
  }

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final tokenType = options.extra['tokenType'] as TokenType;
    String? token;

    switch (tokenType) {
      case TokenType.none:
        break;
      case TokenType.access:
        token = await _tokenManager.accessToken;
        break;
      case TokenType.temporary:
        token = await _tokenManager.tempToken;
        break;
    }

    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  /// ApiClient 는 모든 상태 코드를 정상 응답으로 받으므로(validateStatus) 401 도 여기로 온다(#186).
  @override
  void onResponse(
      Response<dynamic> response, ResponseInterceptorHandler handler) async {
    final options = response.requestOptions;
    final tokenType = options.extra['tokenType'] as TokenType?;
    if (response.statusCode != 401 || tokenType != TokenType.access) {
      return handler.next(response);
    }

    final String newAccessToken;
    try {
      newAccessToken = await (_reissuing ??=
          _reissueOrLogout().whenComplete(() => _reissuing = null));
    } catch (_) {
      return handler.next(response);
    }

    try {
      options.headers['Authorization'] = 'Bearer $newAccessToken';
      handler.next(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.reject(retryError);
    }
  }

  Future<String> _reissueOrLogout() async {
    final refreshToken = await _tokenManager.refreshToken;
    try {
      final token = await _reissue(refreshToken);
      WiduLog.network.i('토큰 재발급 성공');
      return token;
    } catch (e, stack) {
      final rejected = e is _NoRefreshToken ||
          (e is DioException && e.response?.statusCode == 401);
      if (rejected) {
        // 앱과 백그라운드 서비스는 isolate 가 달라 재발급이 겹칠 수 있다. 다른 쪽이 먼저 바꿨으면 그 토큰을 쓴다.
        final storedRefresh = await _tokenManager.refreshToken;
        final storedAccess = await _tokenManager.accessToken;
        if (storedRefresh != null &&
            storedRefresh != refreshToken &&
            storedAccess != null) {
          return storedAccess;
        }
        WiduLog.network.w('리프레시 토큰 거절로 토큰 삭제', error: e, stackTrace: stack);
        await _tokenManager.removeAll();
      } else {
        WiduLog.network.w('토큰 재발급 실패, 토큰 유지', error: e, stackTrace: stack);
      }
      rethrow;
    }
  }

  Future<String> _reissue(String? refreshToken) async {
    if (refreshToken == null) {
      throw _NoRefreshToken();
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/v1/auth/reissue',
      data: {'refreshToken': refreshToken},
    );

    if (response.statusCode != 200) {
      throw Exception('Token refresh failed: ${response.statusCode}');
    }

    final tokens =
        TokenPair.fromJson(response.data!['data'] as Map<String, dynamic>);
    await _tokenManager.setToken(tokens.accessToken, tokens.refreshToken);

    return tokens.accessToken;
  }
}

class _NoRefreshToken implements Exception {}
