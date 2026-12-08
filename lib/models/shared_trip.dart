/// SHARED RIDES (driver) — a passenger on the driver's shared trip, with their
/// own pickup/dropoff, status and fare. Null-safe parsing throughout.
class SharedTripPassenger {
  final int id;
  final int? orderId;
  final String status;
  final int seatCount;
  final String? passengerName;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final double? dropoffLatitude;
  final double? dropoffLongitude;
  final double passengerFare;
  // A pooled passenger awaiting THIS driver's accept/decline, with the live
  // countdown from the server. is_pending_offer is authoritative (an 'offered'
  // first passenger before dispatch carries no pooled window).
  final bool isPendingOffer;
  final int? offerSecondsRemaining;
  // ROUTE-BASED SHARED RIDES: the passenger's designated boarding/alighting stop
  // on the fixed route. Null for flexible rides. Backend: driverCurrentTrip
  // pickup_stop / dropoff_stop {id,name,sequence} (commit 520a5b3).
  final String? pickupStopName;
  final int? pickupStopSequence;
  final String? dropoffStopName;
  final int? dropoffStopSequence;

  SharedTripPassenger({
    required this.id,
    this.orderId,
    this.status = "offered",
    this.seatCount = 1,
    this.passengerName,
    this.pickupLatitude,
    this.pickupLongitude,
    this.dropoffLatitude,
    this.dropoffLongitude,
    this.passengerFare = 0,
    this.isPendingOffer = false,
    this.offerSecondsRemaining,
    this.pickupStopName,
    this.pickupStopSequence,
    this.dropoffStopName,
    this.dropoffStopSequence,
  });

  static int _i(dynamic v, [int d = 0]) =>
      v is num ? v.toInt() : (int.tryParse("$v") ?? d);
  static double? _dn(dynamic v) =>
      v == null ? null : (v is num ? v.toDouble() : double.tryParse("$v"));

  factory SharedTripPassenger.fromJson(Map<String, dynamic> json) {
    return SharedTripPassenger(
      id: _i(json["id"]),
      orderId: json["order_id"] == null ? null : _i(json["order_id"]),
      status: (json["status"] ?? "offered").toString(),
      seatCount: _i(json["seat_count"], 1),
      passengerName: json["passenger_name"]?.toString(),
      pickupLatitude: _dn(json["pickup_latitude"]),
      pickupLongitude: _dn(json["pickup_longitude"]),
      dropoffLatitude: _dn(json["dropoff_latitude"]),
      dropoffLongitude: _dn(json["dropoff_longitude"]),
      passengerFare: _dn(json["passenger_fare"]) ?? 0,
      isPendingOffer: json["is_pending_offer"] == true,
      offerSecondsRemaining: json["offer_seconds_remaining"] == null
          ? null
          : _i(json["offer_seconds_remaining"]),
      pickupStopName:
          json["pickup_stop"] is Map ? json["pickup_stop"]["name"]?.toString() : null,
      pickupStopSequence: json["pickup_stop"] is Map && json["pickup_stop"]["sequence"] != null
          ? _i(json["pickup_stop"]["sequence"])
          : null,
      dropoffStopName:
          json["dropoff_stop"] is Map ? json["dropoff_stop"]["name"]?.toString() : null,
      dropoffStopSequence: json["dropoff_stop"] is Map && json["dropoff_stop"]["sequence"] != null
          ? _i(json["dropoff_stop"]["sequence"])
          : null,
    );
  }

  /// This passenger boards/alights at designated route stops (vs free pickup).
  bool get hasRouteStops => pickupStopName != null || dropoffStopName != null;

  bool get isOnboard => status == "onboard";
  bool get isDropped => status == "dropped";
  bool get isEnRoute => status == "en_route";
  /// A pooled passenger the driver must accept or decline before serving them.
  bool get isPendingPooledOffer => isPendingOffer && status == "offered";
  /// Still awaiting the driver setting off (accepted, not yet en route).
  bool get isAwaitingEnRoute => status == "accepted" ||
      (status == "offered" && !isPendingOffer);
  bool get isActive => status != "dropped" && status != "cancelled" && status != "rejected";
}

class DriverSharedTrip {
  final int id;
  final String status;
  final int maxSeats;
  final int seatsTaken;
  final List<SharedTripPassenger> passengers;
  // ROUTE-BASED SHARED RIDES: the fixed route this trip serves (null for flexible).
  final int? sharedRouteId;
  final String? routeName;
  final String? routeCode;

  DriverSharedTrip({
    required this.id,
    this.status = "pending",
    this.maxSeats = 0,
    this.seatsTaken = 0,
    this.passengers = const [],
    this.sharedRouteId,
    this.routeName,
    this.routeCode,
  });

  factory DriverSharedTrip.fromResponse(Map<String, dynamic> json) {
    final trip = (json["trip"] is Map)
        ? Map<String, dynamic>.from(json["trip"])
        : <String, dynamic>{};
    final list = (json["passengers"] is List)
        ? (json["passengers"] as List)
            .whereType<Map>()
            .map((e) => SharedTripPassenger.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SharedTripPassenger>[];
    final route = trip["route"] is Map ? Map<String, dynamic>.from(trip["route"]) : null;
    return DriverSharedTrip(
      id: SharedTripPassenger._i(trip["id"]),
      status: (trip["status"] ?? "pending").toString(),
      maxSeats: SharedTripPassenger._i(trip["max_seats"]),
      seatsTaken: SharedTripPassenger._i(trip["seats_taken"]),
      passengers: list,
      sharedRouteId: trip["shared_route_id"] == null
          ? null
          : SharedTripPassenger._i(trip["shared_route_id"]),
      routeName: route?["name"]?.toString(),
      routeCode: route?["code"]?.toString(),
    );
  }

  bool get isRouteBased => sharedRouteId != null;

  List<SharedTripPassenger> get activePassengers =>
      passengers.where((p) => p.isActive).toList();
}
