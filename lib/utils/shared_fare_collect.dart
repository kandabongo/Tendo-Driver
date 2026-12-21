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

  /// Corporate trip paid by the passenger's company: NEVER collect anything
  /// from the passenger, whatever the payment status says.
  companyPaid,
}

/// The exact wording drivers must see on every company-paid (Corporate) trip.
const String kCompanyPaidLabel = "Corporate — Company Paid. Do not collect cash.";

/// True when the backend marks the order as paid by the passenger's company
/// (`payer_type == "company"`), or the method is the server's corporate method.
bool isCompanyPaid({String? payerType, String? paymentMethodSlug}) =>
    (payerType ?? "").toLowerCase().trim() == "company" ||
    (paymentMethodSlug ?? "").toLowerCase().trim() == "corporate";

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
  String? payerType,
}) {
  final amount =
      (orderTotal != null && orderTotal > 0) ? orderTotal : passengerFare;
  // Company-paid first: it must win over every other rule (incl. "pending").
  if (isCompanyPaid(payerType: payerType, paymentMethodSlug: paymentMethodSlug)) {
    return FareToCollect(CollectKind.companyPaid, amount, kCompanyPaidLabel);
  }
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
