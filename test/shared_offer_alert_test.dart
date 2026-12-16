import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/services/shared_offer_alert.dart';

void main() {
  group('decideSharedOfferAlert', () {
    test('app on screen -> show the offer sheet (it rings)', () {
      expect(
        decideSharedOfferAlert(appInForeground: true, canBringToFront: false),
        SharedOfferAlertMode.showSheet,
      );
      expect(
        decideSharedOfferAlert(appInForeground: true, canBringToFront: true),
        SharedOfferAlertMode.showSheet,
      );
    });

    test('background with overlay -> bring to front, like private rides', () {
      expect(
        decideSharedOfferAlert(appInForeground: false, canBringToFront: true),
        SharedOfferAlertMode.bringToFrontThenSheet,
      );
    });

    test('background without overlay -> ring and notify (never silent)', () {
      expect(
        decideSharedOfferAlert(appInForeground: false, canBringToFront: false),
        SharedOfferAlertMode.ringAndNotify,
      );
    });
  });

  group('isSharedOfferPush', () {
    test('matches the backend push type only', () {
      expect(isSharedOfferPush({'type': 'shared_trip_offer', 'offer_id': '5'}),
          isTrue);
      expect(isSharedOfferPush({'type': 'order_update'}), isFalse);
      expect(isSharedOfferPush({}), isFalse);
      expect(isSharedOfferPush(null), isFalse);
    });
  });

  group('isPooledPassengerPush', () {
    test('matches the pooled-passenger push type only', () {
      expect(isPooledPassengerPush({'type': 'shared_passenger_offer'}), isTrue);
      expect(isPooledPassengerPush({'type': 'shared_trip_offer'}), isFalse);
      expect(isPooledPassengerPush(null), isFalse);
    });
  });

  group('decidePooledRing', () {
    test('a new pending passenger starts the ring', () {
      final d = decidePooledRing(
          alreadyRung: {}, pendingNow: {7}, ringing: false);
      expect(d.start, isTrue);
      expect(d.stop, isFalse);
      expect(d.rung, {7});
    });

    test('the same passenger on the next poll does not restart it', () {
      final d = decidePooledRing(
          alreadyRung: {7}, pendingNow: {7}, ringing: true);
      expect(d.start, isFalse);
      expect(d.stop, isFalse);
    });

    test('accepted/declined/expired (none pending) stops the ring', () {
      final d = decidePooledRing(
          alreadyRung: {7}, pendingNow: {}, ringing: true);
      expect(d.stop, isTrue);
      expect(d.rung, isEmpty);
    });

    test('a second passenger while one is pending rings again', () {
      final d = decidePooledRing(
          alreadyRung: {7}, pendingNow: {7, 9}, ringing: false);
      expect(d.start, isTrue);
      expect(d.rung, {7, 9});
    });

    test('nothing pending and not ringing is a no-op', () {
      final d = decidePooledRing(
          alreadyRung: {}, pendingNow: {}, ringing: false);
      expect(d.start, isFalse);
      expect(d.stop, isFalse);
    });
  });
}
