import 'package:widu/core/data/source/home/home_remote_data_source.dart';
import 'package:widu/core/model/api/api_response.dart';
import 'package:widu/core/model/home/senior_card.dart';
import 'package:widu/core/network/api_client.dart';
import 'package:widu/core/util/extension/api_response_extension.dart';

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final ApiClient _apiClient;

  HomeRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static const _path = '/home/senior/cards';

  @override
  Future<ApiResponse<SeniorCard>> fetchSeniorCard() async {
    try {
      final response = await _apiClient.req(
        path: _path,
        method: HttpMethod.get,
      );
      return response.toApiResponse(SeniorCard.fromJson);
    } catch (e) {
      throw Exception('시니어 카드 조회에 실패했습니다: $e');
    }
  }
}
