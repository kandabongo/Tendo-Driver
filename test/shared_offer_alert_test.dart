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
}
