/// SendIt multi-order: the courier's optimised stop list, computed by the server
/// (GET /driver/sendit/route). Stops refer to existing orders; every pickup,
/// delivery and proof of delivery still happens on that order's own screen.
class SendItRoute {
  final bool enabled;
  final int maxActive;
  final int activeParcels;
  final double totalKm;
  final int totalMinutes;
  final List<SendItRouteStop> stops;

  SendItRoute({
    required this.enabled,
    required this.maxActive,
    required this.activeParcels,
    required this.totalKm,
    required this.totalMinutes,
    required this.stops,
  });

  factory SendItRoute.fromJson(Map<String, dynamic> json) => SendItRoute(
        enabled: json["enabled"] == true,
        maxActive: int.tryParse("${json["max_active"]}") ?? 1,
        activeParcels: int.tryParse("${json["active_parcels"]}") ?? 0,
        totalKm: double.tryParse("${json["total_km"]}") ?? 0,
        totalMinutes: int.tryParse("${json["total_minutes"]}") ?? 0,
        stops: ((json["stops"] as List?) ?? [])
            .map((s) => SendItRouteStop.fromJson(Map<String, dynamic>.from(s)))
            .toList(),
      );

  /// Show the route card only when it adds something: multi-order on and more than one parcel.
  bool get showCard => enabled && activeParcels > 1 && stops.isNotEmpty;
}

class SendItRouteStop {
  final int position;
  final int orderId;
  final String type; // pickup | dropoff
  final double lat;
  final double lng;
  final String? address;
  final String? orderCode;
  final String? orderStatus;
  final String? customerName;
  final String? customerPhone;
  final double legKm;
  final int etaMinutes;

  SendItRouteStop({
    required this.position,
    required this.orderId,
    required this.type,
    required this.lat,
    required this.lng,
    this.address,
    this.orderCode,
    this.orderStatus,
    this.customerName,
    this.customerPhone,
    required this.legKm,
    required this.etaMinutes,
  });

  bool get isPickup => type == "pickup";

  factory SendItRouteStop.fromJson(Map<String, dynamic> json) => SendItRouteStop(
        position: int.tryParse("${json["position"]}") ?? 0,
        orderId: int.tryParse("${json["order_id"]}") ?? 0,
        type: "${json["type"]}",
        lat: double.tryParse("${json["lat"]}") ?? 0,
        lng: double.tryParse("${json["lng"]}") ?? 0,
        address: json["address"]?.toString(),
        orderCode: json["order_code"]?.toString(),
        orderStatus: json["order_status"]?.toString(),
        customerName: json["customer_name"]?.toString(),
        customerPhone: json["customer_phone"]?.toString(),
        legKm: double.tryParse("${json["leg_km"]}") ?? 0,
        etaMinutes: int.tryParse("${json["eta_minutes"]}") ?? 0,
      );
}
