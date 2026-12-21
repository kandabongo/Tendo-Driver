import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/models/new_order.dart';
import 'package:fuodz/models/new_taxi_order.dart';
import 'package:fuodz/utils/shared_fare_collect.dart';

/// Corporate (company-paid) trips: the driver must never be told to collect
/// money from the passenger — whatever the payment status says.
void main() {
  test('the wording is exactly what Tendo requires', () {
    expect(kCompanyPaidLabel, 'Corporate — Company Paid. Do not collect cash.');
  });

  test('backend payer_type "company" marks a trip company-paid', () {
    expect(isCompanyPaid(payerType: 'company'), isTrue);
    expect(isCompanyPaid(payerType: 'COMPANY '), isTrue);
    expect(isCompanyPaid(paymentMethodSlug: 'corporate'), isTrue);
    expect(isCompanyPaid(payerType: 'customer', paymentMethodSlug: 'cash'), isFalse);
    expect(isCompanyPaid(), isFalse);
  });

  test('company-paid wins over every payment status: never collect, never "ask to pay"', () {
    for (final st in ['pending', 'request', 'review', 'failed', 'successful', '', null]) {
      final f = fareToCollect(
          passengerFare: 35, orderTotal: 35, paymentMethodSlug: 'corporate',
          paymentMethodName: 'Corporate Account (company paid)', paymentStatus: st,
          payerType: 'company');
      expect(f.kind, CollectKind.companyPaid, reason: 'status $st');
      expect(f.mustCollect, isFalse);
      expect(f.methodName, kCompanyPaidLabel);
      expect(f.amount, 35);
    }
  });

  test('older backends (no payer_type) are still recognised by the corporate slug', () {
    final f = fareToCollect(passengerFare: 20, paymentMethodSlug: 'corporate', paymentStatus: 'pending');
    expect(f.kind, CollectKind.companyPaid);
  });

  test('ordinary cash and online trips are unchanged', () {
    expect(fareToCollect(passengerFare: 20, paymentMethodSlug: 'cash', payerType: 'customer').kind, CollectKind.cash);
    expect(fareToCollect(passengerFare: 20, paymentMethodSlug: 'zynlepay', paymentStatus: 'successful', payerType: 'customer').kind,
        CollectKind.paid);
    expect(fareToCollect(passengerFare: 20, paymentMethodSlug: 'zynlepay', paymentStatus: 'pending', payerType: 'customer').kind,
        CollectKind.pendingOnline);
  });

  test('new-trip offer carries the company-paid marker', () {
    NewOrder offer(String? payer) => NewOrder(
          amount: '73.40', total: '73.40', tip: null, dropoff: null, pickup: null,
          range: 5, earthDistance: 0, vendorId: null, isParcel: false, packageType: '',
          expiresAt: 0, payerType: payer, paymentLabel: payer == 'company' ? kCompanyPaidLabel : 'Cash');
    expect(offer('company').isCompanyPaid, isTrue);
    expect(offer('customer').isCompanyPaid, isFalse);
    expect(offer(null).isCompanyPaid, isFalse);
  });

  test('new taxi offer (the taxi alert model) carries the company-paid marker', () {
    expect(NewTaxiOrder(id: 1, payerType: 'company').isCompanyPaid, isTrue);
    expect(NewTaxiOrder(id: 2, payerType: 'customer').isCompanyPaid, isFalse);
    expect(NewTaxiOrder(id: 3).isCompanyPaid, isFalse);
  });
}
