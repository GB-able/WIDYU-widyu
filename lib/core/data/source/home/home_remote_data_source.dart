import 'package:widu/core/model/api/api_response.dart';
import 'package:widu/core/model/home/senior_card.dart';

abstract class HomeRemoteDataSource {
  Future<ApiResponse<SeniorCard>> fetchSeniorCard();
}
