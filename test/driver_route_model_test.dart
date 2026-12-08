import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/driver_route.dart';
import 'package:fuodz/requests/shared_trip.request.dart';

/// ROUTE-BASED SHARED RIDES (driver) — model/contract tests for the "My Routes"
/// endpoint payload (backend GET /taxi/shared/driver/routes, commit 520a5b3) and
/// the feature-flag gate. Null-safe; admin-assignment status parsed faithfully.
void main() {
  group('DriverRoute.fromJson', () {
    final json = {
      "id": 7,
      "name": "City ↔ Airport",
      "code": "CC-AIR",
      "direction": "one_way",
      "origin": {"label": "City", "latitude": -15.41, "longitude": 28.28},
      "destination": {"label": "Airport", "latitude": -15.43, "longitude": 28.45},
      "operating_hours": {"mon": [["06:00", "20:00"]]},
      "fare_strategy": "distance",
      "estimated_fare": 10,
      "max_seats": 4,
      "available_seats": 3,
      "status": "active",
      "bookable": true,
      "stops": [
        {"id": 40, "name": "A", "sequence": 0, "is_pickup": true, "is_dropoff": false},
        {"id": 41, "name": "B", "sequence": 1},
        {"id": 42, "name": "C", "sequence": 2, "is_pickup": false, "is_dropoff": true},
      ],
      "assignment": {"is_active": true, "assignment_type": "assigned", "joined_at": "2026-12-08T06:00:00+00:00"},
    };

    test('parses route, stops and the admin assignment block', () {
      final r = DriverRoute.fromJson(json);
      expect(r.id, 7);
      expect(r.name, "City ↔ Airport");
      expect(r.originLabel, "City");
      expect(r.destinationLabel, "Airport");
      expect(r.isActive, true);
      expect(r.bookable, true);
      expect(r.availableSeats, 3);
      expect(r.stops.length, 3);
      expect(r.assignment.isActive, true);
      expect(r.assignment.assignmentType, "assigned");
    });

    test('stops order by sequence; role flags default true', () {
      final r = DriverRoute.fromJson(json);
      expect(r.orderedStops.first.id, 40);
      final b = r.stops.firstWhere((s) => s.id == 41);
      expect(b.isPickup, true);
      expect(b.isDropoff, true);
      final a = r.stops.firstWhere((s) => s.id == 40);
      expect(a.isDropoff, false);
    });

    test('null / empty never throws', () {
      final r = DriverRoute.fromJson({});
      expect(r.id, 0);
      expect(r.bookable, false);
      expect(r.stops, isEmpty);
      expect(r.assignment.isActive, false);
    });

    test('suspended route parses with bookable false', () {
      final r = DriverRoute.fromJson({"id": 1, "name": "R", "status": "temporarily_unavailable", "bookable": false});
      expect(r.isTemporarilyUnavailable, true);
      expect(r.bookable, false);
    });
  });

  group('Route feature-flag gate (driver endpoint)', () {
    test('genuine routes payload -> enabled', () {
      expect(SharedTripRequest.routesEnabledFrom({"routes": []}), isTrue);
    });
    test('routes gate off -> disabled', () {
      expect(SharedTripRequest.routesEnabledFrom({"routesEnabled": false, "routes": []}), isFalse);
    });
    test('parent shared-rides off -> disabled', () {
      expect(SharedTripRequest.routesEnabledFrom({"enabled": false}), isFalse);
    });
    test('malformed -> disabled', () {
      expect(SharedTripRequest.routesEnabledFrom(null), isFalse);
      expect(SharedTripRequest.routesEnabledFrom("x"), isFalse);
      expect(SharedTripRequest.routesEnabledFrom({"foo": 1}), isFalse);
    });
  });

  group('API endpoint contract', () {
    test('driver routes endpoint path is correct', () {
      expect(Api.sharedDriverRoutes, "/taxi/shared/driver/routes");
    });
  });
}
