import 'package:widu/core/data/source/heartRate/heart_rate_remote_data_source.dart';
import 'package:widu/core/model/api/api_response.dart';
import 'package:widu/core/model/heartRate/heart_rate_response.dart';
import 'package:widu/core/network/api_client.dart';
import 'package:widu/core/util/extension/api_response_extension.dart';

class HeartRateRemoteDataSourceImpl implements HeartRateRemoteDataSource {
  final ApiClient _apiClient;

  HeartRateRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static const _path = '/heart-rate/status';

  @override
  Future<ApiResponse<HeartRateResponse>> fetchHeartRateStatus() async {
    try {
      final response = await _apiClient.req(
        path: _path,
        method: HttpMethod.get,
        query: {'memberId': ''},
      );
      return response.toApiResponse(HeartRateResponse.fromJson);
    } catch (e) {
      throw Exception('Failed to Fetch Heart Rate Status: $e');
    }
  }
}
