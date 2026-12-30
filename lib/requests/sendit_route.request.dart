import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/sendit_route.dart';
import 'package:fuodz/services/http.service.dart';

class SendItRouteRequest extends HttpService {
  /// The courier's optimised parcel route. [lat]/[lng] (current GPS) make ETAs fresher.
  Future<SendItRoute> getRoute({double? lat, double? lng}) async {
    final apiResult = await get(
      Api.senditRoute,
      queryParameters: {
        if (lat != null && lng != null) "lat": lat,
        if (lat != null && lng != null) "lng": lng,
      },
    );
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood && apiResponse.body is Map) {
      return SendItRoute.fromJson(Map<String, dynamic>.from(apiResponse.body));
    }
    throw "${apiResponse.message}";
  }
}
