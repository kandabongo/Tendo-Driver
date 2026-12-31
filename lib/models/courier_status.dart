/// The courier's vehicle approval, as returned by GET /driver/courier-vehicle.
class CourierStatus {
  final bool hasVehicle;
  final String status; // pending | approved | rejected | suspended | revoked
  final String? category;
  final String? categoryLabel;
  final String? regNo;
  final String? make;
  final String? model;
  final String? color;
  final String? description;
  final String? reason;
  final DateTime? reviewedAt;
  final String accountStatus;
  final bool approvedToOperate;

  CourierStatus({
    required this.hasVehicle,
    required this.status,
    this.category,
    this.categoryLabel,
    this.regNo,
    this.make,
    this.model,
    this.color,
    this.description,
    this.reason,
    this.reviewedAt,
    required this.accountStatus,
    required this.approvedToOperate,
  });

  factory CourierStatus.fromJson(Map<String, dynamic> json) {
    final v = json["vehicle"] is Map ? Map<String, dynamic>.from(json["vehicle"]) : null;
    final a = json["account"] is Map ? Map<String, dynamic>.from(json["account"]) : <String, dynamic>{};
    String? str(dynamic x) => (x == null || "$x".isEmpty) ? null : "$x";
    return CourierStatus(
      hasVehicle: v != null,
      status: str(v?["status"]) ?? (str(a["status"]) ?? "approved"),
      category: str(v?["category"]),
      categoryLabel: str(v?["category_label"]),
      regNo: str(v?["reg_no"]),
      make: str(v?["make"]),
      model: str(v?["model"]),
      color: str(v?["color"]),
      description: str(v?["description"]),
      reason: str(v?["review_reason"]),
      reviewedAt: DateTime.tryParse("${v?["reviewed_at"] ?? ""}")?.toLocal(),
      accountStatus: str(a["status"]) ?? "approved",
      approvedToOperate: a["approved_to_operate"] == true,
    );
  }

  bool get canTakeParcels => status == "approved" && approvedToOperate;
}
