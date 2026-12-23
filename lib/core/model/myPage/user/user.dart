import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
abstract class User with _$User {
  const factory User({
    required int memberId,
    String? profileImage,
    required String name,
    required int points,
    // 회원별 분석 전송 끄기(처리방침: 요청 시 10일 안에 멈춤). 서버가 안 내려 주면 켜 둔다.
    @Default(false) bool analyticsOptOut,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}
