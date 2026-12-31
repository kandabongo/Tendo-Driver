import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/courier_status.dart';
import 'package:fuodz/services/http.service.dart';

class CourierVehicleRequest extends HttpService {
  Future<CourierStatus> getStatus() async {
    final apiResult = await get(Api.courierVehicle);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood && apiResponse.body is Map) {
      return CourierStatus.fromJson(Map<String, dynamic>.from(apiResponse.body));
    }
    throw "${apiResponse.message}";
  }
}
