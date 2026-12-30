import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/sendit_route.dart';

void main() {
  group('SendIt multi-order route', () {
    test('parses the server route and keeps stop order', () {
      final r = SendItRoute.fromJson({
        "success": true,
        "enabled": true,
        "max_active": 3,
        "active_parcels": 2,
        "total_km": 7.4,
        "total_minutes": 26,
        "stops": [
          {"position": 1, "order_id": 12, "type": "pickup", "lat": -15.4, "lng": 28.3, "order_code": "A1", "leg_km": 1.2, "eta_minutes": 3},
          {"position": 2, "order_id": 12, "type": "dropoff", "lat": -15.4, "lng": 28.34, "customer_name": "Recipient", "leg_km": 4.1, "eta_minutes": 16},
          {"position": 3, "order_id": 9, "type": "dropoff", "lat": -15.4, "lng": 28.35, "leg_km": 1.1, "eta_minutes": 23},
        ],
      });
      expect(r.showCard, isTrue);
      expect(r.stops.map((s) => "${s.orderId}:${s.type}").toList(), ["12:pickup", "12:dropoff", "9:dropoff"]);
      expect(r.stops.first.isPickup, isTrue);
      expect(r.stops[1].customerName, "Recipient");
      expect(r.totalMinutes, 26);
    });

    test('card hidden when the feature is off or there is a single parcel', () {
      expect(SendItRoute.fromJson({"enabled": false, "active_parcels": 2, "stops": [{"order_id": 1, "type": "dropoff"}]}).showCard, isFalse);
      expect(SendItRoute.fromJson({"enabled": true, "active_parcels": 1, "stops": [{"order_id": 1, "type": "dropoff"}]}).showCard, isFalse);
      expect(SendItRoute.fromJson({"enabled": true, "active_parcels": 0, "stops": []}).showCard, isFalse);
    });

    test('tolerates missing or malformed numbers', () {
      final r = SendItRoute.fromJson({"enabled": true, "total_km": null, "stops": [{"lat": "x"}]});
      expect(r.totalKm, 0);
      expect(r.stops.single.lat, 0);
    });
  });
}
