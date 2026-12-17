/// SHARED RIDES (driver) — what the driver must collect from one passenger.
///
/// Pure logic (unit-tested). The amount comes from the passenger's order total
/// (falling back to the shared-trip `passenger_fare`). Settlement on completion
/// uses the standard order earning flow, which treats only the `cash` payment
/// method as cash-in-hand; everything else is prepaid/online.
enum CollectKind {
  /// Cash order: the driver collects the full amount.
  cash,

  /// Prepaid/online and confirmed paid: collect nothing.
  paid,

  /// Online method but payment not confirmed yet: do not take cash blindly.
  pendingOnline,

  /// Payment details not loaded yet.
  unknown,
}

class FareToCollect {
  final CollectKind kind;
  final double amount;
  final String? methodName;
  const FareToCollect(this.kind, this.amount, this.methodName);

  bool get mustCollect => kind == CollectKind.cash;
}

/// The backend's orders.payment_status enum is
/// pending|request|review|failed|cancelled|successful. ONLY "successful" is a
/// backend-confirmed payment; everything else (incl. request/review) is NOT
/// settled and must never be shown as paid.
const _paidStatuses = {"successful"};

FareToCollect fareToCollect({
  required double passengerFare,
  double? orderTotal,
  String? paymentMethodSlug,
  String? paymentMethodName,
  String? paymentStatus,
}) {
  final amount =
      (orderTotal != null && orderTotal > 0) ? orderTotal : passengerFare;
  final slug = (paymentMethodSlug ?? "").toLowerCase().trim();
  if (slug.isEmpty) {
    return FareToCollect(CollectKind.unknown, amount, paymentMethodName);
  }
  if (slug == "cash") {
    return FareToCollect(CollectKind.cash, amount, paymentMethodName);
  }
  final status = (paymentStatus ?? "").toLowerCase().trim();
  if (_paidStatuses.contains(status)) {
    return FareToCollect(CollectKind.paid, amount, paymentMethodName);
  }
  return FareToCollect(CollectKind.pendingOnline, amount, paymentMethodName);
}
