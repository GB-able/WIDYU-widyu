import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:widyu/core/log/log.dart';

void main() {
  test('DioException은 타입과 상태코드만 남기고 URI는 버린다', () {
    final options = RequestOptions(path: 'https://api.example.com/members/72');
    final error = DioException(
      requestOptions: options,
      response: Response(requestOptions: options, statusCode: 500),
      type: DioExceptionType.badResponse,
    );

    final text = Redacted(error).toString();

    expect(text, 'DioException(badResponse, 500)');
    expect(text, isNot(contains('example.com')));
  });

  test('PlatformException은 code만 남긴다', () {
    final error = PlatformException(code: 'X', message: '72');

    expect(Redacted(error).toString(), 'PlatformException(X)');
  });

  test('NoSuchMethodError는 첫 줄만 남겨 Receiver·인자 값을 버린다', () {
    final error = NoSuchMethodError.withInvocation(
      72,
      Invocation.method(#foo, [72]),
    );

    final text = Redacted(error).toString();

    expect(text, isNot(contains('\n')));
    expect(text, isNot(contains('Receiver')));
    expect(text, isNot(contains('72')));
  });

  test('FormatException은 입력 원문 없이 타입만 남긴다', () {
    const error = FormatException('010-1234-5678');

    expect(Redacted(error).toString(), 'FormatException');
  });

  test('다시 감싼 Exception은 원문 없이 타입만 남긴다', () {
    final text = Redacted(Exception('x: secret')).toString();

    expect(text, isNot(contains('secret')));
    expect(text, Exception('x: secret').runtimeType.toString());
  });

  test('StateError와 String은 메시지 없이 타입만 남긴다', () {
    expect(Redacted(StateError('010-1234-5678')).toString(), 'StateError');
    expect(Redacted('전화번호 010-1234-5678').toString(), 'String');
  });
}
