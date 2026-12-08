/// ROUTE-BASED SHARED RIDES (driver) — a fixed route the driver is assigned to
/// serve, exactly as `GET /taxi/shared/driver/routes` returns it (backend commit
/// 520a5b3). Admin-assigned and view-only: the driver cannot self-approve or
/// activate an assignment. Null-safe parsing throughout; the backend is
/// authoritative for availability, status and bookability.
library;

double? _dn(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int _i(dynamic v, [int d = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse("$v") ?? d;
}

class DriverRouteStop {
  final int id;
  final String name;
  final double? latitude;
  final double? longitude;
  final int sequence;
  final bool isPickup;
  final bool isDropoff;

  DriverRouteStop({
    this.id = 0,
    this.name = "",
    this.latitude,
    this.longitude,
    this.sequence = 0,
    this.isPickup = true,
    this.isDropoff = true,
  });

  factory DriverRouteStop.fromJson(Map<String, dynamic> j) => DriverRouteStop(
        id: _i(j["id"]),
        name: "${j["name"] ?? ""}",
        latitude: _dn(j["latitude"]),
        longitude: _dn(j["longitude"]),
        sequence: _i(j["sequence"]),
        isPickup: j["is_pickup"] != false,
        isDropoff: j["is_dropoff"] != false,
      );
}

class DriverRouteAssignment {
  final bool isActive;
  final String? assignmentType;
  final String? joinedAt;

  DriverRouteAssignment({this.isActive = false, this.assignmentType, this.joinedAt});

  factory DriverRouteAssignment.fromJson(Map<String, dynamic>? j) {
    j ??= {};
    return DriverRouteAssignment(
      isActive: j["is_active"] == true,
      assignmentType: j["assignment_type"]?.toString(),
      joinedAt: j["joined_at"]?.toString(),
    );
  }
}

class DriverRoute {
  final int id;
  final String name;
  final String? code;
  final String? direction;
  final String? originLabel;
  final String? destinationLabel;
  final dynamic operatingHours; // raw map; shown read-only
  final String? fareStrategy;
  final double estimatedFare;
  final int maxSeats;
  final int availableSeats;
  final String status; // active | temporarily_unavailable | coming_soon
  final bool bookable;
  final List<DriverRouteStop> stops;
  final DriverRouteAssignment assignment;

  DriverRoute({
    this.id = 0,
    this.name = "",
    this.code,
    this.direction,
    this.originLabel,
    this.destinationLabel,
    this.operatingHours,
    this.fareStrategy,
    this.estimatedFare = 0,
    this.maxSeats = 0,
    this.availableSeats = 0,
    this.status = "coming_soon",
    this.bookable = false,
    this.stops = const [],
    DriverRouteAssignment? assignment,
  }) : assignment = assignment ?? DriverRouteAssignment();

  factory DriverRoute.fromJson(Map<String, dynamic> j) {
    final stopsRaw = j["stops"];
    final stops = stopsRaw is List
        ? stopsRaw
            .whereType<Map>()
            .map((e) => DriverRouteStop.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <DriverRouteStop>[];
    final origin = j["origin"] is Map ? Map<String, dynamic>.from(j["origin"]) : {};
    final dest = j["destination"] is Map ? Map<String, dynamic>.from(j["destination"]) : {};
    return DriverRoute(
      id: _i(j["id"]),
      name: "${j["name"] ?? ""}",
      code: j["code"]?.toString(),
      direction: j["direction"]?.toString(),
      originLabel: origin["label"]?.toString(),
      destinationLabel: dest["label"]?.toString(),
      operatingHours: j["operating_hours"],
      fareStrategy: j["fare_strategy"]?.toString(),
      estimatedFare: _dn(j["estimated_fare"]) ?? 0,
      maxSeats: _i(j["max_seats"]),
      availableSeats: _i(j["available_seats"]),
      status: "${j["status"] ?? "coming_soon"}",
      bookable: j["bookable"] == true,
      stops: stops,
      assignment: DriverRouteAssignment.fromJson(
          j["assignment"] is Map ? Map<String, dynamic>.from(j["assignment"]) : null),
    );
  }

  bool get isActive => status == "active";
  bool get isComingSoon => status == "coming_soon";
  bool get isTemporarilyUnavailable => status == "temporarily_unavailable";

  List<DriverRouteStop> get orderedStops =>
      [...stops]..sort((a, b) => a.sequence.compareTo(b.sequence));
}
