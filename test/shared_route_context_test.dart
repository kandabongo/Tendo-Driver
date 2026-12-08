import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/shared_trip.dart';
import 'package:fuodz/models/shared_trip_offer.dart';

/// ROUTE-BASED SHARED RIDES (driver) — the additive route context the backend
/// (commit 520a5b3) now returns on driverOffers and driverCurrentTrip. Route
/// trips carry route identity + designated stops; flexible trips carry null,
/// so existing flexible behaviour is unchanged.
void main() {
  group('SharedTripOffer route context', () {
    test('route offer carries route id + name', () {
      final o = SharedTripOffer.fromJson({
        "offer_id": 5, "shared_trip_id": 88, "passengers": 1,
        "shared_route_id": 12, "route": {"id": 12, "name": "CBD ↔ Airport", "code": "CC"},
      });
      expect(o.isRouteBased, true);
      expect(o.sharedRouteId, 12);
      expect(o.routeName, "CBD ↔ Airport");
      expect(o.routeCode, "CC");
    });

    test('flexible offer has null route context', () {
      final o = SharedTripOffer.fromJson({"offer_id": 1, "shared_trip_id": 2, "passengers": 0});
      expect(o.isRouteBased, false);
      expect(o.sharedRouteId, isNull);
      expect(o.routeName, isNull);
    });
  });

  group('DriverSharedTrip route context + passenger stops', () {
    test('route trip carries route identity and passenger stop names', () {
      final trip = DriverSharedTrip.fromResponse({
        "trip": {
          "id": 88, "status": "active", "max_seats": 4, "seats_taken": 1,
          "shared_route_id": 12, "route": {"id": 12, "name": "CBD ↔ Airport", "code": "CC"},
        },
        "passengers": [
          {
            "id": 211, "status": "accepted", "seat_count": 1,
            "pickup_stop": {"id": 40, "name": "A", "sequence": 0},
            "dropoff_stop": {"id": 42, "name": "C", "sequence": 2},
          }
        ],
      });
      expect(trip.isRouteBased, true);
      expect(trip.sharedRouteId, 12);
      expect(trip.routeName, "CBD ↔ Airport");
      final p = trip.passengers.first;
      expect(p.hasRouteStops, true);
      expect(p.pickupStopName, "A");
      expect(p.pickupStopSequence, 0);
      expect(p.dropoffStopName, "C");
      expect(p.dropoffStopSequence, 2);
    });

    test('flexible trip has null route + null passenger stops', () {
      final trip = DriverSharedTrip.fromResponse({
        "trip": {"id": 7, "status": "active", "max_seats": 4, "seats_taken": 1},
        "passengers": [
          {"id": 9, "status": "accepted", "seat_count": 1,
           "pickup_latitude": -15.4, "pickup_longitude": 28.2}
        ],
      });
      expect(trip.isRouteBased, false);
      expect(trip.sharedRouteId, isNull);
      final p = trip.passengers.first;
      expect(p.hasRouteStops, false);
      expect(p.pickupStopName, isNull);
      expect(p.dropoffStopName, isNull);
    });

    test('null / empty trip response never throws', () {
      final trip = DriverSharedTrip.fromResponse({});
      expect(trip.id, 0);
      expect(trip.isRouteBased, false);
      expect(trip.passengers, isEmpty);
    });
  });
}
