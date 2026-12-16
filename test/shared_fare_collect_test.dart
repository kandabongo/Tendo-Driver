import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/utils/shared_fare_collect.dart';

void main() {
  test('cash order: collect the order total', () {
    final f = fareToCollect(
        passengerFare: 20, orderTotal: 24.5, paymentMethodSlug: 'cash',
        paymentMethodName: 'Cash', paymentStatus: 'pending');
    expect(f.kind, CollectKind.cash);
    expect(f.amount, 24.5);
    expect(f.mustCollect, isTrue);
  });

  test('falls back to the shared passenger fare when no order total', () {
    final f = fareToCollect(passengerFare: 18, paymentMethodSlug: 'CASH');
    expect(f.kind, CollectKind.cash);
    expect(f.amount, 18);
  });

  test('wallet/online paid: do not collect', () {
    for (final st in ['successful', 'paid', 'Success']) {
      final f = fareToCollect(
          passengerFare: 20, orderTotal: 20, paymentMethodSlug: 'zynlepay',
          paymentStatus: st);
      expect(f.kind, CollectKind.paid, reason: st);
      expect(f.mustCollect, isFalse);
    }
  });

  test('online not yet paid: pending, never treated as cash', () {
    final f = fareToCollect(
        passengerFare: 20, paymentMethodSlug: 'zynlepay', paymentStatus: 'pending');
    expect(f.kind, CollectKind.pendingOnline);
    expect(f.mustCollect, isFalse);
  });

  test('payment method not loaded: unknown, still shows the fare', () {
    final f = fareToCollect(passengerFare: 15);
    expect(f.kind, CollectKind.unknown);
    expect(f.amount, 15);
  });
}
