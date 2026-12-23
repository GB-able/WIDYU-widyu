import 'package:widu/core/model/api/api_response.dart';
import 'package:widu/core/model/heartRate/heart_rate_response.dart';

abstract class HeartRateRemoteDataSource {
  Future<ApiResponse<HeartRateResponse>> fetchHeartRateStatus();
}
