import 'package:widu/core/model/api/api_result.dart';
import 'package:widu/core/model/home/senior_card.dart';

abstract class HomeRepository {
  Future<ApiResult<SeniorCard>> fetchSeniorCard();
}
