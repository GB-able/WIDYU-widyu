import 'package:widu/core/model/api/api_result.dart';
import 'package:widu/core/model/myPage/code/family_code.dart';
import 'package:widu/core/model/myPage/contact/contact.dart';
import 'package:widu/core/model/myPage/point/point_history.dart';
import 'package:widu/core/model/myPage/profile/user_profile.dart';
import 'package:widu/core/model/myPage/user/user.dart';

abstract class MyPageRepository {
  Future<ApiResult<User>> fetchUser();

  Future<ApiResult<UserProfile>> fetchUserProfile();

  Future<ApiResult<PointHistory>> fetchPointHistory();

  Future<ApiResult<Contact>> fetchContact();

  Future<ApiResult<void>> updateRepresentativeContact(int memberId);

  Future<ApiResult<FamilyCode>> fetchFamilyCode();
}
