import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/driver_route.dart';
import 'package:fuodz/models/shared_trip.dart';
import 'package:fuodz/models/shared_trip_offer.dart';
import 'package:fuodz/services/http.service.dart';

/// SHARED RIDES (driver) — trip + passenger lifecycle API. Server-authoritative;
/// the backend prevents duplicate acceptance/completion and double earnings.
class SharedTripRequest extends HttpService {
  /// The driver's current active shared trip with its passengers (or null).
  Future<DriverSharedTrip?> currentTrip() async {
    final apiResult = await get(Api.sharedRideCurrentTrip);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood && apiResponse.body is Map) {
      final body = Map<String, dynamic>.from(apiResponse.body);
      if (body["trip"] == null) {
        return null;
      }
      return DriverSharedTrip.fromResponse(body);
    }
    throw apiResponse.message ?? "Unable to load shared trip";
  }

  /// Incoming offers for THIS authenticated driver (server returns only their
  /// own pending, un-expired offers). Nearest/eligibility already decided server-side.
  Future<List<SharedTripOffer>> offers() async {
    final apiResult = await get(Api.sharedRideOffers);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood && apiResponse.body is Map) {
      final body = Map<String, dynamic>.from(apiResponse.body);
      final list = (body["offers"] as List?) ?? [];
      return list
          .map((e) => SharedTripOffer.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<ApiResponse> acceptTrip(int tripId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRideTrip}/$tripId/accept", {}));
  }

  /// ROUTE-BASED SHARED RIDES — the fixed routes THIS driver is assigned to serve
  /// (admin-assigned, view-only). The backend scopes to the authed driver and
  /// gates on the routes flag; when off it returns {routesEnabled:false,routes:[]},
  /// so this degrades to an empty list rather than throwing.
  Future<List<DriverRoute>> assignedRoutes() async {
    final apiResult = await get(Api.sharedDriverRoutes);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.body is Map) {
      final body = Map<String, dynamic>.from(apiResponse.body);
      if (body["routesEnabled"] == false || body["enabled"] == false) {
        return [];
      }
      final list = (body["routes"] as List?) ?? [];
      return list
          .map((e) => DriverRoute.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  /// Whether the route layer is enabled for this driver session (both backend
  /// flags on and the driver endpoint returns a genuine routes payload).
  Future<bool> routesEnabled() async {
    try {
      final apiResult = await get(Api.sharedDriverRoutes);
      return routesEnabledFrom(ApiResponse.fromResponse(apiResult).body);
    } catch (_) {
      return false;
    }
  }

  /// Pure, side-effect-free gate parser (unit-testable without a network call).
  /// Routes are usable ONLY when both backend gates are on, which the driver
  /// endpoint signals by returning a genuine {routes:[...]} payload with neither
  /// gate reporting itself off.
  static bool routesEnabledFrom(dynamic body) {
    if (body is! Map) return false;
    if (body["enabled"] == false) return false; // parent Shared Rides off
    if (body["routesEnabled"] == false) return false; // routes gate off
    return body["routes"] is List;
  }

  /// Driver ACCEPTS a pooled passenger offered onto an already-active trip
  /// (offered -> accepted). Server-authoritative + idempotent.
  Future<ApiResponse> acceptPassenger(int passengerId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRidePassenger}/$passengerId/accept", {}));
  }

  /// Driver DECLINES a pooled passenger — frees the seat; the trip continues.
  Future<ApiResponse> declinePassenger(int passengerId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRidePassenger}/$passengerId/decline", {}));
  }

  /// Driver cancels ONE passenger without ending the whole trip.
  Future<ApiResponse> cancelOnePassenger(int passengerId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRidePassenger}/$passengerId/driver-cancel", {}));
  }

  /// Driver cancels an accepted trip (cancels all passengers, ends the trip).
  Future<ApiResponse> driverCancelTrip(int tripId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRideTrip}/$tripId/driver-cancel", {}));
  }

  Future<ApiResponse> declineTrip(int tripId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRideTrip}/$tripId/decline", {}));
  }

  /// Start a passenger's leg (passenger onboard).
  /// Driver is en route to a passenger's pickup (server-authoritative status).
  Future<ApiResponse> enRoutePassenger(int passengerId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRidePassenger}/$passengerId/en_route", {}));
  }

  Future<ApiResponse> startPassenger(int passengerId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRidePassenger}/$passengerId/start", {}));
  }

  /// Complete a passenger's leg (settles their fare/commission server-side).
  Future<ApiResponse> completePassenger(int passengerId) async {
    return ApiResponse.fromResponse(
        await post("${Api.sharedRidePassenger}/$passengerId/complete", {}));
  }
}
