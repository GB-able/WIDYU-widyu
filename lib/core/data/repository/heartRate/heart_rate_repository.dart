import 'package:widu/core/model/api/api_result.dart';
import 'package:widu/core/model/heartRate/heart_rate_response.dart';

abstract class HeartRateRepository {
  void observeHeartRate();

  void stopObserveHeartRate();

  Future<ApiResult<HeartRateResponse>> fetchHeartRate();

  Stream<bool> observeConnection();
}
